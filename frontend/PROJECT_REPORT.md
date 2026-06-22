# Platter Catering — Project Technical Report

Platter Catering is a high-fidelity, premium corporate food ordering, meal prep, and event catering mobile/web application built with **Flutter**. It is designed to streamline catering operations and food benefits for businesses, offering features tailored for individual employees (Clients), company administrators/HR managers (Companies), and the catering operations team (Platter Admins).

This report outlines the architecture, directory layout, technical stack, domain data models, user roles, design guidelines, and current development status of the project.

---

## 🏗️ 1. Architecture & Technology Stack

The application follows a clean, feature-first folder structure that segregates logic by features and layers, ensuring maintainability, testability, and scalability.

### Core Architecture Layers
- **Presentation Layer**: Built using Flutter's declarative UI, relying on Riverpod for state preservation and reactive updates.
- **Data/Repository Layer**: Handles data fetching. Currently configured as mock repositories that simulate network latency (`900ms`) and load static demo databases to enable high-fidelity offline verification and UX walkthroughs.
- **Service/Network Layer**: Built with `Dio` for scalable network operations and custom interceptors for request decoration.

### Technology Stack Details

| Component | Technology / Library | Version | Purpose |
| :--- | :--- | :--- | :--- |
| **Framework** | **Flutter SDK** | `^3.4.0` | Cross-platform UI shell for mobile and web. |
| **State Management** | **Riverpod** (`flutter_riverpod`) | `^2.5.1` | Reactive state management, caching, and dependency injection. |
| **Navigation** | **GoRouter** | `^14.2.7` | Declarative routing, sub-routing, and role-based redirect guards. |
| **Networking** | **Dio** | `^5.4.3` | Standardized HTTP requests, interceptors, global headers, and error parsing. |
| **Local Storage** | **Flutter Secure Storage** | `^9.2.2` | Encrypted persistence of security tokens and user role descriptors. |
| **Preferences Cache** | **Shared Preferences** | `^2.3.2` | General settings caching and lightweight offline status indicators. |
| **Typography** | **Google Fonts** | `^6.2.1` | Sleek typography (Outfit & Inter fonts). |
| **Animations** | **Flutter Animate** | `^4.5.0` | Custom micro-animations, transitions, list fades, and scale-up UI effects. |
| **Loaders** | **Shimmer** | `^3.0.0` | Skeleton screens during network requests simulation. |
| **Utility** | **Equatable**, **Uuid**, **Intl** | Multiple | Structural equality, UUID generation, local currency and date formatting. |

---

## 📂 2. Project Directory Structure

```text
lib/
├── main.dart                   # Application entry point, initializes bindings and executes ProviderScope.
├── app/                        # Global application configuration
│   ├── app.dart                # Main MaterialApp widget, linking routing system and custom themes.
│   ├── router.dart             # GoRouter layout containing role-based navigation and authentication redirects.
│   └── theme.dart              # Custom high-end visual theme (palette mapping, text styles, component themes).
├── core/                       # Core system folders shared globally across domains
│   ├── constants/              # System constants (Colors, Constants, Spacing, Typography, Enums).
│   ├── network/                # ApiClient configuration and API endpoint mappings.
│   ├── storage/                # SecureStorage wrapper for managing cache policies.
│   └── utils/                  # Helper utilities such as validators and converters.
├── shared/                     # Reusable models, mock databases, and universal widgets
│   ├── mock_data/              # Mock databases (loaded with users, orders, billing history, and meal assets).
│   ├── models/                 # Strong data schemas (User, Company, Meal, Order, Catering, Invoice, etc.).
│   └── widgets/                # Premium buttons, custom input text fields, status badges, and skeleton cards.
└── features/                   # Core business portals separated by persona and flow
    ├── auth/                   # Splash, login, registration, onboarding, and pending approval screens.
    ├── client/                 # Individual user portal (home, meals listing, order tracking, profile settings).
    ├── company/                # Company portal (member lists, group order setups, catering bookings, invoices).
    └── admin/                  # Back-office portal (menu editor, onboarding approvals, order dispatch, quoting desk).
```

---

## 👥 3. Portals, Personas & Workflows

The system natively targets three user roles, each equipped with dedicated navigation bars and distinct workflows:

### 1. Client / Employee (Individual Portal)
*Designed for individual employees to view, order, and track gourmet meals.*
- **Dashboard Feed**: Personal welcome feed showing daily meal recommendations, active group order notifications, and status trackers for ongoing deliveries.
- **Gourmet Catalog**: Interactive menus filterable by category (e.g., Bowls, Salads, Sides, Drinks) showing dietary descriptors (Vegan, Gluten-Free, High-Protein), nutrition facts (calories, macros), allergens, and cooking preparation times.
- **Collaborative Group Ordering**: Join company-sponsored lunch sessions via unique invitation codes. Employees choose their meal option while respecting the daily spending limits set by their employer.
- **Order Tracking**: Real-time status update pipeline (`pending` ➔ `confirmed` ➔ `preparing` ➔ `out_for_delivery` ➔ `delivered`).
- **Profile Settings**: Address managers, diet preference profiles, review history tracker, and corporate links.

