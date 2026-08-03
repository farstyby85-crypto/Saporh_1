import 'package:flutter/material.dart';

import '../repositories/community_repository.dart';
import '../sync/supabase_sync_service.dart';

/// Provides shared services to the widget tree.
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.repository,
    required this.syncService,
    required super.child,
  });

  final CommunityRepository repository;
  final SupabaseSyncService syncService;

  static CommunityRepository of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope not found in widget tree');
    return scope!.repository;
  }

  static CommunityRepository read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope not found in widget tree');
    return scope!.repository;
  }

  static SupabaseSyncService syncOf(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope not found in widget tree');
    return scope!.syncService;
  }

  static SupabaseSyncService syncRead(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope not found in widget tree');
    return scope!.syncService;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) {
    return repository != oldWidget.repository ||
        syncService != oldWidget.syncService;
  }
}
