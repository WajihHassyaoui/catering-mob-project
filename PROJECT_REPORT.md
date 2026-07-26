# Platter Catering — Project Technical Report

Platter Catering is a premium, high-fidelity corporate catering, group meal coordination, and employee lunch-benefit platform. It spans a cross-platform **Flutter Frontend** (mobile and web) and a scalable **NestJS Backend** backed by a PostgreSQL database managed via Prisma ORM.

---

## 🏗️ 1. Architecture & Technology Stack

The project splits into a cross-platform mobile frontend and a containerized enterprise backend.

```mermaid
graph TD
    ClientApp[Flutter Frontend App] -->|HTTPS / WSS| NestBackend[NestJS REST & Gateway Backend]
    NestBackend -->|Prisma Client| Postgres[(PostgreSQL DB)]
    NestBackend -->|Caching & Sockets| Redis[(Redis Cache / Session)]
```

### 📱 Frontend Stack (Flutter)
- **Framework**: `Flutter SDK ^3.4.0` (Targeting iOS, Android, and Web).
- **Architecture**: Clean Architecture with a **Feature-First** structure.
- **State Management**: `Riverpod ^2.5.1` (used for reactive updates, caching, and dependency injection).
- **Navigation**: `GoRouter ^14.2.7` (supports declarative routing, deep linking, and role-based redirect guards).
- **Networking**: `Dio ^5.4.3` (HTTP client configured with interceptors, token refreshers, and custom headers).
- **Storage**: `Flutter Secure Storage ^9.2.2` (encrypted key-value pairs for auth credentials) and `Shared Preferences ^2.3.2` (lightweight state caching).
- **Animations**: `Flutter Animate ^4.5.0` (entrance curves, list staggers, and button scale micro-interactions).
- **Visuals**: `Shimmer ^3.0.0` (skeleton loader templates during network latency).

### 🖥️ Backend Stack (NestJS & PostgreSQL)
- **Runtime & Language**: `Node.js` with `TypeScript` (enterprise NestJS framework).
- **Database Layer**: `Prisma ORM` interfacing with `PostgreSQL`.
- **Session & Realtime**: `Redis` (session store and socket events gateway) and `Socket.io` (realtime notification broadcasts).
- **Containerization**: `Docker` and `Docker Compose` (pre-configured databases, redis, and app containers).

---

## 📂 2. Project Directory Structure

### 📱 Frontend Directory (`/frontend/`)
```text
lib/
├── main.dart                   # Application entry point, executes ProviderScope.
├── app/                        # Global application configuration
│   ├── app.dart                # Main MaterialApp widget, handles routing and themes.
│   ├── router.dart             # GoRouter setup with role-based auth redirect guards.
│   └── theme.dart              # Custom visual theme (palette mapping, font weights).
├── core/                       # Core system files shared across features
│   ├── constants/              # System variables (Colors, Spacing, Typography).
│   ├── network/                # ApiClient configuration and endpoint constants.
│   ├── storage/                # SecureStorage token manager.
│   └── utils/                  # Input validation routines.
├── shared/                     # Globally shared models and widgets
│   ├── mock_data/              # Local JSON files representing users, meals, and orders.
│   ├── models/                 # Strong data models (User, Meal, Order, Catering).
│   └── widgets/                # Premium custom widgets (GlassCard, AuthButtons, TextFields).
└── features/                   # Core business features by user persona
    ├── auth/                   # Registration, login, and approval gateways.
    ├── client/                 # Employee meal catalog, cart, group order, and tracking.
    ├── company/                # HR analytics, rosters, event booking, and ACH billing.
    └── admin/                  # Back-office menus, quotes, verification, and dispatch.
```

### 🖥️ Backend Directory (`/backend/`)
```text
src/
├── main.ts                     # Express/Nest application bootstrap, handles CORS and validation.
├── app.module.ts               # Imports and links all features and Prisma module.
├── prisma/                     # Database schemas, migrations, and seed scripts.
└── modules/                    # API modules containing Controllers, Services, and DTOs:
    ├── auth/                   # JWT generation, token rotation, and password hashing.
    ├── users/                  # User profile and address manager.
    ├── companies/              # Corporate profiles, verification, and spending limits.
    ├── company-members/        # HR rosters, spending limit controls, and invites.
    ├── meals/                  # Gourmet meal catalogs, dietary tags, and allergens.
    ├── orders/                 # Order logs, item captures, and tracking workflows.
    ├── group-orders/           # Joint ordering codes, deadlines, and participants.
    ├── catering/               # Catering request quoting desk, packages, and bookings.
    ├── invoices/               # Monthly billing calculations, ACH statements, and logs.
    ├── payments/               # Stripe/payment intent records and processors.
    ├── meal-prep/              # Weekly recurring meal subscriptions.
    ├── notifications/          # Real-time event notifications and read states.
    └── audit-logs/             # Security log tracer capturing administrative actions.
```

---

## 📊 3. Database Schema Design (Prisma Models Analysis)

The PostgreSQL schema is structured around business operations, organizations, and access levels.

### 🔑 Identity & Security
- **`User`**: Tracks profiles, email verification, hashed passwords, dietary preferences, and their linked `CompanyId` role (`CLIENT`, `COMPANY_ADMIN`, `PLATTER_ADMIN`).
- **`RefreshToken`**: Implements **Token Family Rotation** (`family` tracking, `ipAddress`, and `userAgent` logging) to prevent token reuse and session hijack attacks.

