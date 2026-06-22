import { Global, Module } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import Redis from 'ioredis';
import { REDIS_CLIENT, RedisService } from './redis.service';

/**
 * Provides a single shared ioredis connection app-wide (caching, rate limiting,
 * and the Socket.IO adapter all reuse it).
 */
@Global()
@Module({
  providers: [
    {
      provide: REDIS_CLIENT,
      inject: [ConfigService],
      useFactory: (config: ConfigService): Redis => {
        const host = config.get<string>('redis.host', 'localhost');
        const port = config.get<number>('redis.port', 6379);
        const password = config.get<string>('redis.password', '');
        return new Redis({
          host,
          port,
          password: password || undefined,
          maxRetriesPerRequest: null,
          lazyConnect: false,
          retryStrategy: (times) => Math.min(times * 200, 2000),
        });
      },
    },
    RedisService,
  ],
  exports: [REDIS_CLIENT, RedisService],
})
export class RedisModule {}
