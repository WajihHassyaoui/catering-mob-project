# Platter Catering — Backend API

Production-ready **NestJS** backend for **Platter Catering**, a premium corporate food‑ordering, meal‑prep and event‑catering platform. It replaces the Flutter app's mock repositories with real REST + Socket.IO APIs.

> Built to drop straight into the existing Flutter client (`../flutter`): the wire format is **snake_case**, money is JSON numbers, auth tokens are returned at the top level, and the base path is `/v1` — exactly what the app's Dio client and models expect.

---

## ✨ Tech stack

| Concern | Choice |
| --- | --- |
| Framework | NestJS 10 (modular, DI, guards, interceptors) |
| Database | PostgreSQL + Prisma ORM (Decimal money, soft delete, audit trail) |
| Cache / pub-sub | Redis (ioredis) — catalog & analytics cache, login rate limit, Socket.IO adapter |
| Realtime | Socket.IO with JWT-authenticated connections + rooms |
| Auth | JWT access tokens + rotating refresh tokens (reuse detection), bcrypt |
| Validation | class-validator / class-transformer + global `ValidationPipe` |
| Docs | Swagger / OpenAPI at `/docs` |
| Security | Helmet, CORS, throttling, env validation (Joi) |
| Infra | Docker Compose (Postgres + Redis), multi-stage Dockerfile |

---

## 🏗 Architecture overview

```
Client (Flutter / Dio)  ──REST──▶  NestJS controllers ──▶ services ──▶ Prisma ──▶ PostgreSQL
        ▲    ▲                                   │
        │    └────────── Socket.IO ◀── RealtimeGateway ◀── domain events (EventEmitter2)
        │                                         │
        └───────────────────────────── Redis (cache · rate limit · socket adapter)
```

- **Edge translation** keeps the codebase idiomatic camelCase while speaking snake_case to Flutter:
  - `CamelCaseMiddleware` rewrites incoming request bodies/queries → camelCase.
  - `ResponseTransformInterceptor` rewrites responses → snake_case and converts Prisma `Decimal` → JSON number.
- **Decoupled side effects:** services emit domain events; a `RealtimeListener` pushes Socket.IO events and a `NotificationsListener` persists notifications — neither is hard-wired into business logic.
- **Authorization** is layered: `JwtAuthGuard` (global) → `RolesGuard` (`@Roles`) → `PermissionsGuard` (`@RequirePermissions` for company members) → `CompanyApprovedGuard` (company features locked until approved).
- **Audit trail:** sensitive admin/company actions write `AuditLog` rows.

### Module map

`auth` · `users` · `companies` · `company-members` · `meals` · `orders` · `group-orders` · `catering` · `invoices` · `payments` · `notifications` · `analytics` · `admin` · `realtime` · `audit-logs` · `common` · `prisma` · `redis`

---

## 🚀 Quick start

### 1. Prerequisites
- Node.js ≥ 20
- Docker + Docker Compose (for Postgres & Redis) — or your own Postgres/Redis

### 2. Install & configure
```bash
cd backend
npm install
cp .env.example .env        # adjust secrets for production
```

### 3. Start infrastructure (Postgres + Redis)
```bash
docker compose up -d        # starts postgres:5432 and redis:6379
```

### 4. Migrate & seed the database
```bash
npm run prisma:generate     # generate the Prisma client
npm run prisma:migrate      # create + apply the initial migration (dev)
npm run db:seed             # load demo data (idempotent)
```
> For a non-interactive / CI or production deploy use `npm run prisma:deploy` (applies committed migrations without a shadow database).

### 5. Run the API
```bash
npm run start:dev           # watch mode
# or
npm run build && npm run start:prod
```

- API base URL: **http://localhost:3000/v1**
- Swagger docs: **http://localhost:3000/docs**
- Socket.IO: **ws://localhost:3000**

### Run everything in containers (optional)
```bash
docker compose --profile full up --build   # postgres + redis + api (runs migrate deploy on boot)
```

---

## 👤 Demo accounts (after seeding)

| Role | Email | Password |
| --- | --- | --- |
| Client / Employee | `client@platter.com` | `Password123!` |
| Company Admin | `company@platter.com` | `Password123!` |
| Platter Admin | `admin@platter.com` | `Admin123!` |