### 🏢 Corporate Portals
- **`Company`**: Represents corporate clients. Captures billing emails, invite codes, status (`PENDING`, `APPROVED`, `REJECTED`, `SUSPENDED`), and daily spending caps.
- **`CompanyMember`**: Many-to-many relationship mapping employees to companies. Stores permissions (e.g., `can_join_group_orders`, `can_manage_billing`) and individual spending allowances.
- **`Department`**: Defines cost-centers within companies for budget allocation.

### 🥗 Meal Catalog
- **`Meal`**: Individual gourmet items (price, calories, ratings, availability, allergen references).
- **`MealCategory`**: Defines menu segments (e.g., Bowls, Salads, Sides).
- **`Allergen` & `DietaryTag`**: Normalizes tags for dietary safety filterings (e.g., Vegan, Gluten-Free, Nut-Free).
- **`MealOption`**: Configurable options (e.g., size adjustments, protein add-ons) with custom price modifiers.
- **`Favorite` & `Review`**: Many-to-many relationships for user reviews and favorites tracking.

### 🛒 Ordering & Collaboration
- **`Order`**: Parent order capture. Houses delivery logistics, timestamps, payment states (`PENDING`, `SUCCEEDED`, `FAILED`), and links to `GroupOrder`.
- **`OrderItem`**: Historical snapshot of ordered meals and their unit prices at checkout.
- **`OrderStatusLog`**: System log tracing delivery pipelines (`PENDING` ➔ `CONFIRMED` ➔ `PREPARING` ➔ `READY` ➔ `OUT_FOR_DELIVERY` ➔ `DELIVERED`).
- **`GroupOrder`**: Coordinates collaborative team lunches under a shared `joinCode`. Tracks active budgets, order deadlines, and delivery schedules.
- **`GroupOrderParticipant`**: Links individual items to participants inside a shared group session.

### 🎪 Catering & Subscriptions
- **`CateringPackage`**: Defines minimum/maximum guest sizes, event types, and baseline rates.
- **`CateringRequest` & `CateringQuote`**: Facilitates corporate catering workflows. Companies request bookings, admins issue custom quotes (`CateringQuote`), and companies accept/decline.
- **`MealPrepPackage` & `MealPrepPlan`**: Weekly recurring subscriber meal prep packages.

### 💳 Financials & logs
- **`Invoice`**: Formulates payment invoices for single orders, group lunches, or catering bookings. Calculated with VAT, subtotal additions, and due dates.
- **`Payment`**: Tracks Stripe or ACH payment receipts and reference numbers.
- **`AuditLog`**: Logs administrative actions (e.g., menu modifications, company registration reviews) for corporate compliance.
- **`Notification`**: Broadcasts alerts (`ORDER_UPDATE`, `INVOICE_UPDATE`, etc.) with WebSocket fallback.

---

## 👥 4. User Personas & Operations

```mermaid
sequenceDiagram
    participant Client as Individual Employee
    participant Company as Company Admin
    participant Admin as Platter Admin
    
    Company->>Admin: Registers company for catering program
    Admin->>Company: Reviews & Approves company (status = APPROVED)
    Company->>Client: Invites employee to join (inviteCode)
    Company->>Client: Schedules Group Order (budget limit per person)
    Client->>Client: Adds meals to Group Order (respects budget)
    Client->>Company: Group Order deadline passes
    Company->>Admin: Confirms and submits bulk team order
    Admin->>Client: Food prepared & dispatched (OUT_FOR_DELIVERY)
```

1. **Individual Employees (Client)**: Use the mobile app to browse healthy menus, configure dietary profiles, join team orders under a shared company budget, and track orders.
2. **Company Admins (Company)**: Setup corporate lunch days, manage rosters, verify spending caps, request quotes for executive catering, and settle invoices via monthly ACH.
3. **Platter Operations (Admin)**: Operate the quote desk, manage menu listings, dispatch delivery fleets, and review corporate applications.

---

## 🎨 5. Design System & Aesthetics

The design uses a dark-glass theme inspired by modern culinary aesthetics:
- **Base Backgrounds**: Deep Charcoal (`#263128`), Dark Green (`#19221B`), and Warm Ivory (`#FFFDF8`).
- **Accent Greens**: Sage Green (`#8FAF8B`) and Olive Green (`#4F6F52`).
- **CTA Elements**: Terracotta Red (`#C96B3C` / `#A85332`) and Warm Gold (`#D9A441`).
- **Typography**: Playfair Display (editorial serif) for displaying headers and Outfit/Inter for body.
- **Glassmorphism**: Translucent panels (`BackdropFilter` with `ImageFilter.blur(14, 14)`) utilizing high-opacity white border highlights (`white.withAlpha(28)`) on dark backgrounds.

---

## 📈 6. Project Roadmap & Implementation Status

- **Status**: The backend is fully seeded and structured with REST controllers, Postgres routing, and auth flows. The frontend is a functional, animated prototype.
- **Next Steps**:
  1. **Connect APIs**: Replace local repositories with network clients via the pre-configured `ApiClient`.
  2. **WebSocket Integration**: Connect the backend Socket.io gateway to updates pipelines on the client tracking screen.
  3. **Stripe & Payment Gateways**: Connect the payment intent service to Stripe endpoints for ACH and card processing.
