import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saber/components/canvas/canvas_gesture_detector.dart';
import 'package:saber/components/canvas/pencil_shader.dart';
import 'package:saber/data/file_manager/file_manager.dart';
import 'package:saber/data/flavor_config.dart';
import 'package:saber/data/prefs.dart';
import 'package:saber/pages/editor/editor.dart';

import 'utils/test_mock_channel_handlers.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    setupMockPathProvider();
    setupMockPrinting();
    FlavorConfig.setup();
    await Future.wait([FileManager.init(), PencilShader.init()]);
  });

  testWidgets('The current page is the one in the middle of the screen', (
    tester,
  ) async {
    stows.editorFingerDrawing.value = false;
    addTearDown(() => stows.editorFingerDrawing.value = true);

    await tester.pumpWidget(MaterialApp(home: Editor()));
    final state = tester.state<EditorState>(find.byType(Editor));
    addTearDown(state.cancelAutosaveAndMarkSaved);
    await tester.pumpAndSettle();
    state.insertPageAfter(0);
    await tester.pumpAndSettle();
    expect(state.currentPageIndex, 0);

    // Scroll so the top of the screen is still on the first page,
    // but most of the screen shows the second page.
    final topOfSecondPage = CanvasGestureDetector.getTopOfPage(
      pageIndex: 1,
      pages: state.coreInfo.pages,
      screenWidth:
          tester.view.physicalSize.width / tester.view.devicePixelRatio,
    );
    final scrollBy = topOfSecondPage - 50;
    final finger = await tester.startGesture(
      tester.getCenter(find.byType(CanvasGestureDetector)),
    );
    const steps = 20;
    for (var i = 0; i < steps; i++) {
      await finger.moveBy(Offset(0, -scrollBy / steps));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pump(const Duration(seconds: 1));
    await finger.up();
    await tester.pumpAndSettle();

    expect(state.currentPageIndex, 1);
    await tester.pump(const Duration(seconds: 5));
  });
}