Handy demo codes: **company invite code** `TECHFLOW-DEMO1` · **group-order join code** `LUNCH-DEMO1`.

---

## 📡 API contract (Flutter / Dio)

### Response shapes
- **Auth token endpoints** return tokens at the top level (the Dio interceptor reads `response.data['access_token']`):
  ```json
  {
    "access_token": "…",
    "refresh_token": "…",
    "token_type": "Bearer",
    "expires_in": 900,
    "user": { "id": "…", "email": "…", "full_name": "…", "role": "client", "company_id": "…", "is_email_verified": false, "created_at": "…" }
  }
  ```
- **Collections** are paginated: `{ "data": [ … ], "meta": { "total", "page", "limit", "total_pages", "has_next", "has_prev" } }`.
- **Single resources** are returned directly (snake_case).
- **Errors** always include a `message` field (the Dio client surfaces it):
  ```json
  { "status_code": 403, "error": "FORBIDDEN", "message": "…", "path": "/v1/orders", "timestamp": "…" }
  ```

### Conventions
- All JSON keys are **snake_case**. Money is a **number**. Dates are **ISO-8601**.
- `role` is `client | company | admin` (internally `CLIENT | COMPANY_ADMIN | PLATTER_ADMIN`).
- Statuses are lowercase (`pending`, `out_for_delivery`, `quoted`, …).

### Key endpoints (see Swagger for the full list)

| Area | Endpoints |
| --- | --- |
| Auth | `POST /auth/login` · `POST /auth/register/client` · `POST /auth/register/company` · `POST /auth/refresh` · `POST /auth/logout` · `GET /auth/me` |
| Profile | `GET/PATCH /users/me` · `GET/POST /users/me/addresses` · `PATCH/DELETE /users/me/addresses/:id` |
| Meals | `GET /meals` (filter: `category_id`, `dietary_tags`, `allergens`, `min_price`, `max_price`, `min_calories`, `max_calories`, `featured`, `search`, `page`, `limit`, `sort_by`, `sort_order`) · `GET /meals/categories` · `GET /meals/:id` |
| Orders | `POST /orders` · `GET /orders/my` · `GET /orders/:id` · `POST /orders/:id/cancel` |
| Group orders | `GET /group-orders/my` · `POST /group-orders/join` · `POST /group-orders/:id/items` · `POST/GET /company/group-orders` · `PATCH /company/group-orders/:id/close` |
| Catering | `GET /catering/packages` · `POST /catering-requests` · `POST/GET /company/catering-requests` · `PATCH /company/catering-requests/:id/accept-quote` |
| Company | `GET/PATCH /company/profile` (alias `/companies/me`) · `POST /company/invite-code` · `GET/POST /company/members` · `PATCH/DELETE /company/members/:id` |
| Billing | `GET /company/invoices` · `GET /company/payments` · `POST /payments/create-intent` · `POST /payments/webhook` |
| Notifications | `GET /notifications` · `PATCH /notifications/:id/read` · `PATCH /notifications/read-all` |
| Analytics | `GET /company/analytics` · `GET /admin/analytics` |
| Admin | `GET /admin/companies` · `PATCH /admin/companies/:id/{approve,reject,suspend}` · `GET/POST/PATCH/DELETE /admin/meals` · `GET /admin/orders` · `PATCH /admin/orders/:id/status` · `POST /admin/catering-requests/:id/quote` · `GET/POST /admin/invoices` · `GET /admin/analytics` |

---

## 🔌 Realtime (Socket.IO)

Authenticate the connection with the JWT access token via `auth.token` (or `?token=` / `Authorization` header):

```dart
final socket = io('http://localhost:3000', <String, dynamic>{
  'transports': ['websocket'],
  'auth': {'token': accessToken},
});
socket.on('connected', (d) => print('rooms: ${d['rooms']}'));
socket.on('order.status.updated', (d) => /* update UI */);
socket.on('notification.created', (d) => /* badge + toast */);
// Optionally subscribe to a specific order/group-order room:
socket.emit('subscribe:order', {'order_id': orderId});
```

**Rooms:** `user:{userId}` · `company:{companyId}` · `order:{orderId}` · `group-order:{groupOrderId}` · `admin` (auto-joined by role).

