import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/breakpoints.dart';
import '../models/watch.dart';
import '../models/watch_query.dart';
import '../state/list_state.dart';
import '../state/watch_list_notifier.dart';
import '../widgets/entity_table.dart';
import '../widgets/pagination_bar.dart';
import '../widgets/state_views.dart';

class WatchListScreen extends StatefulWidget {
  final WatchQuery urlQuery;
  final bool simulateError;

  const WatchListScreen({
    super.key,
    required this.urlQuery,
    this.simulateError = false,
  });

  @override
  State<WatchListScreen> createState() => _WatchListScreenState();
}

class _WatchListScreenState extends State<WatchListScreen> {
  late final TextEditingController _searchController;
  late final TextEditingController _yearFromController;
  late final TextEditingController _yearToController;
  Timer? _searchDebounce;
  Timer? _yearDebounce;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.urlQuery.search);
    _yearFromController = TextEditingController(
      text: widget.urlQuery.yearFrom?.toString() ?? '',
    );
    _yearToController = TextEditingController(
      text: widget.urlQuery.yearTo?.toString() ?? '',
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<WatchListNotifier>().syncFromUrl(
            widget.urlQuery,
            simulateError: widget.simulateError,
          );
    });
  }

  @override
  void didUpdateWidget(covariant WatchListScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.urlQuery != widget.urlQuery ||
        oldWidget.simulateError != widget.simulateError) {
      if (_searchController.text != widget.urlQuery.search) {
        _searchController.text = widget.urlQuery.search;
      }
      final nextFrom = widget.urlQuery.yearFrom?.toString() ?? '';
      if (_yearFromController.text != nextFrom) {
        _yearFromController.text = nextFrom;
      }
      final nextTo = widget.urlQuery.yearTo?.toString() ?? '';
      if (_yearToController.text != nextTo) {
        _yearToController.text = nextTo;
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.read<WatchListNotifier>().syncFromUrl(
              widget.urlQuery,
              simulateError: widget.simulateError,
            );
      });
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _yearDebounce?.cancel();
    _searchController.dispose();
    _yearFromController.dispose();
    _yearToController.dispose();
    super.dispose();
  }

  void _navigateWithQuery(WatchQuery next) {
    final params = next.toQueryParameters();
    final uri = Uri(
      path: '/watches',
      queryParameters: params.isEmpty ? null : params,
    );
    context.go(uri.toString());
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      _navigateWithQuery(widget.urlQuery.copyWith(search: value));
    });
  }

  void _onYearChanged() {
    _yearDebounce?.cancel();
    _yearDebounce = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      final from = int.tryParse(_yearFromController.text.trim());
      final to = int.tryParse(_yearToController.text.trim());
      _navigateWithQuery(
        widget.urlQuery.copyWith(yearFrom: from, yearTo: to),
      );
    });
  }

  Future<void> _confirmBulkDelete(WatchListNotifier notifier) async {
    final count = notifier.selected.length;
    final ok = await showConfirmDialog(
      context,
      title: 'Удалить выбранные часы?',
      message:
          'Будет выполнено логическое удаление $count записей. Их можно будет восстановить позже.',
      confirmLabel: 'Удалить ($count)',
    );
    if (!ok || !mounted) return;
    final deleted = await notifier.deleteSelected();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Перемещено в удалённые: $deleted')),
    );
  }

  Future<void> _confirmSoftDelete(WatchListNotifier notifier, Watch w) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Удалить модель?',
      message:
          '«${w.name}» (${w.reference}) будет скрыта из каталога (логическое удаление).',
    );
    if (!ok || !mounted) return;
    await notifier.softDelete(w.id);
  }

  Future<void> _confirmHardDelete(WatchListNotifier notifier, Watch w) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Удалить навсегда?',
      message:
          '«${w.name}» (${w.reference}) будет удалена физически без возможности восстановления.',
      confirmLabel: 'Удалить навсегда',
    );
    if (!ok || !mounted) return;
    await notifier.hardDelete(w.id);
  }

  @override
  Widget build(BuildContext context) {
    final notifier = context.watch<WatchListNotifier>();
    final query = widget.urlQuery;
    final isCompact = screenSizeOf(context) == ScreenSize.compact;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Каталог наручных часов'),
        actions: [
          Tooltip(
            message: 'Имитировать ошибку загрузки',
            child: IconButton(
              icon: const Icon(Icons.error_outline),
              onPressed: () => notifier.simulateErrorAndReload(),
            ),
          ),
          Tooltip(
            message: 'Обновить',
            child: IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () => notifier.load(),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildFiltersBar(context, notifier, query),
          if (notifier.hasSelection) _buildSelectionBanner(context, notifier),
          Expanded(
            child: switch (notifier.state) {
              ListLoading<Watch>() => const Center(
                  child: CircularProgressIndicator(),
                ),
              ListFailed<Watch>(:final message) => ErrorStateView(
                  message: message,
                  onRetry: () {
                    if (widget.simulateError) {
                      _navigateWithQuery(query);
                    } else {
                      notifier.load();
                    }
                  },
                ),
              ListLoaded<Watch>(:final result) when result.items.isEmpty =>
                EmptyStateView(
                  title: 'Модели часов не найдены',
                  subtitle:
                      'Попробуйте изменить поисковый запрос или ослабить параметры фильтрации.',
                  onReset: query.hasActiveFilters
                      ? () => _navigateWithQuery(const WatchQuery())
                      : null,
                ),
              ListLoaded<Watch>(:final result) => Column(
                  children: [
                    Expanded(
                      child: isCompact
                          ? _buildCardList(context, notifier, result.items)
                          : _buildTable(context, notifier, result.items, query),
                    ),
                    PaginationBar(
                      page: result.page,
                      totalPages: result.totalPages,
                      totalItems: result.total,
                      pageSize: result.size,
                      onPageChanged: (p) =>
                          _navigateWithQuery(query.copyWith(page: p)),
                      onPageSizeChanged: (s) =>
                          _navigateWithQuery(query.copyWith(size: s, page: 1)),
                    ),
                  ],
                ),
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFiltersBar(
    BuildContext context,
    WatchListNotifier notifier,
    WatchQuery query,
  ) {
    final theme = Theme.of(context);
    final movements = notifier.movements;
    final manufactures = notifier.manufactures;

    final validMovementId =
        movements.any((m) => m.id == query.movementId) ? query.movementId : null;
    final validManufactureId =
        manufactures.any((m) => m.id == query.manufactureId)
            ? query.manufactureId
            : null;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        border: Border(
          bottom: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: 260,
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                labelText: 'Поиск (название / референс)',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _navigateWithQuery(query.copyWith(search: ''));
                        },
                      )
                    : null,
                border: const OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: _onSearchChanged,
            ),
          ),
          SizedBox(
            width: 220,
            child: DropdownButtonFormField<int?>(
              key: ValueKey('mv_$validMovementId'),
              initialValue: validMovementId,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Тип механизма',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: [
                const DropdownMenuItem<int?>(
                  value: null,
                  child: Text('Все механизмы'),
                ),
                for (final mv in movements)
                  DropdownMenuItem<int?>(
                    value: mv.id,
                    child: Text(mv.name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (v) =>
                  _navigateWithQuery(query.copyWith(movementId: v)),
            ),
          ),
          SizedBox(
            width: 200,
            child: DropdownButtonFormField<int?>(
              key: ValueKey('mf_$validManufactureId'),
              initialValue: validManufactureId,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Мануфактура',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: [
                const DropdownMenuItem<int?>(
                  value: null,
                  child: Text('Все мануфактуры'),
                ),
                for (final mf in manufactures)
                  DropdownMenuItem<int?>(
                    value: mf.id,
                    child: Text(mf.name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (v) =>
                  _navigateWithQuery(query.copyWith(manufactureId: v)),
            ),
          ),
          SizedBox(
            width: 110,
            child: TextField(
              controller: _yearFromController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Год от',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (_) => _onYearChanged(),
            ),
          ),
          SizedBox(
            width: 110,
            child: TextField(
              controller: _yearToController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Год до',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (_) => _onYearChanged(),
            ),
          ),
          FilterChip(
            label: const Text('Показать удалённые'),
            selected: query.includeDeleted,
            onSelected: (v) =>
                _navigateWithQuery(query.copyWith(includeDeleted: v)),
          ),
          if (query.hasActiveFilters)
            TextButton.icon(
              onPressed: () {
                _searchController.clear();
                _yearFromController.clear();
                _yearToController.clear();
                _navigateWithQuery(const WatchQuery());
              },
              icon: const Icon(Icons.filter_alt_off),
              label: const Text('Сбросить'),
            ),
        ],
      ),
    );
  }

  Widget _buildSelectionBanner(
    BuildContext context,
    WatchListNotifier notifier,
  ) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: theme.colorScheme.secondaryContainer,
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            'Выбрано записей: ${notifier.selected.length}',
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.onSecondaryContainer,
              fontWeight: FontWeight.w600,
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextButton(
                onPressed: notifier.clearSelection,
                child: const Text('Снять выделение'),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: theme.colorScheme.error,
                  foregroundColor: theme.colorScheme.onError,
                ),
                onPressed: () => _confirmBulkDelete(notifier),
                icon: const Icon(Icons.delete_sweep),
                label: Text('Удалить выбранные (${notifier.selected.length})'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTable(
    BuildContext context,
    WatchListNotifier notifier,
    List<Watch> items,
    WatchQuery query,
  ) {
    return EntityTable<Watch>(
      items: items,
      idOf: (w) => w.id,
      isDeletedOf: (w) => w.isDeleted,
      selected: notifier.selected,
      onToggleSelect: notifier.toggleSelection,
      sortField: query.sortField,
      sortAscending: query.sortAscending,
      onSort: (field) => _navigateWithQuery(
        query.copyWith(
          sortField: field,
          sortAscending: field == query.sortField ? !query.sortAscending : true,
        ),
      ),
      onRowTap: (w) => context.go('/watches/${w.id}'),
      columns: [
        TableColumnSpec<Watch>(
          label: 'Название',
          sortField: 'name',
          build: (w) => Text(
            w.name,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
        ),
        TableColumnSpec<Watch>(
          label: 'Референс',
          build: (w) => Text(w.reference),
        ),
        TableColumnSpec<Watch>(
          label: 'Мануфактура',
          build: (w) => Text(notifier.manufactureNameOf(w.manufactureId)),
        ),
        TableColumnSpec<Watch>(
          label: 'Механизм',
          build: (w) => Text(notifier.movementNameOf(w.movementId)),
        ),
        TableColumnSpec<Watch>(
          label: 'Год',
          sortField: 'year',
          numeric: true,
          build: (w) => Text('${w.year}'),
        ),
        TableColumnSpec<Watch>(
          label: 'Диаметр, мм',
          sortField: 'caseDiameterMm',
          numeric: true,
          build: (w) => Text(w.caseDiameterMm.toStringAsFixed(1)),
        ),
        TableColumnSpec<Watch>(
          label: 'Цена, \$',
          sortField: 'priceUsd',
          numeric: true,
          build: (w) => Text('\$${w.priceUsd}'),
        ),
      ],
      actions: (w) => _buildRowActions(context, notifier, w),
    );
  }

  Widget _buildCardList(
    BuildContext context,
    WatchListNotifier notifier,
    List<Watch> items,
  ) {
    final theme = Theme.of(context);
    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final w = items[index];
        final isSelected = notifier.selected.contains(w.id);
        return Card(
          color: w.isDeleted
              ? theme.colorScheme.errorContainer.withValues(alpha: 0.25)
              : null,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => context.go('/watches/${w.id}'),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (!w.isDeleted)
                        Checkbox(
                          value: isSelected,
                          onChanged: (_) => notifier.toggleSelection(w.id),
                        ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              w.name,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                decoration: w.isDeleted
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                            Text(
                              '${notifier.manufactureNameOf(w.manufactureId)} • Ref. ${w.reference}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '\$${w.priceUsd}',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Chip(
                        label: Text(notifier.movementNameOf(w.movementId)),
                        visualDensity: VisualDensity.compact,
                      ),
                      Chip(
                        label: Text('${w.year} г.'),
                        visualDensity: VisualDensity.compact,
                      ),
                      Chip(
                        label: Text('${w.caseDiameterMm.toStringAsFixed(1)} мм'),
                        visualDensity: VisualDensity.compact,
                      ),
                      if (w.isDeleted)
                        Chip(
                          label: const Text('Удалено'),
                          backgroundColor: theme.colorScheme.errorContainer,
                          visualDensity: VisualDensity.compact,
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: _buildRowActions(context, notifier, w),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  List<Widget> _buildRowActions(
    BuildContext context,
    WatchListNotifier notifier,
    Watch w,
  ) {
    if (w.isDeleted) {
      return [
        Tooltip(
          message: 'Восстановить',
          child: IconButton(
            icon: const Icon(Icons.restore_from_trash),
            onPressed: () => notifier.restore(w.id),
          ),
        ),
        Tooltip(
          message: 'Удалить навсегда',
          child: IconButton(
            icon: Icon(
              Icons.delete_forever,
              color: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => _confirmHardDelete(notifier, w),
          ),
        ),
      ];
    }
    return [
      Tooltip(
        message: 'Открыть карточку',
        child: IconButton(
          icon: const Icon(Icons.open_in_new),
          onPressed: () => context.go('/watches/${w.id}'),
        ),
      ),
      Tooltip(
        message: 'Удалить (логически)',
        child: IconButton(
          icon: const Icon(Icons.delete_outline),
          onPressed: () => _confirmSoftDelete(notifier, w),
        ),
      ),
    ];
  }
}
