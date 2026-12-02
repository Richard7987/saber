import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:saber/data/nextcloud/saber_syncer.dart';
import 'package:saber/data/prefs.dart';

/// Checks for remote changes while Saber is open, so that notes edited on
/// other devices show up without pressing the sync button.
abstract class AutoSync {
  static const interval = Duration(minutes: 5);

  static Timer? _timer;
  static AppLifecycleListener? _lifecycleListener;

  /// Checks every [interval], and whenever the app comes back to the
  /// foreground. Local changes are already uploaded when they're saved.
  static void start() {
    _timer ??= Timer.periodic(interval, (_) => refreshDownloads());
    _lifecycleListener ??= AppLifecycleListener(
      onResume: () => refreshDownloads(),
    );
  }

  @visibleForTesting
  static void Function() refreshDownloads = () {
    if (!stows.loggedIn) return;
    if (syncer.downloader.isRefreshing) return;
    syncer.downloader.refresh();
  };

  @visibleForTesting
  static void stop() {
    _timer?.cancel();
    _timer = null;
    _lifecycleListener?.dispose();
    _lifecycleListener = null;
  }
}
