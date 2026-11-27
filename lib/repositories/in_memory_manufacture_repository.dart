import '../models/manufacture.dart';
import '../models/manufacture_query.dart';
import '../models/page_result.dart';
import 'manufacture_repository.dart';
import 'seed_data.dart';

/// Реализация репозитория часовых мануфактур в памяти.
class InMemoryManufactureRepository implements ManufactureRepository {
  final List<Manufacture> _items = [...seedManufactures];
  int _nextId = seedManufactures.length + 1;
  bool _simulateNextError = false;

  @override
  void setSimulateNextError(bool value) {
    _simulateNextError = value;
  }

  @override
  Future<PageResult<Manufacture>> find(ManufactureQuery q) async {
    await Future.delayed(const Duration(milliseconds: 250));

    if (_simulateNextError) {
      _simulateNextError = false;
      throw StateError('Имитация сбоя загрузки мануфактур');
    }

    var rows = _items.where((m) => q.includeDeleted || !m.isDeleted).toList();

    if (q.search.trim().isNotEmpty) {
      final needle = q.search.trim().toLowerCase();
      rows = rows
          .where(
            (m) =>
                m.name.toLowerCase().contains(needle) ||
                m.country.toLowerCase().contains(needle),
          )
          .toList();
    }

    if (q.country != null && q.country!.isNotEmpty) {
      rows = rows.where((m) => m.country == q.country).toList();
    }

    rows.sort((a, b) {
      final result = switch (q.sortField) {
        'country' => a.country.toLowerCase().compareTo(b.country.toLowerCase()),
        'foundedYear' => a.foundedYear.compareTo(b.foundedYear),
        'collectionsCount' => a.collectionsCount.compareTo(b.collectionsCount),
        _ => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      };
      return q.sortAscending ? result : -result;
    });

    final total = rows.length;
    final from = (q.page - 1) * q.size;
    final to = (from + q.size) > total ? total : (from + q.size);
    final items = from >= total ? <Manufacture>[] : rows.sublist(from, to);

    return PageResult(items: items, page: q.page, size: q.size, total: total);
  }

  @override
  Future<List<Manufacture>> findAllActive() async {
    return List.unmodifiable(_items.where((m) => !m.isDeleted));
  }

  @override
  Future<Manufacture?> findById(int id) async {
    await Future.delayed(const Duration(milliseconds: 120));
    for (final m in _items) {
      if (m.id == id) return m;
    }
    return null;
  }

  @override
  Future<List<String>> getCountries() async {
    final set = _items.map((m) => m.country).toSet().toList()..sort();
    return set;
  }

  @override
  Future<Manufacture> create(Manufacture manufacture) async {
    final created = Manufacture(
      id: _nextId++,
      name: manufacture.name,
      country: manufacture.country,
      foundedYear: manufacture.foundedYear,
      collectionsCount: manufacture.collectionsCount,
      description: manufacture.description,
    );
    _items.add(created);
    return created;
  }

  @override
  Future<Manufacture> update(Manufacture manufacture) async {
    final i = _items.indexWhere((m) => m.id == manufacture.id);
    if (i == -1) throw StateError('Мануфактура #${manufacture.id} не найдена');
    _items[i] = manufacture;
    return manufacture;
  }

  @override
  Future<void> softDelete(int id) async {
    final i = _items.indexWhere((m) => m.id == id);
    if (i == -1) throw StateError('Мануфактура #$id не найдена');
    _items[i] = _items[i].copyWith(deletedAt: DateTime.now());
  }

  @override
  Future<void> hardDelete(int id) async {
    _items.removeWhere((m) => m.id == id);
  }

  @override
  Future<void> restore(int id) async {
    final i = _items.indexWhere((m) => m.id == id);
    if (i == -1) throw StateError('Мануфактура #$id не найдена');
    _items[i] = _items[i].copyWith(clearDeletedAt: true);
  }

  @override
  Future<int> deleteMany(List<int> ids) async {
    var count = 0;
    for (final id in ids) {
      final i = _items.indexWhere((m) => m.id == id && !m.isDeleted);
      if (i != -1) {
        _items[i] = _items[i].copyWith(deletedAt: DateTime.now());
        count++;
      }
    }
    return count;
  }
}
