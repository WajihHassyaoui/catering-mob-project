import { MiddlewareConsumer, Module, NestModule } from '@nestjs/common';
import { ConfigModule, ConfigService } from '@nestjs/config';
import { APP_FILTER, APP_GUARD, APP_INTERCEPTOR } from '@nestjs/core';
import { EventEmitterModule } from '@nestjs/event-emitter';
import { ThrottlerGuard, ThrottlerModule } from '@nestjs/throttler';

import configuration from './config/configuration';
import { envValidationSchema } from './config/env.validation';

import { PrismaModule } from './prisma/prisma.module';
import { RedisModule } from './redis/redis.module';
import { CommonModule } from './common/common.module';
import { AuditLogsModule } from './audit-logs/audit-logs.module';
import { RealtimeModule } from './realtime/realtime.module';
import { NotificationsModule } from './notifications/notifications.module';
import { AuthModule } from './auth/auth.module';
import { UsersModule } from './users/users.module';
import { CompaniesModule } from './companies/companies.module';
import { CompanyMembersModule } from './company-members/company-members.module';
import { MealsModule } from './meals/meals.module';
import { OrdersModule } from './orders/orders.module';
import { GroupOrdersModule } from './group-orders/group-orders.module';
import { CateringModule } from './catering/catering.module';
import { InvoicesModule } from './invoices/invoices.module';
import { PaymentsModule } from './payments/payments.module';
import { AnalyticsModule } from './analytics/analytics.module';
import { AdminModule } from './admin/admin.module';
import { FavoritesModule } from './favorites/favorites.module';
import { ReviewsModule } from './reviews/reviews.module';
import { MealPrepModule } from './meal-prep/meal-prep.module';
import { DepartmentsModule } from './departments/departments.module';

import { JwtAuthGuard } from './common/guards/jwt-auth.guard';
import { AllExceptionsFilter } from './common/filters/all-exceptions.filter';
import { ResponseTransformInterceptor } from './common/interceptors/response-transform.interceptor';
import { LoggingInterceptor } from './common/interceptors/logging.interceptor';
import { CamelCaseMiddleware } from './common/middleware/camel-case.middleware';

@Module({
  imports: [
    ConfigModule.forRoot({
      isGlobal: true,
      load: [configuration],
      validationSchema: envValidationSchema,
      validationOptions: { abortEarly: false },
    }),
    ThrottlerModule.forRootAsync({
      inject: [ConfigService],
      useFactory: (config: ConfigService) => ({
        throttlers: [
          {
            ttl: config.get<number>('rateLimit.ttl', 60) * 1000,
            limit: config.get<number>('rateLimit.limit', 120),
          },
        ],
      }),
    }),
    EventEmitterModule.forRoot({ wildcard: false, delimiter: '.' }),

    // Infrastructure (global)
    PrismaModule,
    RedisModule,
    CommonModule,
    AuditLogsModule,
    RealtimeModule,

    // Features
    AuthModule,
    UsersModule,
    CompaniesModule,
    CompanyMembersModule,
    MealsModule,
    OrdersModule,
    GroupOrdersModule,
    CateringModule,
    InvoicesModule,
    PaymentsModule,
    NotificationsModule,
    AnalyticsModule,
    AdminModule,
    FavoritesModule,
    ReviewsModule,
    MealPrepModule,
    DepartmentsModule,
  ],
  providers: [
    { provide: APP_GUARD, useClass: ThrottlerGuard },
    { provide: APP_GUARD, useClass: JwtAuthGuard },
    { provide: APP_INTERCEPTOR, useClass: LoggingInterceptor },
    { provide: APP_INTERCEPTOR, useClass: ResponseTransformInterceptor },
    { provide: APP_FILTER, useClass: AllExceptionsFilter },
  ],
})
export class AppModule implements NestModule {
  configure(consumer: MiddlewareConsumer): void {
    // Normalise incoming snake_case payloads to camelCase before validation.
    consumer.apply(CamelCaseMiddleware).forRoutes('*');
  }
}
