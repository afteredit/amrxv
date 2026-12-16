import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../core/auth_service.dart';
import '../data/api_client.dart';
import '../data/database.dart';
import '../data/repositories.dart';
import '../data/sync_engine.dart';
import 'data_store.dart';

/// Composition root: exposes the graph to the widget tree and rebuilds
/// everything underneath whenever [DataStore] or [SyncEngine] changes.
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.auth,
    required this.sync,
    required this.data,
    required this.repos,
    required this.api,
    required super.child,
  });

  final AuthService auth;
  final SyncEngine sync;
  final DataStore data;
  final Repositories repos;
  final ApiClient api;

  /// Registers the caller as a dependent — use inside `build`.
  static AppScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope is missing above this context');
    return scope!;
  }

  /// Reads without subscribing — only for imperative calls (event handlers).
  static AppScope read(BuildContext context) {
    final scope =
        context.getElementForInheritedWidgetOfExactType<AppScope>()?.widget
            as AppScope?;
    assert(scope != null, 'AppScope is missing above this context');
    return scope!;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) => true;
}

/// Bootstraps the whole application graph exactly once.
Future<AppGraph> buildAppGraph() async {
  final db = await AppDatabase.open();
  final repos = Repositories(db);
  final api = ApiClient(endpoint: db.getSyncState('server_url'));
  final auth = AuthService(api, db);
  final sync = SyncEngine(api: api, db: db, repos: repos);
  final data = DataStore(repos, sync, auth);

  await auth.restore();
  sync.loadAutoSync();
  data.loadPreferences();
  data.reloadAll();
  // Warm the installed-app list so the drawer and the home screen both read
  // one decoded set of icons instead of decoding twice. Failures are
  // swallowed — a device that refuses the query simply shows no drawer.
  unawaited(data.loadInstalledApps().catchError((_) {}));

  return AppGraph(auth: auth, sync: sync, data: data, repos: repos, api: api);
}

class AppGraph {
  AppGraph({
    required this.auth,
    required this.sync,
    required this.data,
    required this.repos,
    required this.api,
  }) : _rootListenable = Listenable.merge([data, sync]);

  final AuthService auth;
  final SyncEngine sync;
  final DataStore data;
  final Repositories repos;
  final ApiClient api;
  final Listenable _rootListenable;

  /// Rebuilds [builder]'s subtree on every data/sync change. Pages inside
  /// navigator routes are refreshed too because they call [AppScope.of].
  Widget wrap({required Widget Function(BuildContext context) builder}) {
    return ListenableBuilder(
      listenable: _rootListenable,
      builder: (context, _) => AppScope(
        auth: auth,
        sync: sync,
        data: data,
        repos: repos,
        api: api,
        child: Builder(builder: builder),
      ),
    );
  }

  void dispose() {
    sync.dispose();
    data.dispose();
    api.dispose();
    AppDatabase.close();
  }
}
