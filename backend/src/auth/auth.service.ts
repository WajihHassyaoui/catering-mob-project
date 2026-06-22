import {
  BadRequestException,
  ConflictException,
  HttpException,
  HttpStatus,
  Injectable,
  NotFoundException,
  UnauthorizedException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { CompanyMemberStatus, CompanyStatus, Prisma, User, UserRole } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { RedisService } from '../redis/redis.service';
import { AuditService } from '../audit-logs/audit.service';
import { serializeUser } from '../common/serializers/user.serializer';
import { hashPassword, verifyPassword } from '../common/utils/password.util';
import { companyAdminPermissions, defaultMemberPermissions } from '../common/utils/permissions.util';
import { TokenContext, TokenService } from './token.service';
import { LoginDto } from './dto/login.dto';
import { RegisterClientDto } from './dto/register-client.dto';
import { RegisterCompanyDto } from './dto/register-company.dto';
import { EmailService } from '../common/services/email.service';

@Injectable()
export class AuthService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly tokens: TokenService,
    private readonly config: ConfigService,
    private readonly redis: RedisService,
    private readonly audit: AuditService,
    private readonly emailService: EmailService,
  ) {}

  private get saltRounds(): number {
    return this.config.get<number>('jwt.bcryptSaltRounds', 12);
  }

  /** The top-level auth payload the Flutter client expects (snake_cased by the interceptor). */
  private async buildAuthResponse(user: User, ctx: TokenContext, family?: string) {
    const tokens = await this.tokens.issueTokens(user, ctx, family);
    return {
      accessToken: tokens.accessToken,
      refreshToken: tokens.refreshToken,
      tokenType: 'Bearer',
      expiresIn: tokens.expiresIn,
      user: serializeUser(user),
    };
  }

  async registerClient(dto: RegisterClientDto, ctx: TokenContext) {
    const email = dto.email.toLowerCase().trim();
    const existing = await this.prisma.user.findUnique({ where: { email } });
    if (existing) throw new ConflictException('An account with this email already exists');

    // Optionally join a company via its shared invite code.
    let companyId: string | null = null;
    if (dto.inviteCode) {
      const company = await this.prisma.company.findFirst({
        where: { inviteCode: dto.inviteCode.trim(), deletedAt: null },
        select: { id: true, status: true },
      });
      if (!company) throw new BadRequestException('Invalid invitation code');
      if (company.status !== CompanyStatus.APPROVED) {
        throw new BadRequestException('This company is not yet approved');
      }
      companyId = company.id;
    }

    const passwordHash = await hashPassword(dto.password, this.saltRounds);

    const user = await this.prisma.user.create({
      data: {
        email,
        passwordHash,
        fullName: dto.fullName.trim(),
        phone: dto.phone,
        role: UserRole.CLIENT,
        companyId,
        ...(companyId
          ? {
              memberships: {
                create: {
                  companyId,
                  status: CompanyMemberStatus.ACTIVE,
                  permissions: defaultMemberPermissions() as unknown as Prisma.InputJsonValue,
                },
              },
            }
          : {}),
      },
    });

    await this.audit.log({
      actorId: user.id,
      actorRole: user.role,
      action: 'REGISTER',
      entityType: 'User',
      entityId: user.id,
      companyId,
      description: 'Client account registered',
      ipAddress: ctx.ipAddress,
    });

    return this.buildAuthResponse(user, ctx);
  }

  async registerCompany(dto: RegisterCompanyDto, ctx: TokenContext) {
    const email = dto.email.toLowerCase().trim();
    const [emailUser, emailCompany] = await Promise.all([
      this.prisma.user.findUnique({ where: { email } }),
      this.prisma.company.findUnique({ where: { email } }),
    ]);
    if (emailUser) throw new ConflictException('An account with this email already exists');
    if (emailCompany) throw new ConflictException('A company with this email already exists');

    const passwordHash = await hashPassword(dto.password, this.saltRounds);

    // Create the admin user + PENDING company + admin membership atomically.
    const user = await this.prisma.$transaction(async (tx) => {
      const admin = await tx.user.create({
        data: {
          email,
          passwordHash,
          fullName: dto.adminFullName.trim(),
          phone: dto.phone,
          role: UserRole.COMPANY_ADMIN,
        },
      });

      const company = await tx.company.create({
        data: {
          name: dto.companyName.trim(),
          email,
          phone: dto.phone,
          website: dto.website,
          industry: dto.industry,
          size: dto.size,
          status: CompanyStatus.PENDING,
          adminUserId: admin.id,
          billingEmail: email,
        },
      });

      const linked = await tx.user.update({
        where: { id: admin.id },
        data: { companyId: company.id },
      });

      await tx.companyMember.create({
        data: {
          companyId: company.id,
          userId: admin.id,
          roleInCompany: 'Administrator',
          status: CompanyMemberStatus.ACTIVE,
          permissions: companyAdminPermissions() as unknown as Prisma.InputJsonValue,
        },
      });

      return linked;
    });

    await this.audit.log({
      actorId: user.id,
      actorRole: user.role,
      action: 'REGISTER_COMPANY',
      entityType: 'Company',
      entityId: user.companyId,
      companyId: user.companyId,
      description: `Company "${dto.companyName}" registered, awaiting approval`,
      ipAddress: ctx.ipAddress,
    });

    return this.buildAuthResponse(user, ctx);
  }

  async login(dto: LoginDto, ctx: TokenContext) {
    const email = dto.email.toLowerCase().trim();

    // Rate-limit login attempts per email+IP (fail-open if Redis is down).
    const rlKey = `rl:login:${email}:${ctx.ipAddress ?? 'unknown'}`;
    const max = this.config.get<number>('rateLimit.loginMax', 10);
    const windowSec = this.config.get<number>('rateLimit.loginWindowSec', 300);
    const rl = await this.redis.hitRateLimit(rlKey, max, windowSec);
    if (rl.limited) {
      throw new HttpException(
        `Too many login attempts. Please try again in ${rl.ttl} seconds.`,
        HttpStatus.TOO_MANY_REQUESTS,
      );
    }

    const user = await this.prisma.user.findFirst({ where: { email, deletedAt: null } });
    const passwordOk = user ? await verifyPassword(dto.password, user.passwordHash) : false;

    if (!user || !passwordOk) {
      throw new UnauthorizedException('Invalid email or password');
    }
    if (!user.isActive) {
      throw new UnauthorizedException('Your account has been deactivated');
    }

    await this.redis.resetRateLimit(rlKey);
    await this.audit.log({
      actorId: user.id,
      actorRole: user.role,
      action: 'LOGIN',
      entityType: 'User',
      entityId: user.id,
      companyId: user.companyId,
      ipAddress: ctx.ipAddress,
    });

    return this.buildAuthResponse(user, ctx);
  }

  async refresh(refreshToken: string, ctx: TokenContext) {
    const { tokens, user } = await this.tokens.rotate(refreshToken, ctx);
    return {
      accessToken: tokens.accessToken,
      refreshToken: tokens.refreshToken,
      tokenType: 'Bearer',
      expiresIn: tokens.expiresIn,
      user: serializeUser(user),
    };
  }

  async logout(refreshToken: string | undefined, userId: string) {
    if (refreshToken) {
      await this.tokens.revoke(refreshToken);
    }
    await this.audit.log({
      actorId: userId,
      action: 'LOGOUT',
      entityType: 'User',
      entityId: userId,
    });
    return { message: 'Logged out successfully' };
  }

  async me(userId: string) {
    const user = await this.prisma.user.findFirst({ where: { id: userId, deletedAt: null } });
    if (!user) throw new NotFoundException('User not found');
    return serializeUser(user);
  }

  async forgotPassword(email: string) {
    const user = await this.prisma.user.findFirst({
      where: { email: email.toLowerCase().trim(), deletedAt: null },
    });
    if (!user) {
      throw new NotFoundException('User with this email does not exist');
    }

    // Generate a temporary password (ensuring 1 letter, 1 number, min length 8)
    const letters = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ';
    const numbers = '0123456789';
    const specials = '!@#$%^&*';
    let tempPassword = '';
    for (let i = 0; i < 4; i++) {
      tempPassword += letters.charAt(Math.floor(Math.random() * letters.length));
    }
    for (let i = 0; i < 3; i++) {
      tempPassword += numbers.charAt(Math.floor(Math.random() * numbers.length));
    }
    for (let i = 0; i < 3; i++) {
      tempPassword += specials.charAt(Math.floor(Math.random() * specials.length));
    }
    // Shuffle
    tempPassword = tempPassword.split('').sort(() => 0.5 - Math.random()).join('');

    // Hash it and update user password hash in DB
    const passwordHash = await hashPassword(tempPassword, this.saltRounds);
    await this.prisma.user.update({
      where: { id: user.id },
      data: { passwordHash },
    });

    // Send the email
    await this.emailService.sendPasswordResetEmail(user.email, tempPassword);

    return {
      message: 'A new temporary password has been successfully generated and sent to your email.',
    };
  }
}