### 2. Company Admin / HR Manager (Employer Portal)
*Enables company administrators to manage company meal benefits, team food budgets, and corporate event catering.*
- **Analytics Dashboard**: High-level telemetry of monthly meal benefits spending, active member count, and average spend rates.
- **Members Roster**: Invite new employees, customize individual roles, change billing permissions (e.g., toggle permission to book event catering), adjust daily spending limits, and track registration status (`active`, `invited`, `suspended`).
- **Group Orders Coordinator**: Setup scheduled company lunch days. Select a catering package, establish delivery details, set order deadlines, and generate invite codes.
- **Corporate Catering Bookings**: Custom booking wizard for office events (e.g., executive meetings, product launches), detailing budget limits, guest counts, dietary notes, and timeline guidelines.
- **Billing & Invoices**: Manage monthly invoices, browse transaction logs, and settle balances online via credit card or bank transfer (ACH).

### 3. Platter Operations Admin (Catering Operations Dashboard)
*For Platter Catering's staff to coordinate culinary orders, logistics, and company relations.*
- **Operations Center**: Tracks system-wide gross sales, pending business registrations, menu active counts, and incoming catering requests.
- **Company Verification**: Review and approve/reject new client companies applying for meal programs.
- **Menu Curator**: Operations tool to edit active meal databases, modify pricing models, insert allergen notes, and highlight featured meals.
- **Order Dispatch & Logistics**: Live tracker showing kitchen preparation progress and delivery routing, allowing operations staff to manually advance statuses.
- **Catering Quoting Desk**: Review custom event bids and issue formal price quotes for company review.

---

## 📊 4. Data Layer & Domain Models (`lib/shared/models/`)

The data layer is built with immutable Dart objects using structural equality helpers. The primary domain entities are:

1. **`UserModel` & `CompanyMember`**: Handles profile info, avatars, linked company IDs, verified status, and access privilege flags (e.g., `isCompanyAdmin`, `canRequestCatering`).
2. **`CompanyModel`**: Captures company profiles, website URLs, employee counts, current monthly spends, tax IDs, and verification states (`pending`, `approved`, `rejected`, `suspended`).
3. **`MealModel` & `CateringPackage`**: Represents single items (calories, ratings, weight, options) and event catering bundles (minimum/maximum guest size, unit cost indices).
4. **`OrderModel`**: Detailed transaction logs tracking line items, subtotals, VAT, delivery addresses, dispatch logs, payment terms, and delivery timestamp windows.
5. **`GroupOrder`**: Handles corporate group lunch sessions, including invite codes, participant lists, accumulated totals, and status indicators.
6. **`CateringRequest`**: Represents formal requests for event catering with statuses like `pending`, `quoted`, `accepted`, and `completed`.
7. **`InvoiceModel`**: Aggregate billing sheets tracking payments for group orders or event catering, calculating taxes and managing billing states (`pending`, `paid`, `overdue`).

---

## 🎨 5. Design System & Visual Aesthetics

Platter Catering is styled with a custom "Platter" theme featuring organic colors and clean typography:

### Color Palette Architecture

- **Primary Backgrounds**: Cream Base (`#FFF8ED`) and Soft Beige (`#F4E6D0`) for a clean, natural appearance.
- **Accent Greens**: Sage Green (`#8FAF8B`) and Olive Green (`#4F6F52`) to represent fresh ingredients.
- **Warm Highlights**: Terracotta (`#C96B3C`) and Warm Gold (`#D9A441`) for interactive components, alerts, and badges.
- **Typography & Dark Elements**: Charcoal Dark (`#263128`) and Slate Muted Text (`#6F7A70`).
- **Validation Colors**: Success Green (`#6FA878`) and Error Red (`#D86A5D`).

### Typography (Google Fonts)
- **Display Headings**: Outfit (Warm, geometric, modern feel).
- **Body & Secondary Elements**: Inter (Highly legible, crisp text).

### Interactive UI Elements
- **AppButton**: Custom elevated buttons with support for loading shimmers and scaling animations.
- **AppTextField**: Stylized inputs with built-in validation feedbacks, custom icons, and borders.
- **StatusBadge**: Dynamically color-coded chip based on state (e.g., orange for pending, green for delivered).
- **MealCard**: Highly visual display of meals with nutrition badges, favorite toggles, and rating indicators.

---

## 📈 6. Current Implementation Status

The codebase is currently structured as a fully functional frontend prototype with simulated network operations:

- **Routing & Authentication**: Implemented via GoRouter. Demarcates screens dynamically according to the authenticated user's role (Client, Company Admin, Operations Admin).
- **Offline Mock Repositories**: Integrated with local databases (`MockData` and `MockMeals`) using simulated delays to mimic real API integrations.
- **High-Fidelity UI**: Fully operational dashboards, listings, forms, and checkouts featuring micro-animations (`flutter_animate`) and skeleton loaders (`shimmer`).

### Future Implementation Roadmap
1. **API Integration**: Swap mock repository implementations with direct backend connections via the configured `ApiClient`.
2. **WebSockets**: Introduce real-time updates for delivery tracking and group order coordination.
3. **Payment Gateways**: Integrate third-party SDKs (such as Stripe or ACH transfers) into the billing module.
4. **Push Notifications**: Configure FCM (Firebase Cloud Messaging) for delivery updates, invitations, and approvals.
