import { Inject, Injectable, Logger, OnModuleDestroy } from '@nestjs/common';
import Redis from 'ioredis';

export const REDIS_CLIENT = 'REDIS_CLIENT';

/**
 * Caching + rate-limiting helper backed by Redis (ioredis).
 *
 * Used for:
 *  - Caching frequent meal-catalog and analytics queries (`cacheAside`).
 *  - Login attempt rate limiting (`hitRateLimit`).
 *  - The Socket.IO Redis adapter (the raw client is reused there).
 *
 * Cache operations are best-effort: if Redis is unavailable the app keeps
 * working by falling back to the source of truth.
 */
@Injectable()
export class RedisService implements OnModuleDestroy {
  private readonly logger = new Logger(RedisService.name);

  constructor(@Inject(REDIS_CLIENT) private readonly client: Redis) {}

  getClient(): Redis {
    return this.client;
  }

  async get<T>(key: string): Promise<T | null> {
    try {
      const raw = await this.client.get(key);
      return raw ? (JSON.parse(raw) as T) : null;
    } catch (err) {
      this.logger.warn(`Redis GET failed for "${key}": ${(err as Error).message}`);
      return null;
    }
  }

  async set(key: string, value: unknown, ttlSeconds?: number): Promise<void> {
    try {
      const payload = JSON.stringify(value);
      if (ttlSeconds && ttlSeconds > 0) {
        await this.client.set(key, payload, 'EX', ttlSeconds);
      } else {
        await this.client.set(key, payload);
      }
    } catch (err) {
      this.logger.warn(`Redis SET failed for "${key}": ${(err as Error).message}`);
    }
  }

  async del(...keys: string[]): Promise<void> {
    if (keys.length === 0) return;
    try {
      await this.client.del(...keys);
    } catch (err) {
      this.logger.warn(`Redis DEL failed: ${(err as Error).message}`);
    }
  }

  /** Removes every key matching a glob pattern (e.g. `meals:*`). */
  async delByPattern(pattern: string): Promise<void> {
    try {
      const stream = this.client.scanStream({ match: pattern, count: 100 });
      const pipeline = this.client.pipeline();
      let found = false;
      for await (const keys of stream) {
        for (const key of keys as string[]) {
          pipeline.del(key);
          found = true;
        }
      }
      if (found) await pipeline.exec();
    } catch (err) {
      this.logger.warn(`Redis DEL pattern "${pattern}" failed: ${(err as Error).message}`);
    }
  }

  /**
   * Cache-aside helper: return the cached value or compute, store and return it.
   */
  async cacheAside<T>(key: string, ttlSeconds: number, factory: () => Promise<T>): Promise<T> {
    const cached = await this.get<T>(key);
    if (cached !== null) return cached;
    const fresh = await factory();
    await this.set(key, fresh, ttlSeconds);
    return fresh;
  }

  /**
   * Fixed-window rate limiter. Returns the current count and whether the limit
   * has been exceeded for this window.
   */
  async hitRateLimit(
    key: string,
    max: number,
    windowSeconds: number,
  ): Promise<{ count: number; limited: boolean; ttl: number }> {
    try {
      const count = await this.client.incr(key);
      if (count === 1) {
        await this.client.expire(key, windowSeconds);
      }
      const ttl = await this.client.ttl(key);
      return { count, limited: count > max, ttl: ttl < 0 ? windowSeconds : ttl };
    } catch (err) {
      // Fail open — never block auth because the cache is down.
      this.logger.warn(`Redis rate-limit failed for "${key}": ${(err as Error).message}`);
      return { count: 0, limited: false, ttl: windowSeconds };
    }
  }

  async resetRateLimit(key: string): Promise<void> {
    await this.del(key);
  }

  onModuleDestroy(): void {
    this.client.disconnect();
  }
}