**Server → client events:** `order.status.updated`, `notification.created`, `group-order.updated`, `group-order.participant.joined`, `group-order.item.added`, `group-order.closed`, `catering.quote.updated`, `catering.request.updated`, `company.approval.updated`, `invoice.updated`, `payment.updated`, `dashboard.event` (admin). All payloads are snake_case.

Across multiple API instances, events fan out via the **Redis Socket.IO adapter**.

---

## ⚙️ Environment variables

Validated at startup (`src/config/env.validation.ts`) — the app refuses to boot if required secrets are missing. See `.env.example` for the full list. Highlights:

| Variable | Purpose |
| --- | --- |
| `DATABASE_URL` | PostgreSQL connection string |
| `REDIS_HOST` / `REDIS_PORT` / `REDIS_PASSWORD` | Redis connection |
| `JWT_ACCESS_SECRET` / `JWT_REFRESH_SECRET` | **Replace in production** (≥ 32 random chars) |
| `JWT_ACCESS_EXPIRES_IN` / `JWT_REFRESH_EXPIRES_IN` | Token lifetimes (`15m`, `30d`) |
| `BCRYPT_SALT_ROUNDS` | Password hashing cost |
| `CORS_ORIGINS` | Comma-separated allowed origins (`*` for dev) |
| `LOGIN_RATE_LIMIT_MAX` / `_WINDOW_SEC` | Login attempt throttling |
| `PAYMENT_WEBHOOK_SECRET` | HMAC secret for payment webhook verification |
| `DEFAULT_TAX_RATE` / `DEFAULT_DELIVERY_FEE` / `INVOICE_DUE_DAYS` | Business defaults |

---

## 🔐 Security

- bcrypt password hashing · JWT access tokens · **rotating** refresh tokens with reuse detection, revoked on logout.
- Global input validation + whitelisting; Helmet headers; configurable CORS; request throttling + Redis-backed login rate limiting.
- Role + permission + company-approval guards on every protected route; admin routes isolated under `/admin/*`.
- Audit logging for sensitive actions; payment webhook signature verification (HMAC-SHA256 placeholder — wire your provider).
- Secrets only via environment; nothing hard-coded.

---

## 📜 npm scripts

| Script | Description |
| --- | --- |
| `npm run start:dev` | Run in watch mode |
| `npm run build` / `start:prod` | Compile to `dist/` / run compiled app |
| `npm run prisma:generate` | Generate Prisma client |
| `npm run prisma:migrate` | Create + apply a dev migration |
| `npm run prisma:deploy` | Apply migrations (CI/production) |
| `npm run prisma:studio` | Open Prisma Studio |
| `npm run db:seed` | Seed demo data |
| `npm run db:reset` | Drop, re-migrate and re-seed |

---

## 🗂 Project structure

```
backend/
├── prisma/
│   ├── schema.prisma          # data model: enums, relations, indexes, soft delete
│   ├── migrations/            # generated SQL migrations
│   └── seed.ts                # demo users, meals, companies, group orders, catering, invoices
├── src/
│   ├── main.ts                # bootstrap: helmet, CORS, prefix, validation, Swagger, socket adapter
│   ├── app.module.ts          # wiring + global guards/interceptors/filter + middleware
│   ├── config/                # configuration factory + Joi env validation
│   ├── common/                # decorators, guards, filters, interceptors, middleware, dto, utils, serializers, events
│   ├── prisma/ · redis/       # infrastructure modules
│   ├── auth/                  # JWT + refresh rotation, strategy, guards
│   ├── users/ companies/ company-members/
│   ├── meals/ orders/ group-orders/ catering/
│   ├── invoices/ payments/ notifications/
│   ├── analytics/ admin/ audit-logs/
│   └── realtime/              # Socket.IO gateway, service, listeners, Redis adapter
├── docker-compose.yml · Dockerfile · .env.example
```

---

## 🔗 Pointing the Flutter app at this backend

In `flutter/lib/core/network/api_endpoints.dart` set:
```dart
static const String baseUrl = 'http://10.0.2.2:3000/v1';   // Android emulator
// iOS simulator / web:   'http://localhost:3000/v1'
// physical device:       'http://<your-LAN-ip>:3000/v1'
```
The existing Dio client, auth interceptor (refresh flow), and `*_model.dart` parsers work unchanged — the response format already matches. Then swap each mock repository for one that calls `ApiClient`.
