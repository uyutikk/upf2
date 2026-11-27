import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../models/watch.dart';
import '../state/watch_list_notifier.dart';
import '../widgets/state_views.dart';

class WatchDetailScreen extends StatefulWidget {
  final int watchId;

  const WatchDetailScreen({super.key, required this.watchId});

  @override
  State<WatchDetailScreen> createState() => _WatchDetailScreenState();
}

class _WatchDetailScreenState extends State<WatchDetailScreen> {
  Watch? _watch;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final watch = await context.read<WatchListNotifier>().loadById(
            widget.watchId,
          );
      if (!mounted) return;
      setState(() {
        _watch = watch;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final notifier = context.watch<WatchListNotifier>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/watches'),
        ),
        title: Text(_watch?.name ?? 'Карточка модели'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorStateView(message: _error!, onRetry: _load)
              : _watch == null
                  ? EmptyStateView(
                      title: 'Модель не найдена',
                      subtitle: 'Часы с идентификатором #${widget.watchId} отсутствуют.',
                      onReset: () => context.go('/watches'),
                    )
                  : Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 720),
                          child: Card(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: 12,
                                    runSpacing: 8,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Text(
                                        _watch!.name,
                                        style: theme.textTheme.headlineSmall
                                            ?.copyWith(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      if (_watch!.isDeleted)
                                        Chip(
                                          label: const Text('Удалено'),
                                          backgroundColor:
                                              theme.colorScheme.errorContainer,
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Референс: ${_watch!.reference}',
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                  const Divider(height: 32),
                                  _specRow(
                                    'Мануфактура',
                                    notifier.manufactureNameOf(
                                      _watch!.manufactureId,
                                    ),
                                    onTap: () => context.go(
                                      '/manufactures/${_watch!.manufactureId}',
                                    ),
                                  ),
                                  _specRow(
                                    'Тип механизма',
                                    notifier.movementNameOf(_watch!.movementId),
                                  ),
                                  _specRow('Год выпуска', '${_watch!.year}'),
                                  _specRow(
                                    'Диаметр корпуса',
                                    '${_watch!.caseDiameterMm.toStringAsFixed(1)} мм',
                                  ),
                                  _specRow(
                                    'Водозащита',
                                    '${_watch!.waterResistanceM} м',
                                  ),
                                  _specRow(
                                    'Ориентировочная цена',
                                    '\$${_watch!.priceUsd}',
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'Описание',
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w600),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(_watch!.description),
                                  const SizedBox(height: 24),
                                  Wrap(
                                    spacing: 12,
                                    runSpacing: 8,
                                    children: [
                                      OutlinedButton.icon(
                                        onPressed: () =>
                                            context.go('/watches'),
                                        icon: const Icon(Icons.list),
                                        label: const Text('К списку часов'),
                                      ),
                                      if (_watch!.isDeleted)
                                        FilledButton.icon(
                                          onPressed: () async {
                                            await notifier.restore(_watch!.id);
                                            await _load();
                                          },
                                          icon: const Icon(
                                            Icons.restore_from_trash,
                                          ),
                                          label: const Text('Восстановить'),
                                        )
                                      else
                                        FilledButton.tonalIcon(
                                          onPressed: () async {
                                            final ok = await showConfirmDialog(
                                              context,
                                              title: 'Удалить модель?',
                                              message:
                                                  'Выполнить логическое удаление «${_watch!.name}»?',
                                            );
                                            if (!ok || !mounted) return;
                                            await notifier
                                                .softDelete(_watch!.id);
                                            await _load();
                                          },
                                          icon: const Icon(
                                            Icons.delete_outline,
                                          ),
                                          label: const Text('Удалить'),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
    );
  }

  Widget _specRow(String label, String value, {VoidCallback? onTap}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 180,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            child: onTap != null
                ? InkWell(
                    onTap: onTap,
                    child: Text(
                      value,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  )
                : Text(value),
          ),
        ],
      ),
    );
  }
}
