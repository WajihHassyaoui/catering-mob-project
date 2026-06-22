import { Injectable, Logger, UnauthorizedException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { JwtService } from '@nestjs/jwt';
import { User } from '@prisma/client';
import { createHash, randomBytes } from 'crypto';
import { PrismaService } from '../prisma/prisma.service';
import { JwtPayload } from '../common/types/authenticated-user';

export interface TokenContext {
  userAgent?: string;
  ipAddress?: string;
}

export interface IssuedTokens {
  accessToken: string;
  refreshToken: string;
  expiresIn: number; // access-token lifetime in seconds
}

/**
 * Issues short-lived JWT access tokens and opaque, rotating refresh tokens.
 *
 * Refresh tokens are random high-entropy strings; only their SHA-256 hash is
 * stored (deterministic so we can look them up). Each refresh rotates the token
 * within a "family"; presenting an already-revoked token triggers full-family
 * revocation (reuse detection) and forces re-login.
 */
@Injectable()
export class TokenService {
  private readonly logger = new Logger(TokenService.name);

  constructor(
    private readonly prisma: PrismaService,
    private readonly jwt: JwtService,
    private readonly config: ConfigService,
  ) {}

  private hash(token: string): string {
    return createHash('sha256').update(token).digest('hex');
  }

  private get accessSeconds(): number {
    return this.parseDuration(this.config.get<string>('jwt.accessExpiresIn', '15m'));
  }

  private get refreshSeconds(): number {
    return this.parseDuration(this.config.get<string>('jwt.refreshExpiresIn', '30d'));
  }

  /** Parse durations like "15m", "30d", "1h", "45s", or a plain number of seconds. */
  private parseDuration(value: string): number {
    const match = /^(\d+)\s*([smhd])?$/.exec(value.trim());
    if (!match) return 900;
    const amount = parseInt(match[1], 10);
    const unit = match[2] ?? 's';
    const factor = { s: 1, m: 60, h: 3600, d: 86400 }[unit] ?? 1;
    return amount * factor;
  }

  signAccessToken(user: Pick<User, 'id' | 'email' | 'role' | 'companyId'>): string {
    const payload: JwtPayload = {
      sub: user.id,
      email: user.email,
      role: user.role,
      companyId: user.companyId,
      type: 'access',
    };
    return this.jwt.sign(payload, {
      secret: this.config.get<string>('jwt.accessSecret'),
      expiresIn: this.config.get<string>('jwt.accessExpiresIn', '15m'),
    });
  }

  /** Issue a fresh access + refresh token pair (optionally continuing a family). */
  async issueTokens(
    user: Pick<User, 'id' | 'email' | 'role' | 'companyId'>,
    ctx: TokenContext = {},
    family?: string,
  ): Promise<IssuedTokens> {
    const accessToken = this.signAccessToken(user);
    const refreshToken = randomBytes(48).toString('hex');
    const expiresAt = new Date(Date.now() + this.refreshSeconds * 1000);

    await this.prisma.refreshToken.create({
      data: {
        userId: user.id,
        tokenHash: this.hash(refreshToken),
        family: family ?? randomBytes(16).toString('hex'),
        userAgent: ctx.userAgent?.slice(0, 255),
        ipAddress: ctx.ipAddress,
        expiresAt,
      },
    });

    return { accessToken, refreshToken, expiresIn: this.accessSeconds };
  }

  /** Rotate a refresh token, returning new tokens and the owning user. */
  async rotate(rawToken: string, ctx: TokenContext = {}): Promise<{ tokens: IssuedTokens; user: User }> {
    const tokenHash = this.hash(rawToken);
    const existing = await this.prisma.refreshToken.findUnique({ where: { tokenHash } });

    if (!existing) {
      throw new UnauthorizedException('Invalid refresh token');
    }

    if (existing.revokedAt) {
      // Token reuse — revoke the entire family as a safety measure.
      await this.prisma.refreshToken.updateMany({
        where: { family: existing.family, revokedAt: null },
        data: { revokedAt: new Date() },
      });
      this.logger.warn(`Refresh token reuse detected for user ${existing.userId}; family revoked`);
      throw new UnauthorizedException('Refresh token reuse detected. Please log in again.');
    }

    if (existing.expiresAt.getTime() < Date.now()) {
      throw new UnauthorizedException('Refresh token has expired. Please log in again.');
    }

    const user = await this.prisma.user.findFirst({
      where: { id: existing.userId, deletedAt: null },
    });
    if (!user || !user.isActive) {
      throw new UnauthorizedException('Account is inactive or no longer exists');
    }

    const tokens = await this.issueTokens(user, ctx, existing.family);
    const replacement = await this.prisma.refreshToken.findUnique({
      where: { tokenHash: this.hash(tokens.refreshToken) },
      select: { id: true },
    });

    await this.prisma.refreshToken.update({
      where: { id: existing.id },
      data: { revokedAt: new Date(), replacedByTokenId: replacement?.id },
    });

    return { tokens, user };
  }

  /** Revoke a single refresh token (logout). */
  async revoke(rawToken: string): Promise<void> {
    await this.prisma.refreshToken.updateMany({
      where: { tokenHash: this.hash(rawToken), revokedAt: null },
      data: { revokedAt: new Date() },
    });
  }

  /** Revoke every active refresh token for a user (e.g. password change / logout-all). */
  async revokeAllForUser(userId: string): Promise<void> {
    await this.prisma.refreshToken.updateMany({
      where: { userId, revokedAt: null },
      data: { revokedAt: new Date() },
    });
  }
}
