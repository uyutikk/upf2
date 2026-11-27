import 'package:flutter_test/flutter_test.dart';
import 'package:watch_catalog/models/watch_query.dart';
import 'package:watch_catalog/repositories/in_memory_manufacture_repository.dart';
import 'package:watch_catalog/repositories/in_memory_watch_repository.dart';
import 'package:watch_catalog/models/manufacture_query.dart';

void main() {
  group('InMemoryWatchRepository', () {
    test('пагинация возвращает корректные страницы из 25 записей', () async {
      final repo = InMemoryWatchRepository();
      final p1 = await repo.find(const WatchQuery(page: 1, size: 10));
      expect(p1.total, 25);
      expect(p1.items.length, 10);
      expect(p1.totalPages, 3);
      expect(p1.hasPrevious, isFalse);
      expect(p1.hasNext, isTrue);

      final p3 = await repo.find(const WatchQuery(page: 3, size: 10));
      expect(p3.items.length, 5);
      expect(p3.hasNext, isFalse);
    });

    test('поиск и комбинированные фильтры (механизм + мануфактура + годы)', () async {
      final repo = InMemoryWatchRepository();
      final res = await repo.find(
        const WatchQuery(
          search: 'PRX',
          movementId: 1,
          manufactureId: 5,
          yearFrom: 2020,
          yearTo: 2023,
        ),
      );
      expect(res.total, 1);
      expect(res.items.single.reference, 'T137.407.11.041.00');
    });

    test('deleteMany (исправленный), softDelete, restore и hardDelete', () async {
      final repo = InMemoryWatchRepository();
      final deleted = await repo.deleteMany([1, 2, 2]);
      expect(deleted, 2);

      final activeOnly = await repo.find(const WatchQuery(size: 50));
      expect(activeOnly.total, 23);

      final withDeleted = await repo.find(
        const WatchQuery(size: 50, includeDeleted: true),
      );
      expect(withDeleted.total, 25);

      await repo.restore(1);
      final afterRestore = await repo.find(const WatchQuery(size: 50));
      expect(afterRestore.total, 24);

      await repo.hardDelete(2);
      final afterHard = await repo.find(
        const WatchQuery(size: 50, includeDeleted: true),
      );
      expect(afterHard.total, 24);
    });

    test('сериализация WatchQuery в URL и обратное восстановление', () {
      const q = WatchQuery(
        search: 'Rolex',
        movementId: 1,
        manufactureId: 1,
        yearFrom: 2018,
        yearTo: 2024,
        sortField: 'year',
        sortAscending: false,
        page: 2,
        size: 25,
        includeDeleted: true,
      );
      final params = q.toQueryParameters();
      expect(params['sort'], 'year,desc');
      final restored = WatchQuery.fromQueryParameters(params);
      expect(restored, q);
    });
  });

  group('InMemoryManufactureRepository', () {
    test('поиск по стране и сортировка по году основания', () async {
      final repo = InMemoryManufactureRepository();
      final res = await repo.find(
        const ManufactureQuery(
          search: 'Япония',
          sortField: 'foundedYear',
          sortAscending: true,
        ),
      );
      expect(res.total, 3);
      expect(res.items.first.name, 'Seiko');
      expect(res.items.last.name, 'Casio');
    });
  });
}
