import 'package:flutter/material.dart';

/// Описание одной колонки для обобщённой таблицы [EntityTable].
class TableColumnSpec<T> {
  final String label;
  final String? sortField;
  final bool numeric;
  final Widget Function(T item) build;

  const TableColumnSpec({
    required this.label,
    required this.build,
    this.sortField,
    this.numeric = false,
  });
}

/// Обобщённая переиспользуемая таблица для любых сущностей каталога.
/// Поддерживает двумерную прокрутку, сортировку по заголовкам,
/// множественное выделение строк и настраиваемые действия.
class EntityTable<T> extends StatelessWidget {
  final List<TableColumnSpec<T>> columns;
  final List<T> items;
  final int Function(T item) idOf;
  final bool Function(T item)? isDeletedOf;
  final Set<int> selected;
  final ValueChanged<int>? onToggleSelect;
  final String? sortField;
  final bool sortAscending;
  final void Function(String field)? onSort;
  final void Function(T item)? onRowTap;
  final List<Widget> Function(T item)? actions;

  const EntityTable({
    super.key,
    required this.columns,
    required this.items,
    required this.idOf,
    this.isDeletedOf,
    this.selected = const {},
    this.onToggleSelect,
    this.sortField,
    this.sortAscending = true,
    this.onSort,
    this.onRowTap,
    this.actions,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasActions = actions != null;
    final activeSortIndex = sortField == null
        ? null
        : columns.indexWhere((c) => c.sortField == sortField);

    final dataColumns = <DataColumn>[
      for (final col in columns)
        DataColumn(
          label: Text(
            col.label,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          numeric: col.numeric,
          onSort: col.sortField != null && onSort != null
              ? (_, _) => onSort!(col.sortField!)
              : null,
        ),
      if (hasActions)
        const DataColumn(
          label: Text(
            'Действия',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
    ];

    final dataRows = <DataRow>[
      for (final item in items)
        () {
          final id = idOf(item);
          final isSelected = selected.contains(id);
          final isDeleted = isDeletedOf?.call(item) ?? false;

          return DataRow(
            selected: isSelected,
            color: isDeleted
                ? WidgetStatePropertyAll(
                    theme.colorScheme.errorContainer.withValues(alpha: 0.25),
                  )
                : null,
            onSelectChanged: onToggleSelect != null && !isDeleted
                ? (_) => onToggleSelect!(id)
                : null,
            cells: [
              for (final col in columns)
                DataCell(
                  DefaultTextStyle.merge(
                    style: isDeleted
                        ? TextStyle(
                            decoration: TextDecoration.lineThrough,
                            color: theme.colorScheme.onSurfaceVariant,
                          )
                        : const TextStyle(),
                    child: col.build(item),
                  ),
                  onTap: onRowTap != null ? () => onRowTap!(item) : null,
                ),
              if (hasActions)
                DataCell(
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: actions!(item),
                  ),
                ),
            ],
          );
        }(),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          scrollDirection: Axis.vertical,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: constraints.maxWidth),
              child: DataTable(
                showCheckboxColumn: onToggleSelect != null,
                sortColumnIndex:
                    activeSortIndex != null && activeSortIndex >= 0
                        ? activeSortIndex
                        : null,
                sortAscending: sortAscending,
                columns: dataColumns,
                rows: dataRows,
              ),
            ),
          ),
        );
      },
    );
  }
}
