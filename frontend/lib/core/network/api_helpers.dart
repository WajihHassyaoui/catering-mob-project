/// Helpers for normalising backend JSON responses.
///
/// List endpoints return either a raw array (e.g. `/favorites`, `/meals/categories`)
/// or a paginated `{ "data": [...], "meta": {...} }` envelope (e.g. `/meals`,
/// `/orders/my`). [unwrapList] handles both transparently.
List<Map<String, dynamic>> unwrapList(dynamic data) {
  final raw = data is Map<String, dynamic>
      ? (data['data'] as List? ?? const [])
      : (data as List? ?? const []);
  return raw.map((e) => (e as Map).cast<String, dynamic>()).toList();
}

/// Cast a single-object response body to a typed map.
Map<String, dynamic> asMap(dynamic data) => (data as Map).cast<String, dynamic>();
