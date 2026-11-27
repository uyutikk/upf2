import '../models/movement_type.dart';
import '../models/page_result.dart';
import '../models/watch.dart';
import '../models/watch_query.dart';
import 'seed_data.dart';
import 'watch_repository.dart';

/// Реализация репозитория наручных часов в памяти.
class InMemoryWatchRepository implements WatchRepository {
  final List<Watch> _watches = [...seedWatches];
  int _nextId = seedWatches.length + 1;
  bool _simulateNextError = false;

  @override
  void setSimulateNextError(bool value) {
    _simulateNextError = value;
  }

  @override
  Future<PageResult<Watch>> find(WatchQuery q) async {
    await Future.delayed(const Duration(milliseconds: 250));

    if (_simulateNextError) {
      _simulateNextError = false;
      throw StateError('Имитация сбоя источника данных (проверка состояния ошибки)');
    }

    var rows = _watches.where((w) => q.includeDeleted || !w.isDeleted).toList();

    if (q.search.trim().isNotEmpty) {
      final needle = q.search.trim().toLowerCase();
      rows = rows
          .where(
            (w) =>
                w.name.toLowerCase().contains(needle) ||
                w.reference.toLowerCase().contains(needle),
          )
          .toList();
    }

    if (q.movementId != null) {
      rows = rows.where((w) => w.movementId == q.movementId).toList();
    }
    if (q.manufactureId != null) {
      rows = rows.where((w) => w.manufactureId == q.manufactureId).toList();
    }
    if (q.yearFrom != null) {
      rows = rows.where((w) => w.year >= q.yearFrom!).toList();
    }
    if (q.yearTo != null) {
      rows = rows.where((w) => w.year <= q.yearTo!).toList();
    }

    rows.sort((a, b) {
      final result = switch (q.sortField) {
        'year' => a.year.compareTo(b.year),
        'caseDiameterMm' => a.caseDiameterMm.compareTo(b.caseDiameterMm),
        'priceUsd' => a.priceUsd.compareTo(b.priceUsd),
        _ => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      };
      return q.sortAscending ? result : -result;
    });

    final total = rows.length;
    final from = (q.page - 1) * q.size;
    final to = (from + q.size) > total ? total : (from + q.size);
    final items = from >= total ? <Watch>[] : rows.sublist(from, to);

    return PageResult(items: items, page: q.page, size: q.size, total: total);
  }

  @override
  Future<Watch?> findById(int id) async {
    await Future.delayed(const Duration(milliseconds: 120));
    for (final w in _watches) {
      if (w.id == id) return w;
    }
    return null;
  }

  @override
  Future<List<Watch>> findByManufactureId(int manufactureId) async {
    await Future.delayed(const Duration(milliseconds: 100));
    return _watches
        .where((w) => w.manufactureId == manufactureId && !w.isDeleted)
        .toList();
  }

  @override
  Future<List<MovementType>> getMovementTypes() async =>
      List.unmodifiable(seedMovementTypes);

  @override
  Future<Watch> create(Watch watch) async {
    final created = Watch(
      id: _nextId++,
      name: watch.name,
      reference: watch.reference,
      year: watch.year,
      caseDiameterMm: watch.caseDiameterMm,
      waterResistanceM: watch.waterResistanceM,
      priceUsd: watch.priceUsd,
      manufactureId: watch.manufactureId,
      movementId: watch.movementId,
      description: watch.description,
    );
    _watches.add(created);
    return created;
  }

  @override
  Future<Watch> update(Watch watch) async {
    final i = _watches.indexWhere((w) => w.id == watch.id);
    if (i == -1) throw StateError('Модель часов #${watch.id} не найдена');
    _watches[i] = watch;
    return watch;
  }

  @override
  Future<void> softDelete(int id) async {
    final i = _watches.indexWhere((w) => w.id == id);
    if (i == -1) throw StateError('Модель часов #$id не найдена');
    _watches[i] = _watches[i].copyWith(deletedAt: DateTime.now());
  }

  @override
  Future<void> hardDelete(int id) async {
    _watches.removeWhere((w) => w.id == id);
  }

  @override
  Future<void> restore(int id) async {
    final i = _watches.indexWhere((w) => w.id == id);
    if (i == -1) throw StateError('Модель часов #$id не найдена');
    _watches[i] = _watches[i].copyWith(clearDeletedAt: true);
  }

  @override
  Future<int> deleteMany(List<int> ids) async {
    var count = 0;
    for (final id in ids) {
      // Исправленная ошибка из задания: вместо !w[i].isDeleted проверяем !w.isDeleted
      final i = _watches.indexWhere((w) => w.id == id && !w.isDeleted);
      if (i != -1) {
        _watches[i] = _watches[i].copyWith(deletedAt: DateTime.now());
        count++;
      }
    }
    return count;
  }
}
