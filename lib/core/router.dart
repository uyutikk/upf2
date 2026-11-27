import 'package:go_router/go_router.dart';
import '../models/manufacture_query.dart';
import '../models/watch_query.dart';
import '../screens/manufacture_detail_screen.dart';
import '../screens/manufacture_list_screen.dart';
import '../screens/not_found_screen.dart';
import '../screens/watch_detail_screen.dart';
import '../screens/watch_list_screen.dart';
import '../widgets/app_scaffold.dart';

final appRouter = GoRouter(
  initialLocation: '/watches',
  routes: [
    GoRoute(
      path: '/',
      redirect: (_, _) => '/watches',
    ),
    ShellRoute(
      builder: (context, state, child) {
        final location = state.uri.path;
        final selectedIndex = location.startsWith('/manufactures') ? 1 : 0;
        return AppScaffold(
          selectedIndex: selectedIndex,
          onDestinationSelected: (index) {
            if (index == 0) {
              context.go('/watches');
            } else {
              context.go('/manufactures');
            }
          },
          child: child,
        );
      },
      routes: [
        GoRoute(
          path: '/watches',
          builder: (context, state) {
            final q = state.uri.queryParameters;
            return WatchListScreen(
              urlQuery: WatchQuery.fromQueryParameters(q),
              simulateError: q['simulateError'] == '1',
            );
          },
          routes: [
            GoRoute(
              path: ':id',
              builder: (context, state) {
                final id = int.tryParse(state.pathParameters['id'] ?? '');
                if (id == null) {
                  return NotFoundScreen(location: state.uri.toString());
                }
                return WatchDetailScreen(watchId: id);
              },
            ),
          ],
        ),
        GoRoute(
          path: '/manufactures',
          builder: (context, state) {
            final q = state.uri.queryParameters;
            return ManufactureListScreen(
              urlQuery: ManufactureQuery.fromQueryParameters(q),
              simulateError: q['simulateError'] == '1',
            );
          },
          routes: [
            GoRoute(
              path: ':id',
              builder: (context, state) {
                final id = int.tryParse(state.pathParameters['id'] ?? '');
                if (id == null) {
                  return NotFoundScreen(location: state.uri.toString());
                }
                return ManufactureDetailScreen(manufactureId: id);
              },
            ),
          ],
        ),
      ],
    ),
  ],
  errorBuilder: (context, state) =>
      NotFoundScreen(location: state.uri.toString()),
);
