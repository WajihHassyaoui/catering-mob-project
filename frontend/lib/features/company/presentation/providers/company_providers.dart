import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/providers.dart';
import '../../../../shared/models/catering_request_model.dart';
import '../../../../shared/models/company_model.dart';
import '../../../../shared/models/group_order_model.dart';
import '../../../../shared/models/invoice_model.dart';
import '../../../../shared/models/user_model.dart';
import '../../data/company_group_orders_repository.dart';
import '../../data/company_repository.dart';

final companyRepositoryProvider =
    Provider((ref) => CompanyRepository(ref.watch(apiClientProvider)));
final companyGroupOrdersRepositoryProvider = Provider(
    (ref) => CompanyGroupOrdersRepository(ref.watch(apiClientProvider)));

final companyProfileProvider = FutureProvider.autoDispose<CompanyModel>(
    (ref) => ref.watch(companyRepositoryProvider).profile());

final companyMembersProvider =
    FutureProvider.autoDispose<List<CompanyMember>>(
        (ref) => ref.watch(companyRepositoryProvider).members());

final companyInvoicesProvider = FutureProvider.autoDispose<List<InvoiceModel>>(
    (ref) => ref.watch(companyRepositoryProvider).invoices());

final companyCateringProvider =
    FutureProvider.autoDispose<List<CateringRequest>>(
        (ref) => ref.watch(companyRepositoryProvider).cateringRequests());

final companyGroupOrdersProvider = FutureProvider.autoDispose<List<GroupOrder>>(
    (ref) => ref.watch(companyGroupOrdersRepositoryProvider).list());

final companyGroupOrderByIdProvider =
    FutureProvider.autoDispose.family<GroupOrder, String>(
        (ref, id) => ref.watch(companyGroupOrdersRepositoryProvider).getById(id));
