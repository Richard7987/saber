import 'package:flutter_test/flutter_test.dart';
import 'package:saber/data/file_manager/file_manager.dart';
import 'package:saber/data/flavor_config.dart';
import 'package:saber/main.dart';
import 'package:saber/pages/home/whiteboard.dart';

import 'utils/test_mock_channel_handlers.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    setupMockPathProvider();
    FlavorConfig.setup();
    await FileManager.init();
    for (final path in ['/startup/old.sbn', '/startup/new.sbn2']) {
      await FileManager.writeFile(path, [0], awaitWrite: true);
    }
  });

  group('App.lastNotePath', () {
    test('returns the most recent note', () {
      expect(
        App.lastNotePath(['/startup/new.sbn2', '/startup/old.sbn']),
        '/startup/new',
      );
    });

    test('skips the whiteboard, assets and deleted notes', () {
      expect(
        App.lastNotePath([
          '${Whiteboard.filePath}.sbn2',
          '/startup/new.sbn2.0',
          '/startup/deleted.sbn2',
          '/startup/old.sbn',
        ]),
        '/startup/old',
      );
    });

    test('returns null if there are no notes', () {
      expect(App.lastNotePath(['/startup/deleted.sbn2']), isNull);
      expect(App.lastNotePath([]), isNull);
    });
  });
}
