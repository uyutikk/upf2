import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/breakpoints.dart';
import '../models/manufacture.dart';
import '../models/manufacture_query.dart';
import '../state/list_state.dart';
import '../state/manufacture_list_notifier.dart';
import '../widgets/entity_table.dart';
import '../widgets/pagination_bar.dart';
import '../widgets/state_views.dart';

class ManufactureListScreen extends StatefulWidget {
  final ManufactureQuery urlQuery;
  final bool simulateError;

  const ManufactureListScreen({
    super.key,
    required this.urlQuery,
    this.simulateError = false,
  });

  @override
  State<ManufactureListScreen> createState() => _ManufactureListScreenState();
}

class _ManufactureListScreenState extends State<ManufactureListScreen> {
  late final TextEditingController _searchController;
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.urlQuery.search);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ManufactureListNotifier>().syncFromUrl(
            widget.urlQuery,
            simulateError: widget.simulateError,
          );
    });
  }

  @override
  void didUpdateWidget(covariant ManufactureListScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.urlQuery != widget.urlQuery ||
        oldWidget.simulateError != widget.simulateError) {
      if (_searchController.text != widget.urlQuery.search) {
        _searchController.text = widget.urlQuery.search;
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.read<ManufactureListNotifier>().syncFromUrl(
              widget.urlQuery,
              simulateError: widget.simulateError,
            );
      });
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _navigateWithQuery(ManufactureQuery next) {
    final params = next.toQueryParameters();
    final uri = Uri(
      path: '/manufactures',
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

  Future<void> _confirmBulkDelete(ManufactureListNotifier notifier) async {
    final count = notifier.selected.length;
    final ok = await showConfirmDialog(
      context,
      title: 'Удалить выбранные мануфактуры?',
      message:
          'Будет выполнено логическое удаление $count записей. Их можно будет восстановить позже.',
      confirmLabel: 'Удалить ($count)',
    );
    if (!ok || !mounted) return;
    await notifier.deleteSelected();
  }

  Future<void> _confirmSoftDelete(
    ManufactureListNotifier notifier,
    Manufacture m,
  ) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Удалить мануфактуру?',
      message: '«${m.name}» будет скрыта из списка (логическое удаление).',
    );
    if (!ok || !mounted) return;
    await notifier.softDelete(m.id);
  }

  Future<void> _confirmHardDelete(
    ManufactureListNotifier notifier,
    Manufacture m,
  ) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Удалить навсегда?',
      message:
          '«${m.name}» будет удалена физически без возможности восстановления.',
      confirmLabel: 'Удалить навсегда',
    );
    if (!ok || !mounted) return;
    await notifier.hardDelete(m.id);
  }

  @override
  Widget build(BuildContext context) {
    final notifier = context.watch<ManufactureListNotifier>();
    final query = widget.urlQuery;
    final isCompact = screenSizeOf(context) == ScreenSize.compact;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Часовые мануфактуры'),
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
              ListLoading<Manufacture>() => const Center(
                  child: CircularProgressIndicator(),
                ),
              ListFailed<Manufacture>(:final message) => ErrorStateView(
                  message: message,
                  onRetry: () {
                    if (widget.simulateError) {
                      _navigateWithQuery(query);
                    } else {
                      notifier.load();
                    }
                  },
                ),
              ListLoaded<Manufacture>(:final result)
                  when result.items.isEmpty =>
                EmptyStateView(
                  title: 'Мануфактуры не найдены',
                  subtitle: 'Измените поисковый запрос или сбросьте фильтры.',
                  onReset: query.hasActiveFilters
                      ? () => _navigateWithQuery(const ManufactureQuery())
                      : null,
                ),
              ListLoaded<Manufacture>(:final result) => Column(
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
    ManufactureListNotifier notifier,
    ManufactureQuery query,
  ) {
    final theme = Theme.of(context);
    final countries = notifier.countries;
    final validCountry =
        countries.contains(query.country) ? query.country : null;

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
                labelText: 'Поиск (название / страна)',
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
            width: 200,
            child: DropdownButtonFormField<String?>(
              key: ValueKey('country_$validCountry'),
              initialValue: validCountry,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Страна',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('Все страны'),
                ),
                for (final c in countries)
                  DropdownMenuItem<String?>(
                    value: c,
                    child: Text(c),
                  ),
              ],
              onChanged: (v) => _navigateWithQuery(query.copyWith(country: v)),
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
                _navigateWithQuery(const ManufactureQuery());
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
    ManufactureListNotifier notifier,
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
            'Выбрано мануфактур: ${notifier.selected.length}',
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
    ManufactureListNotifier notifier,
    List<Manufacture> items,
    ManufactureQuery query,
  ) {
    return EntityTable<Manufacture>(
      items: items,
      idOf: (m) => m.id,
      isDeletedOf: (m) => m.isDeleted,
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
      onRowTap: (m) => context.go('/manufactures/${m.id}'),
      columns: [
        TableColumnSpec<Manufacture>(
          label: 'Мануфактура',
          sortField: 'name',
          build: (m) => Text(
            m.name,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
        ),
        TableColumnSpec<Manufacture>(
          label: 'Страна',
          sortField: 'country',
          build: (m) => Text(m.country),
        ),
        TableColumnSpec<Manufacture>(
          label: 'Год основания',
          sortField: 'foundedYear',
          numeric: true,
          build: (m) => Text('${m.foundedYear}'),
        ),
        TableColumnSpec<Manufacture>(
          label: 'Коллекций',
          sortField: 'collectionsCount',
          numeric: true,
          build: (m) => Text('${m.collectionsCount}'),
        ),
      ],
      actions: (m) => _buildRowActions(context, notifier, m),
    );
  }

  Widget _buildCardList(
    BuildContext context,
    ManufactureListNotifier notifier,
    List<Manufacture> items,
  ) {
    final theme = Theme.of(context);
    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final m = items[index];
        final isSelected = notifier.selected.contains(m.id);
        return Card(
          color: m.isDeleted
              ? theme.colorScheme.errorContainer.withValues(alpha: 0.25)
              : null,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => context.go('/manufactures/${m.id}'),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (!m.isDeleted)
                        Checkbox(
                          value: isSelected,
                          onChanged: (_) => notifier.toggleSelection(m.id),
                        ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              m.name,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                decoration: m.isDeleted
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                            Text(
                              '${m.country} • Основана в ${m.foundedYear} г.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    m.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: _buildRowActions(context, notifier, m),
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
    ManufactureListNotifier notifier,
    Manufacture m,
  ) {
    if (m.isDeleted) {
      return [
        Tooltip(
          message: 'Восстановить',
          child: IconButton(
            icon: const Icon(Icons.restore_from_trash),
            onPressed: () => notifier.restore(m.id),
          ),
        ),
        Tooltip(
          message: 'Удалить навсегда',
          child: IconButton(
            icon: Icon(
              Icons.delete_forever,
              color: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => _confirmHardDelete(notifier, m),
          ),
        ),
      ];
    }
    return [
      Tooltip(
        message: 'Открыть карточку',
        child: IconButton(
          icon: const Icon(Icons.open_in_new),
          onPressed: () => context.go('/manufactures/${m.id}'),
        ),
      ),
      Tooltip(
        message: 'Удалить (логически)',
        child: IconButton(
          icon: const Icon(Icons.delete_outline),
          onPressed: () => _confirmSoftDelete(notifier, m),
        ),
      ),
    ];
  }
}
