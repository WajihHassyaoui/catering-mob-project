import * as Joi from 'joi';

/**
 * Validates and coerces environment variables at application startup.
 * The app will refuse to boot if required secrets are missing or malformed.
 */
export const envValidationSchema = Joi.object({
  NODE_ENV: Joi.string()
    .valid('development', 'production', 'test')
    .default('development'),
  PORT: Joi.number().port().default(3000),
  API_PREFIX: Joi.string().default('v1'),
  CORS_ORIGINS: Joi.string().default('*'),

  // Database
  DATABASE_URL: Joi.string().uri({ scheme: ['postgresql', 'postgres'] }).required(),

  // Redis
  REDIS_HOST: Joi.string().default('localhost'),
  REDIS_PORT: Joi.number().port().default(6379),
  REDIS_PASSWORD: Joi.string().allow('').default(''),
  REDIS_URL: Joi.string().default('redis://localhost:6379'),

  // JWT / Auth
  JWT_ACCESS_SECRET: Joi.string().min(16).required(),
  JWT_ACCESS_EXPIRES_IN: Joi.string().default('15m'),
  JWT_REFRESH_SECRET: Joi.string().min(16).required(),
  JWT_REFRESH_EXPIRES_IN: Joi.string().default('30d'),
  BCRYPT_SALT_ROUNDS: Joi.number().min(8).max(15).default(12),

  // Rate limiting
  THROTTLE_TTL: Joi.number().default(60),
  THROTTLE_LIMIT: Joi.number().default(120),
  LOGIN_RATE_LIMIT_MAX: Joi.number().default(10),
  LOGIN_RATE_LIMIT_WINDOW_SEC: Joi.number().default(300),

  // Payments
  PAYMENT_WEBHOOK_SECRET: Joi.string().default('change_me_webhook_secret'),
  PAYMENT_CURRENCY: Joi.string().length(3).default('USD'),

  // Business defaults
  DEFAULT_TAX_RATE: Joi.number().min(0).max(1).default(0.08),
  DEFAULT_DELIVERY_FEE: Joi.number().min(0).default(4.99),
  INVOICE_DUE_DAYS: Joi.number().min(1).default(15),

  // Cache
  CACHE_MEALS_TTL: Joi.number().default(120),
  CACHE_ANALYTICS_TTL: Joi.number().default(300),
});
