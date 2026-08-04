import 'package:flutter/material.dart';

import '../app_scope.dart';

/// Listens to [SupabaseSyncService.realtimeTick] and reloads list futures
/// without remounting the whole tab.
mixin RealtimeRefreshMixin<T extends StatefulWidget> on State<T> {
  ValueNotifier<int>? _realtimeTick;
  bool _dataStarted = false;

  /// Call from [State.didChangeDependencies] after invoking super.
  void bindRealtimeRefresh(VoidCallback onTick) {
    final tick = AppScope.syncOf(context).realtimeTick;
    if (!identical(_realtimeTick, tick)) {
      _realtimeTick?.removeListener(onTick);
      _realtimeTick = tick;
      _realtimeTick!.addListener(onTick);
    }
  }

  /// Returns true only on the first call — use to load data once.
  bool claimInitialLoad() {
    if (_dataStarted) return false;
    _dataStarted = true;
    return true;
  }

  /// Call from [State.dispose] before super.
  void unbindRealtimeRefresh(VoidCallback onTick) {
    _realtimeTick?.removeListener(onTick);
    _realtimeTick = null;
  }
}
