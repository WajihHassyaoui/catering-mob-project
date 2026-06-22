import { ForbiddenException, Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { serializeAddress, serializeUser } from '../common/serializers/user.serializer';
import { UpdateProfileDto } from './dto/update-profile.dto';
import { CreateAddressDto, UpdateAddressDto } from './dto/address.dto';

@Injectable()
export class UsersService {
  constructor(private readonly prisma: PrismaService) {}

  async getProfile(userId: string) {
    const user = await this.prisma.user.findFirst({ where: { id: userId, deletedAt: null } });
    if (!user) throw new NotFoundException('User not found');
    return serializeUser(user);
  }

  async updateProfile(userId: string, dto: UpdateProfileDto) {
    const user = await this.prisma.user.update({
      where: { id: userId },
      data: {
        fullName: dto.fullName,
        phone: dto.phone,
        avatarUrl: dto.avatarUrl,
        dietaryPreferences: dto.dietaryPreferences,
        allergyTags: dto.allergyTags,
      },
    });
    return serializeUser(user);
  }

  async listAddresses(userId: string) {
    const addresses = await this.prisma.address.findMany({
      where: { userId },
      orderBy: [{ isDefault: 'desc' }, { createdAt: 'desc' }],
    });
    return addresses.map(serializeAddress);
  }

  async createAddress(userId: string, dto: CreateAddressDto) {
    return this.prisma.$transaction(async (tx) => {
      if (dto.isDefault) {
        await tx.address.updateMany({ where: { userId }, data: { isDefault: false } });
      }
      const created = await tx.address.create({
        data: {
          userId,
          label: dto.label,
          street: dto.street,
          city: dto.city,
          state: dto.state,
          zip: dto.zip,
          country: dto.country ?? 'United States',
          isDefault: dto.isDefault ?? false,
          latitude: dto.latitude,
          longitude: dto.longitude,
        },
      });
      return serializeAddress(created);
    });
  }

  async updateAddress(userId: string, id: string, dto: UpdateAddressDto) {
    await this.assertAddressOwner(userId, id);
    return this.prisma.$transaction(async (tx) => {
      if (dto.isDefault) {
        await tx.address.updateMany({ where: { userId }, data: { isDefault: false } });
      }
      const updated = await tx.address.update({ where: { id }, data: { ...dto } });
      return serializeAddress(updated);
    });
  }

  async deleteAddress(userId: string, id: string) {
    await this.assertAddressOwner(userId, id);
    await this.prisma.address.delete({ where: { id } });
    return { message: 'Address deleted' };
  }

  async setDefaultAddress(userId: string, id: string) {
    await this.assertAddressOwner(userId, id);
    await this.prisma.$transaction([
      this.prisma.address.updateMany({ where: { userId }, data: { isDefault: false } }),
      this.prisma.address.update({ where: { id }, data: { isDefault: true } }),
    ]);
    return { message: 'Default address updated' };
  }

  private async assertAddressOwner(userId: string, id: string): Promise<void> {
    const address = await this.prisma.address.findUnique({ where: { id }, select: { userId: true } });
    if (!address) throw new NotFoundException('Address not found');
    if (address.userId !== userId) throw new ForbiddenException('Not your address');
  }
}
