/**
 * Strongly-typed configuration factory consumed via `ConfigService`.
 * Access with: configService.get('jwt.accessSecret', { infer: true })
 */
export interface AppConfig {
  env: string;
  port: number;
  apiPrefix: string;
  corsOrigins: string[];
}

export interface JwtConfig {
  accessSecret: string;
  accessExpiresIn: string;
  refreshSecret: string;
  refreshExpiresIn: string;
  bcryptSaltRounds: number;
}

export interface RedisConfig {
  host: string;
  port: number;
  password: string;
  url: string;
}

export interface RateLimitConfig {
  ttl: number;
  limit: number;
  loginMax: number;
  loginWindowSec: number;
}

export interface PaymentConfig {
  webhookSecret: string;
  currency: string;
}

export interface BusinessConfig {
  taxRate: number;
  deliveryFee: number;
  invoiceDueDays: number;
}

export interface CacheConfig {
  mealsTtl: number;
  analyticsTtl: number;
}

export interface Configuration {
  app: AppConfig;
  databaseUrl: string;
  jwt: JwtConfig;
  redis: RedisConfig;
  rateLimit: RateLimitConfig;
  payment: PaymentConfig;
  business: BusinessConfig;
  cache: CacheConfig;
}

export default (): Configuration => ({
  app: {
    env: process.env.NODE_ENV ?? 'development',
    port: parseInt(process.env.PORT ?? '3000', 10),
    apiPrefix: process.env.API_PREFIX ?? 'v1',
    corsOrigins: (process.env.CORS_ORIGINS ?? '*')
      .split(',')
      .map((o) => o.trim())
      .filter(Boolean),
  },
  databaseUrl: process.env.DATABASE_URL as string,
  jwt: {
    accessSecret: process.env.JWT_ACCESS_SECRET as string,
    accessExpiresIn: process.env.JWT_ACCESS_EXPIRES_IN ?? '15m',
    refreshSecret: process.env.JWT_REFRESH_SECRET as string,
    refreshExpiresIn: process.env.JWT_REFRESH_EXPIRES_IN ?? '30d',
    bcryptSaltRounds: parseInt(process.env.BCRYPT_SALT_ROUNDS ?? '12', 10),
  },
  redis: {
    host: process.env.REDIS_HOST ?? 'localhost',
    port: parseInt(process.env.REDIS_PORT ?? '6379', 10),
    password: process.env.REDIS_PASSWORD ?? '',
    url: process.env.REDIS_URL ?? 'redis://localhost:6379',
  },
  rateLimit: {
    ttl: parseInt(process.env.THROTTLE_TTL ?? '60', 10),
    limit: parseInt(process.env.THROTTLE_LIMIT ?? '120', 10),
    loginMax: parseInt(process.env.LOGIN_RATE_LIMIT_MAX ?? '10', 10),
    loginWindowSec: parseInt(process.env.LOGIN_RATE_LIMIT_WINDOW_SEC ?? '300', 10),
  },
  payment: {
    webhookSecret: process.env.PAYMENT_WEBHOOK_SECRET ?? 'change_me_webhook_secret',
    currency: process.env.PAYMENT_CURRENCY ?? 'USD',
  },
  business: {
    taxRate: parseFloat(process.env.DEFAULT_TAX_RATE ?? '0.08'),
    deliveryFee: parseFloat(process.env.DEFAULT_DELIVERY_FEE ?? '4.99'),
    invoiceDueDays: parseInt(process.env.INVOICE_DUE_DAYS ?? '15', 10),
  },
  cache: {
    mealsTtl: parseInt(process.env.CACHE_MEALS_TTL ?? '120', 10),
    analyticsTtl: parseInt(process.env.CACHE_ANALYTICS_TTL ?? '300', 10),
  },
});
