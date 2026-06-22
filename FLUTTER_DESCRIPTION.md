# Platter Catering — Flutter Client Documentation

This document provides a comprehensive overview of the Flutter frontend application within the Platter Catering project. It details the system architecture, directory layout, technical stack, domain models, visual design system, and development workflows.

---

## 🏗️ Architecture & Technology Stack

The Flutter application is built as a cross-platform client (targeting Mobile and Web) following a clean, **feature-first** folder structure. It segregates logic by feature domains and layers to ensure scalability, ease of onboarding, and robust testability.

### Architecture Layers

1. **Presentation Layer**: Built with Flutter's declarative UI system, utilizing Riverpod for reactive state management, caching, and state preservation.
2. **Data/Repository Layer**: Interacts with local databases (currently simulating network latency for UX walkthroughs and fallback state) or remote services.
3. **Service/Network Layer**: Built on top of `Dio` to manage API requests, headers, interceptors, and error handling.

### Dependencies and Libraries (`pubspec.yaml`)

The project utilizes modern, state-of-the-art Dart packages to achieve a premium user experience and solid architecture:

| Library | Version | Category / Purpose |
| :--- | :--- | :--- |
| **Flutter SDK** | `^3.4.0` | Core SDK environment |
| **`flutter_riverpod`** | `^2.5.1` | Reactive state management and dependency injection |
| **`go_router`** | `^14.2.7` | Declarative routing with guard-based redirection |
| **`dio`** | `^5.4.3` | Advanced HTTP client with interceptors for auth tokens and snake_case request handling |
| **`flutter_secure_storage`** | `^9.2.2` | Keychain-based encrypted storage for access/refresh tokens |
| **`shared_preferences`** | `^2.3.2` | Lightweight persistent store for non-sensitive local settings |
| **`google_fonts`** | `^6.2.1` | Native typographic styling (Outfit & Inter fonts) |
| **`flutter_animate`** | `^4.5.0` | Declarative, high-fidelity micro-animations and page transitions |
| **`shimmer`** | `^3.0.0` | Loading states and skeleton screens during network requests |
| **`smooth_page_indicator`** | `^1.1.0` | Carousel/onboarding indicators |
| **`intl`** | `^0.19.0` | Internationalization, currency and date formatting |
| **`uuid`** | `^4.4.0` | Client-side UUID generation |
| **`equatable`** | `^2.0.5` | Value-based equality comparisons for models |
| **`image_picker`** | `^1.2.2` | Mobile media capture for profile pictures |

---

## 📂 Directory Layout

The frontend codebase is organized inside the `frontend/lib` folder:

```text
lib/
├── main.dart                   # Application entry point, runs ProviderScope
├── app/                        # Application-wide configurations
│   ├── app.dart                # MaterialApp setup linking routing and custom themes
│   ├── router.dart             # GoRouter setup with role-based routing and login guards
│   └── theme.dart              # Custom visual theme (organic palette, custom typography)
├── core/                       # Global core system utilities shared across all features
│   ├── constants/              # System colors, typography styles, spacing, and enums
│   ├── network/                # ApiClient configuration and api endpoint routes
│   ├── storage/                # SecureStorage wrapper for auth token management
│   └── utils/                  # Helper utilities (validators, date parsers)
├── shared/                     # Shared items across feature domains
│   ├── mock_data/              # Mock database simulating API database entries
│   ├── models/                 # Strong data schemas mapping domain entities
│   └── widgets/                # Reusable UI widgets (buttons, input fields, badges)
└── features/                   # Core business features organized by domain/persona
    ├── auth/                   # Splash, onboarding, role selection, login, registration
    ├── client/                 # Individual client portal (feed, catalog, tracking, profile)
    ├── company/                # Employer/HR portal (members, budgets, group orders, catering)
    └── admin/                  # Catering staff back-office (menu editor, quoting desk, status updates)
```

---

## 👥 Portals & User Roles

The app supports three distinct user roles, each featuring custom bottom navigation menus, access controls, and workflows:

