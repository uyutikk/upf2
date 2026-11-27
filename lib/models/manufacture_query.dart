/// Неизменяемые параметры отбора, сортировки и пагинации для списка мануфактур.
class ManufactureQuery {
  final String search;
  final String? country;
  final String sortField;
  final bool sortAscending;
  final int page;
  final int size;
  final bool includeDeleted;

  const ManufactureQuery({
    this.search = '',
    this.country,
    this.sortField = 'name',
    this.sortAscending = true,
    this.page = 1,
    this.size = 10,
    this.includeDeleted = false,
  });

  static const _unset = Object();
  static const allowedSizes = [10, 25, 50];
  static const allowedSortFields = ['name', 'country', 'foundedYear', 'collectionsCount'];

  ManufactureQuery copyWith({
    String? search,
    Object? country = _unset,
    String? sortField,
    bool? sortAscending,
    int? page,
    int? size,
    bool? includeDeleted,
  }) {
    return ManufactureQuery(
      search: search ?? this.search,
      country: country == _unset ? this.country : country as String?,
      sortField: sortField ?? this.sortField,
      sortAscending: sortAscending ?? this.sortAscending,
      page: page ?? 1,
      size: size ?? this.size,
      includeDeleted: includeDeleted ?? this.includeDeleted,
    );
  }

  Map<String, String> toQueryParameters() {
    final map = <String, String>{};
    if (search.trim().isNotEmpty) map['search'] = search.trim();
    if (country != null && country!.isNotEmpty) map['country'] = country!;
    if (sortField != 'name' || !sortAscending) {
      map['sort'] = '$sortField,${sortAscending ? 'asc' : 'desc'}';
    }
    if (page != 1) map['page'] = '$page';
    if (size != 10) map['size'] = '$size';
    if (includeDeleted) map['deleted'] = 'true';
    return map;
  }

  factory ManufactureQuery.fromQueryParameters(Map<String, String> q) {
    final sortRaw = q['sort'];
    var sortField = 'name';
    var sortAscending = true;
    if (sortRaw != null && sortRaw.isNotEmpty) {
      final parts = sortRaw.split(',');
      if (allowedSortFields.contains(parts[0])) {
        sortField = parts[0];
      }
      if (parts.length > 1 && parts[1].toLowerCase() == 'desc') {
        sortAscending = false;
      }
    }

    final parsedPage = int.tryParse(q['page'] ?? '') ?? 1;
    final parsedSize = int.tryParse(q['size'] ?? '') ?? 10;

    return ManufactureQuery(
      search: q['search'] ?? '',
      country: (q['country']?.isNotEmpty ?? false) ? q['country'] : null,
      sortField: sortField,
      sortAscending: sortAscending,
      page: parsedPage < 1 ? 1 : parsedPage,
      size: allowedSizes.contains(parsedSize) ? parsedSize : 10,
      includeDeleted: q['deleted'] == 'true',
    );
  }

  bool get hasActiveFilters =>
      search.trim().isNotEmpty || country != null || includeDeleted;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ManufactureQuery &&
          search == other.search &&
          country == other.country &&
          sortField == other.sortField &&
          sortAscending == other.sortAscending &&
          page == other.page &&
          size == other.size &&
          includeDeleted == other.includeDeleted;

  @override
  int get hashCode => Object.hash(
        search,
        country,
        sortField,
        sortAscending,
        page,
        size,
        includeDeleted,
      );
}
