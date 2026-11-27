import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:provider/provider.dart';
import 'core/router.dart';
import 'repositories/in_memory_manufacture_repository.dart';
import 'repositories/in_memory_watch_repository.dart';
import 'repositories/manufacture_repository.dart';
import 'repositories/watch_repository.dart';
import 'state/manufacture_list_notifier.dart';
import 'state/watch_list_notifier.dart';

void main() {
  usePathUrlStrategy();
  runApp(
    MultiProvider(
      providers: [
        Provider<ManufactureRepository>(
          create: (_) => InMemoryManufactureRepository(),
        ),
        Provider<WatchRepository>(
          create: (_) => InMemoryWatchRepository(),
        ),
        ChangeNotifierProvider<WatchListNotifier>(
          create: (context) => WatchListNotifier(
            context.read<WatchRepository>(),
            context.read<ManufactureRepository>(),
          ),
        ),
        ChangeNotifierProvider<ManufactureListNotifier>(
          create: (context) => ManufactureListNotifier(
            context.read<ManufactureRepository>(),
          ),
        ),
      ],
      child: const WatchCatalogApp(),
    ),
  );
}

class WatchCatalogApp extends StatelessWidget {
  const WatchCatalogApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Каталог наручных часов',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1E3A5F)),
        useMaterial3: true,
      ),
      routerConfig: appRouter,
    );
  }
}