### 1. Client / Employee (Individual Portal)
*Designed for corporate employees ordering daily meals.*
* **Welcome Feed**: Recommends gourmet dishes, displays active group order announcements, and tracks active deliveries.
* **Gourmet Catalog**: Interactive menus filterable by category (Bowls, Salads, Sides, Drinks), showing allergen warnings, nutritional facts, and preparation times.
* **Collaborative Ordering**: Joins company group lunches using invitation codes. Employees choose meals while complying with daily spending limits.
* **Order Tracker**: Real-time status update pipeline (`pending` ➔ `confirmed` ➔ `preparing` ➔ `out_for_delivery` ➔ `delivered`).

### 2. Company Admin / HR Manager (Employer Portal)
*Designed for managing food benefits and office events.*
* **Analytics**: Aggregated reports on team food expenditures, active counts, and limits.
* **Members Roster**: Invites team members, sets roles, modifies spending caps, and manages registration status (`active`, `invited`, `suspended`).
* **Group Orders Coordinator**: Schedules company lunch events, sets order deadlines, and generates code-based invitations.
* **Catering Wizard**: Books corporate event catering with budget limits, guest counts, dietary notes, and timelines.
* **Invoices**: Sells monthly balances online and tracks historical receipts.

### 3. Platter Operations Admin (Operations Dashboard)
*For Platter staff managing catering, orders, and logistics.*
* **Onboarding Management**: Approves or rejects company registration applications.
* **Menu Curator**: Edits items in the menu catalog, prices, and allergen flags.
* **Logistics Tracker**: Updates delivery and preparation progress.
* **Quoting Desk**: Reviews event catering bids and publishes custom quotes.

---

## 🎨 Design System & Aesthetics

Platter Catering uses a custom theme to deliver a premium, organic look.

### Color Palette

* **Cream Base** (`#FFF8ED`) & **Soft Beige** (`#F4E6D0`): Primary background tones for a clean, natural feel.
* **Sage Green** (`#8FAF8B`) & **Olive Green** (`#4F6F52`): Accent colors symbolizing fresh ingredients.
* **Terracotta** (`#C96B3C`) & **Warm Gold** (`#D9A441`): Warm highlights for buttons, badges, and status.
* **Charcoal Dark** (`#263128`) & **Slate Muted** (`#6F7A70`): Primary and secondary text colors.
* **Validation**: Success Green (`#6FA878`) and Error Red (`#D86A5D`).

### Typography & Motion

* **Headings**: **Outfit** (modern, geometric, warm font).
* **Body/Labels**: **Inter** (highly readable sans-serif).
* **Animations**: Scale transitions, list fades, and shimmer loaders built using `flutter_animate` and `shimmer`.

---

## 📊 Domain Data Models (`lib/shared/models/`)

The application enforces strong type safety using the following models:

1. **`UserModel` / `CompanyMember`**: Profile attributes, role permissions (`isCompanyAdmin`, `canRequestCatering`), and status indicator (`active`, `invited`, `suspended`).
2. **`CompanyModel`**: Profile metadata, budget indicators, and approval status (`pending`, `approved`, `rejected`, `suspended`).
3. **`MealModel` / `CateringPackage`**: Description, calorie counts, allergen arrays, prices, and options.
4. **`OrderModel`**: Detailed receipts, address values, dispatch logs, and timestamps.
5. **`GroupOrder`**: Relates invite code to current participant rosters, spending bounds, and completion deadlines.
6. **`CateringRequest`**: Event planning details, status (`pending`, `quoted`, `accepted`, `completed`), and associated quotes.
7. **`InvoiceModel`**: Combines tax, total, subtotal, and payment status (`pending`, `paid`, `overdue`).

---

## 🔌 API & Real-time Integration

The Flutter app connects to the NestJS backend via a standardized JSON interface:

* **HTTP Client**: Powered by `Dio` with custom interceptors to rewrite responses from backend `snake_case` properties into the app's models, automatically append authentication headers, and catch HTTP errors.
* **Real-time Updates (Socket.IO)**: Listens for events to refresh state in real-time.
  * **Rooms**: `user:{userId}`, `company:{companyId}`, `order:{orderId}`, `group-order:{groupOrderId}`, and `admin`.
  * **Events**: `order.status.updated`, `notification.created`, `group-order.updated`, and `catering.quote.updated`.
