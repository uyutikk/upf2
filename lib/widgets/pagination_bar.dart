import 'package:flutter/material.dart';

/// Панель пагинации с переходом на первую/предыдущую/следующую/последнюю
/// страницы, счётчиком записей и переключением размера страницы (10, 25, 50).
class PaginationBar extends StatelessWidget {
  final int page;
  final int totalPages;
  final int totalItems;
  final int pageSize;
  final List<int> availableSizes;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<int> onPageSizeChanged;

  const PaginationBar({
    super.key,
    required this.page,
    required this.totalPages,
    required this.totalItems,
    required this.pageSize,
    this.availableSizes = const [10, 25, 50],
    required this.onPageChanged,
    required this.onPageSizeChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        border: Border(
          top: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: Wrap(
        spacing: 16,
        runSpacing: 8,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            'Всего записей: $totalItems',
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('На странице: '),
                  const SizedBox(width: 4),
                  DropdownButton<int>(
                    value: availableSizes.contains(pageSize)
                        ? pageSize
                        : availableSizes.first,
                    underline: const SizedBox.shrink(),
                    items: [
                      for (final s in availableSizes)
                        DropdownMenuItem(value: s, child: Text('$s')),
                    ],
                    onChanged: (v) {
                      if (v != null && v != pageSize) {
                        onPageSizeChanged(v);
                      }
                    },
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Tooltip(
                    message: 'Первая страница',
                    child: IconButton(
                      icon: const Icon(Icons.first_page),
                      onPressed: page > 1 ? () => onPageChanged(1) : null,
                    ),
                  ),
                  Tooltip(
                    message: 'Предыдущая страница',
                    child: IconButton(
                      icon: const Icon(Icons.chevron_left),
                      onPressed:
                          page > 1 ? () => onPageChanged(page - 1) : null,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      'Стр. $page из $totalPages',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                  Tooltip(
                    message: 'Следующая страница',
                    child: IconButton(
                      icon: const Icon(Icons.chevron_right),
                      onPressed: page < totalPages
                          ? () => onPageChanged(page + 1)
                          : null,
                    ),
                  ),
                  Tooltip(
                    message: 'Последняя страница',
                    child: IconButton(
                      icon: const Icon(Icons.last_page),
                      onPressed: page < totalPages
                          ? () => onPageChanged(totalPages)
                          : null,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
