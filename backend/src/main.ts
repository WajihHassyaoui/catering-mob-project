import { Logger, ValidationPipe } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { NestFactory } from '@nestjs/core';
import { NestExpressApplication } from '@nestjs/platform-express';
import { DocumentBuilder, SwaggerModule } from '@nestjs/swagger';
import helmet from 'helmet';
import type { Redis } from 'ioredis';
import { AppModule } from './app.module';
import { PrismaService } from './prisma/prisma.service';
import { REDIS_CLIENT } from './redis/redis.service';
import { RedisIoAdapter } from './realtime/redis-io.adapter';

async function bootstrap(): Promise<void> {
  const logger = new Logger('Bootstrap');
  const app = await NestFactory.create<NestExpressApplication>(AppModule, {
    rawBody: true, // needed for payment webhook signature verification
  });

  const config = app.get(ConfigService);
  const port = config.get<number>('app.port', 3000);
  const apiPrefix = config.get<string>('app.apiPrefix', 'v1');
  const corsOrigins = config.get<string[]>('app.corsOrigins', ['*']);

  // Security headers
  app.use(helmet({ crossOriginResourcePolicy: { policy: 'cross-origin' } }));

  // CORS for the Flutter app (web/mobile)
  const allowAll = corsOrigins.includes('*');
  app.enableCors({
    origin: allowAll ? true : corsOrigins,
    credentials: true,
    methods: ['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'OPTIONS'],
    allowedHeaders: ['Content-Type', 'Authorization', 'Accept'],
  });

  // Versioned global prefix -> matches https://api.plattercatering.com/v1
  app.setGlobalPrefix(apiPrefix);

  // Global validation
  app.useGlobalPipes(
    new ValidationPipe({
      whitelist: true,
      transform: true,
      transformOptions: { enableImplicitConversion: false },
      validationError: { target: false },
    }),
  );

  // Socket.IO Redis adapter (best-effort; falls back to in-memory if Redis down)
  try {
    const redis = app.get<Redis>(REDIS_CLIENT);
    const redisAdapter = new RedisIoAdapter(app, redis);
    await redisAdapter.connectToRedis();
    app.useWebSocketAdapter(redisAdapter);
    logger.log('Socket.IO Redis adapter enabled');
  } catch (err) {
    logger.warn(`Socket.IO Redis adapter unavailable, using in-memory: ${(err as Error).message}`);
  }

  // Swagger / OpenAPI
  const swaggerConfig = new DocumentBuilder()
    .setTitle('Platter Catering API')
    .setDescription(
      'REST + Socket.IO backend for Platter Catering — corporate food ordering, meal prep & event catering.',
    )
    .setVersion('1.0.0')
    .addBearerAuth({ type: 'http', scheme: 'bearer', bearerFormat: 'JWT' })
    .addServer(`/${apiPrefix}`)
    .build();
  const document = SwaggerModule.createDocument(app, swaggerConfig);
  SwaggerModule.setup('docs', app, document, {
    swaggerOptions: { persistAuthorization: true },
  });

  // Graceful shutdown (closes Prisma + Nest cleanly)
  const prisma = app.get(PrismaService);
  await prisma.enableShutdownHooks(app);
  app.enableShutdownHooks();

  await app.listen(port, '0.0.0.0');
  logger.log(`🚀 Platter Catering API running on http://localhost:${port}/${apiPrefix}`);
  logger.log(`📚 Swagger docs at http://localhost:${port}/docs`);
}

void bootstrap();
