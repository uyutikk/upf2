import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../models/manufacture.dart';
import '../models/watch.dart';
import '../state/manufacture_list_notifier.dart';
import '../state/watch_list_notifier.dart';
import '../widgets/state_views.dart';

class ManufactureDetailScreen extends StatefulWidget {
  final int manufactureId;

  const ManufactureDetailScreen({super.key, required this.manufactureId});

  @override
  State<ManufactureDetailScreen> createState() =>
      _ManufactureDetailScreenState();
}

class _ManufactureDetailScreenState extends State<ManufactureDetailScreen> {
  Manufacture? _manufacture;
  List<Watch> _watches = const [];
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
      final mfNotifier = context.read<ManufactureListNotifier>();
      final watchNotifier = context.read<WatchListNotifier>();
      final mf = await mfNotifier.loadById(widget.manufactureId);
      final watches = mf != null
          ? await watchNotifier.loadByManufactureId(mf.id)
          : <Watch>[];
      if (!mounted) return;
      setState(() {
        _manufacture = mf;
        _watches = watches;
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
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/manufactures'),
        ),
        title: Text(_manufacture?.name ?? 'Карточка мануфактуры'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorStateView(message: _error!, onRetry: _load)
              : _manufacture == null
                  ? EmptyStateView(
                      title: 'Мануфактура не найдена',
                      subtitle:
                          'Запись с идентификатором #${widget.manufactureId} отсутствует.',
                      onReset: () => context.go('/manufactures'),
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
                                  Text(
                                    _manufacture!.name,
                                    style: theme.textTheme.headlineSmall
                                        ?.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${_manufacture!.country} • Основана в ${_manufacture!.foundedYear} году • Коллекций: ${_manufacture!.collectionsCount}',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                  const Divider(height: 32),
                                  Text(_manufacture!.description),
                                  const SizedBox(height: 24),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Модели в каталоге (${_watches.length})',
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      TextButton(
                                        onPressed: () => context.go(
                                          '/watches?manufactureId=${_manufacture!.id}',
                                        ),
                                        child: const Text(
                                          'Открыть в каталоге',
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  if (_watches.isEmpty)
                                    const Text('Нет активных моделей в каталоге.')
                                  else
                                    for (final w in _watches)
                                      ListTile(
                                        contentPadding: EdgeInsets.zero,
                                        leading: const Icon(Icons.watch),
                                        title: Text(w.name),
                                        subtitle: Text(
                                          'Ref. ${w.reference} • ${w.year} г.',
                                        ),
                                        trailing: Text('\$${w.priceUsd}'),
                                        onTap: () =>
                                            context.go('/watches/${w.id}'),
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
}
