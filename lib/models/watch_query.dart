/// Неизменяемые параметры отбора, сортировки и пагинации для каталога часов.
class WatchQuery {
  final String search;
  final int? movementId;
  final int? manufactureId;
  final int? yearFrom;
  final int? yearTo;
  final String sortField;
  final bool sortAscending;
  final int page;
  final int size;
  final bool includeDeleted;

  const WatchQuery({
    this.search = '',
    this.movementId,
    this.manufactureId,
    this.yearFrom,
    this.yearTo,
    this.sortField = 'name',
    this.sortAscending = true,
    this.page = 1,
    this.size = 10,
    this.includeDeleted = false,
  });

  static const _unset = Object();
  static const allowedSizes = [10, 25, 50];
  static const allowedSortFields = ['name', 'year', 'caseDiameterMm', 'priceUsd'];

  WatchQuery copyWith({
    String? search,
    Object? movementId = _unset,
    Object? manufactureId = _unset,
    Object? yearFrom = _unset,
    Object? yearTo = _unset,
    String? sortField,
    bool? sortAscending,
    int? page,
    int? size,
    bool? includeDeleted,
  }) {
    return WatchQuery(
      search: search ?? this.search,
      movementId: movementId == _unset ? this.movementId : movementId as int?,
      manufactureId:
          manufactureId == _unset ? this.manufactureId : manufactureId as int?,
      yearFrom: yearFrom == _unset ? this.yearFrom : yearFrom as int?,
      yearTo: yearTo == _unset ? this.yearTo : yearTo as int?,
      sortField: sortField ?? this.sortField,
      sortAscending: sortAscending ?? this.sortAscending,
      // Любое изменение условий отбора возвращает на первую страницу
      page: page ?? 1,
      size: size ?? this.size,
      includeDeleted: includeDeleted ?? this.includeDeleted,
    );
  }

  /// Сериализует активные параметры запроса в карту query-параметров URL.
  Map<String, String> toQueryParameters() {
    final map = <String, String>{};
    if (search.trim().isNotEmpty) map['search'] = search.trim();
    if (movementId != null) map['movementId'] = '$movementId';
    if (manufactureId != null) map['manufactureId'] = '$manufactureId';
    if (yearFrom != null) map['yearFrom'] = '$yearFrom';
    if (yearTo != null) map['yearTo'] = '$yearTo';
    if (sortField != 'name' || !sortAscending) {
      map['sort'] = '$sortField,${sortAscending ? 'asc' : 'desc'}';
    }
    if (page != 1) map['page'] = '$page';
    if (size != 10) map['size'] = '$size';
    if (includeDeleted) map['deleted'] = 'true';
    return map;
  }

  /// Восстанавливает WatchQuery из параметров адресной строки браузера.
  factory WatchQuery.fromQueryParameters(Map<String, String> q) {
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

    return WatchQuery(
      search: q['search'] ?? '',
      movementId: int.tryParse(q['movementId'] ?? ''),
      manufactureId: int.tryParse(q['manufactureId'] ?? ''),
      yearFrom: int.tryParse(q['yearFrom'] ?? ''),
      yearTo: int.tryParse(q['yearTo'] ?? ''),
      sortField: sortField,
      sortAscending: sortAscending,
      page: parsedPage < 1 ? 1 : parsedPage,
      size: allowedSizes.contains(parsedSize) ? parsedSize : 10,
      includeDeleted: q['deleted'] == 'true',
    );
  }

  bool get hasActiveFilters =>
      search.trim().isNotEmpty ||
      movementId != null ||
      manufactureId != null ||
      yearFrom != null ||
      yearTo != null ||
      includeDeleted;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WatchQuery &&
          search == other.search &&
          movementId == other.movementId &&
          manufactureId == other.manufactureId &&
          yearFrom == other.yearFrom &&
          yearTo == other.yearTo &&
          sortField == other.sortField &&
          sortAscending == other.sortAscending &&
          page == other.page &&
          size == other.size &&
          includeDeleted == other.includeDeleted;

  @override
  int get hashCode => Object.hash(
        search,
        movementId,
        manufactureId,
        yearFrom,
        yearTo,
        sortField,
        sortAscending,
        page,
        size,
        includeDeleted,
      );
}
