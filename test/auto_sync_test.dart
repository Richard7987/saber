import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saber/data/nextcloud/auto_sync.dart';

void main() {
  testWidgets('Checks for remote changes periodically and on resume', (
    tester,
  ) async {
    var refreshes = 0;
    final original = AutoSync.refreshDownloads;
    AutoSync.refreshDownloads = () => refreshes++;
    addTearDown(() {
      AutoSync.stop();
      AutoSync.refreshDownloads = original;
    });

    AutoSync.start();
    AutoSync.start(); // starting twice doesn't double the checks
    expect(refreshes, 0);

    await tester.pump(AutoSync.interval);
    expect(refreshes, 1);
    await tester.pump(AutoSync.interval * 2);
    expect(refreshes, 3);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(refreshes, 4);
  });
}
