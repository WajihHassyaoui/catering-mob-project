import 'package:flutter_test/flutter_test.dart';
import 'package:platter_catering/shared/models/user_model.dart';

/// Regression tests for JSON number parsing.
///
/// The backend serializes Prisma `Decimal`/`Float` columns to plain JSON
/// numbers. A whole-number value (e.g. a $100.00 spending limit) is emitted
/// as the JSON integer `100`, which Dart's `json.decode` types as `int`.
/// Casting that directly with `as double?` throws a `_TypeError`, so these
/// fields must go through `(value as num?)?.toDouble()`.
void main() {
  group('CompanyMember.fromJson', () {
    test('parses an integer spending_limit without crashing', () {
      // Shape taken verbatim from GET /v1/company/members (seed: Alex Morgan).
      final json = {
        'id': 'm1',
        'user_id': 'u1',
        'company_id': 'c1',
        'full_name': 'Alex Morgan',
        'email': 'client@platter.com',
        'phone': '+1 555 000 0003',
        'department': 'Engineering',
        'role_in_company': 'Employee',
        'spending_limit': 100, // <-- JSON integer, not 100.0
        'permissions': <String, dynamic>{},
        'status': 'active',
        'joined_at': '2026-06-19T00:47:37.939Z',
      };

      final member = CompanyMember.fromJson(json);
      expect(member.spendingLimit, 100.0);
      expect(member.spendingLimit, isA<double>());
    });

    test('parses a null spending_limit', () {
      final json = {
        'id': 'm2',
        'user_id': 'u2',
        'company_id': 'c1',
        'full_name': 'Jordan Lee',
        'email': 'company@platter.com',
        'phone': '+1 555 000 0002',
        'department': '',
        'role_in_company': 'Administrator',
        'spending_limit': null,
        'permissions': <String, dynamic>{},
        'status': 'active',
        'joined_at': '2026-06-19T00:47:37.927Z',
      };

      expect(CompanyMember.fromJson(json).spendingLimit, isNull);
    });
  });

  group('AddressModel.fromJson', () {
    test('parses integer latitude/longitude without crashing', () {
      final json = {
        'id': 'a1',
        'label': 'Office',
        'street': '500 Howard St',
        'city': 'San Francisco',
        'state': 'CA',
        'zip': '94105',
        'country': 'United States',
        'is_default': true,
        'latitude': 37, // <-- JSON integer
        'longitude': -122, // <-- JSON integer
      };

      final addr = AddressModel.fromJson(json);
      expect(addr.latitude, 37.0);
      expect(addr.longitude, -122.0);
    });

    test('parses null latitude/longitude', () {
      final json = {
        'id': 'a2',
        'label': 'Home',
        'street': '88 King St',
        'city': 'San Francisco',
        'state': 'CA',
        'zip': '94107',
        'latitude': null,
        'longitude': null,
      };

      final addr = AddressModel.fromJson(json);
      expect(addr.latitude, isNull);
      expect(addr.longitude, isNull);
    });
  });
}
