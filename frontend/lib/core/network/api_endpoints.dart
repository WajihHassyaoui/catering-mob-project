import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;

class ApiEndpoints {
  ApiEndpoints._();

  /// Base URL resolution order:
  /// 1. `--dart-define=API_BASE_URL=...` (use this for a physical device on LAN,
  ///    e.g. `http://192.168.1.20:3000/v1`).
  /// 2. Android emulator → host machine alias `10.0.2.2`.
  /// 3. Everything else (web / desktop / iOS simulator) → `localhost`.
  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');

  static final String baseUrl = _resolveBaseUrl();

  static String _resolveBaseUrl() {
    if (_envBaseUrl.isNotEmpty) return _envBaseUrl;
    if (kIsWeb) {
      final baseUri = Uri.base;
      final host = baseUri.host;
      final scheme = baseUri.scheme;
      return '$scheme://$host:3000/v1';
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:3000/v1';
    }
    return 'http://localhost:3000/v1';
  }

  // Auth
  static const String login = '/auth/login';
  static const String registerClient = '/auth/register/client';
  static const String registerCompany = '/auth/register/company';
  static const String forgotPassword = '/auth/forgot-password';
  static const String logout = '/auth/logout';
  static const String me = '/auth/me';
  static const String refreshToken = '/auth/refresh';

  // Profile (users/me) + addresses
  static const String usersMe = '/users/me';
  static const String addresses = '/users/me/addresses';
  static String addressById(String id) => '/users/me/addresses/$id';
  static String setDefaultAddress(String id) => '/users/me/addresses/$id/default';

  // Client — Meals
  static const String meals = '/meals';
  static String mealById(String id) => '/meals/$id';
  static const String mealCategories = '/meals/categories';
  static String mealReviews(String id) => '/meals/$id/reviews';

  // Client — Orders
  static const String myOrders = '/orders/my';
  static const String createOrder = '/orders';
  static String orderById(String id) => '/orders/$id';
  static String cancelOrder(String id) => '/orders/$id/cancel';

  // Client — Group Orders
  static const String myGroupOrders = '/group-orders/my';
  static const String joinGroupOrder = '/group-orders/join';
  static String groupOrderById(String id) => '/group-orders/$id';
  static String submitGroupOrderItems(String id) => '/group-orders/$id/items';

  // Client — Meal Prep
  static const String myMealPrep = '/meal-prep/my';
  static const String mealPrepPackages = '/meal-prep-packages';

  // Client — Catering Requests
  static const String cateringPackages = '/catering/packages';
  static const String createCateringRequest = '/catering-requests';
  static const String myCateringRequests = '/catering-requests/my';
  static const String joinCateringRequest = '/catering-requests/join';
  static String cateringRequestById(String id) => '/catering-requests/$id';
  static String acceptCateringQuote(String id) =>
      '/catering-requests/$id/accept-quote';
  static String rejectCateringQuote(String id) =>
      '/catering-requests/$id/reject-quote';

  // Client — Reviews
  static const String reviews = '/reviews';
  static const String myReviews = '/reviews/my';
  static String reviewById(String id) => '/reviews/$id';

  // Client — Notifications
  static const String notifications = '/notifications';
  static String markNotificationRead(String id) => '/notifications/$id/read';
  static const String markAllNotificationsRead = '/notifications/read-all';

  // Client — Favorites
  static const String favorites = '/favorites';
  static String toggleFavorite(String mealId) => '/favorites/$mealId';

  // Company
  static const String companyDashboard = '/company/dashboard';
  static const String companyProfile = '/company/profile';

  // Company — Members
  static const String companyMembers = '/company/members';
  static const String inviteMember = '/company/members/invite';
  static String memberById(String id) => '/company/members/$id';
  static String updateMemberPermissions(String id) =>
      '/company/members/$id/permissions';
  static String removeMember(String id) => '/company/members/$id';

  // Company — Departments
  static const String departments = '/company/departments';
  static String departmentById(String id) => '/company/departments/$id';

  // Company — Group Orders
  static const String companyGroupOrders = '/company/group-orders';
  static String companyGroupOrderById(String id) => '/company/group-orders/$id';
  static String reviewGroupOrder(String id) =>
      '/company/group-orders/$id/review';
  static String closeGroupOrder(String id) => '/company/group-orders/$id/close';

  // Company — Catering
  static const String companyCateringRequests = '/company/catering-requests';
  static String companyCateringById(String id) =>
      '/company/catering-requests/$id';

  // Company — Meal Prep
  static const String companyMealPrep = '/company/meal-prep';
  static String companyMealPrepById(String id) => '/company/meal-prep/$id';

  // Company — Orders
  static const String companyOrders = '/company/orders';

  // Company — Billing
  static const String companyInvoices = '/company/invoices';
  static String invoiceById(String id) => '/company/invoices/$id';
  static const String companyReports = '/company/reports';
  static const String companyPayments = '/company/payments';

  // Admin — Dashboard
  static const String adminDashboard = '/admin/dashboard';

  // Admin — Companies
  static const String adminCompanies = '/admin/companies';
  static String adminCompanyById(String id) => '/admin/companies/$id';
  static String approveCompany(String id) => '/admin/companies/$id/approve';
  static String rejectCompany(String id) => '/admin/companies/$id/reject';
  static String suspendCompany(String id) => '/admin/companies/$id/suspend';

  // Admin — Clients
  static const String adminClients = '/admin/clients';
  static String adminClientById(String id) => '/admin/clients/$id';

  // Admin — Meals
  static const String adminMeals = '/admin/meals';
  static String adminMealById(String id) => '/admin/meals/$id';

  // Admin — Categories
  static const String adminCategories = '/admin/categories';
  static String adminCategoryById(String id) => '/admin/categories/$id';

  // Admin — Catering
  static const String adminCateringRequests = '/admin/catering-requests';
  static String adminCateringRequestById(String id) =>
      '/admin/catering-requests/$id';
  static String quoteCateringRequest(String id) =>
      '/admin/catering-requests/$id/quote';
  static String updateCateringRequestStatus(String id) =>
      '/admin/catering-requests/$id/status';
  static const String adminCateringPackages = '/admin/catering-packages';
  static String adminCateringPackageById(String id) =>
      '/admin/catering-packages/$id';

  // Admin — Meal Prep Packages
  static const String adminMealPrepPackages = '/admin/meal-prep-packages';
  static String adminMealPrepPackageById(String id) =>
      '/admin/meal-prep-packages/$id';

  // Admin — Orders
  static const String adminOrders = '/admin/orders';
  static String adminOrderById(String id) => '/admin/orders/$id';
  static String updateOrderStatus(String id) => '/admin/orders/$id/status';

  // Admin — Group Orders
  static const String adminGroupOrders = '/admin/group-orders';
  static String adminGroupOrderById(String id) => '/admin/group-orders/$id';
  static String updateGroupOrderStatus(String id) =>
      '/admin/group-orders/$id/status';

  // Admin — Payments & Invoices
  static const String adminPayments = '/admin/payments';
  static const String adminInvoices = '/admin/invoices';
  static String updateInvoiceStatus(String id) => '/admin/invoices/$id/status';

  // Admin — Reports
  static const String adminReports = '/admin/reports';
}
