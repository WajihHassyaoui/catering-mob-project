import 'package:dio/dio.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/api_helpers.dart';
import '../../../shared/models/catering_request_model.dart';
import '../../../shared/models/company_model.dart';
import '../../../shared/models/invoice_model.dart';
import '../../../shared/models/user_model.dart';

/// Company-admin scoped data (profile, team, billing, catering).
class CompanyRepository {
  final ApiClient _api;
  CompanyRepository(this._api);

  Future<CompanyModel> profile() async {
    try {
      final res = await _api.get(ApiEndpoints.companyProfile);
      return CompanyModel.fromJson(asMap(res.data));
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<List<CompanyMember>> members() async {
    try {
      final res = await _api.get(ApiEndpoints.companyMembers);
      return unwrapList(res.data).map(CompanyMember.fromJson).toList();
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<void> removeMember(String id) async {
    try {
      await _api.delete(ApiEndpoints.removeMember(id));
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<List<InvoiceModel>> invoices() async {
    try {
      final res = await _api.get(ApiEndpoints.companyInvoices);
      return unwrapList(res.data).map(InvoiceModel.fromJson).toList();
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<InvoiceModel> invoiceById(String id) async {
    try {
      final res = await _api.get(ApiEndpoints.invoiceById(id));
      return InvoiceModel.fromJson(asMap(res.data));
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<List<CateringRequest>> cateringRequests() async {
    try {
      final res = await _api.get(ApiEndpoints.companyCateringRequests);
      return unwrapList(res.data).map(CateringRequest.fromJson).toList();
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  Future<CateringRequest> cateringById(String id) async {
    try {
      final res = await _api.get(ApiEndpoints.companyCateringById(id));
      return CateringRequest.fromJson(asMap(res.data));
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }

  /// Raw analytics map: totalOrders, totalSpend, monthlySpend, activeMembers,
  /// pendingInvoices{count,amount}, ordersByStatus, recentOrders.
  Future<Map<String, dynamic>> dashboard() async {
    try {
      final res = await _api.get(ApiEndpoints.companyDashboard);
      return asMap(res.data);
    } on DioException catch (e) {
      throw AppException.fromDioError(e);
    }
  }
}
