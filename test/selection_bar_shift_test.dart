import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saber/components/canvas/pencil_shader.dart';
import 'package:saber/components/toolbar/toolbar.dart';
import 'package:saber/data/file_manager/file_manager.dart';
import 'package:saber/data/flavor_config.dart';
import 'package:saber/data/prefs.dart';
import 'package:saber/data/tools/pen.dart';
import 'package:saber/data/tools/select.dart';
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

  for (final alignment in AxisDirection.values) {
    testWidgets('Selecting does not move the page (toolbar $alignment)', (
      tester,
    ) async {
      Select.currentSelect.unselect();
      stows.lastTool.value = .fountainPen;
      stows.editorToolbarAlignment.value = alignment;
      addTearDown(() => stows.editorToolbarAlignment.value = .down);

      await tester.pumpWidget(MaterialApp(home: Editor()));
      final state = tester.state<EditorState>(find.byType(Editor));
      addTearDown(state.cancelAutosaveAndMarkSaved);
      await tester.pumpAndSettle();

      final renderBox = state.coreInfo.pages[0].renderBox!;
      Offset global(Offset local) => renderBox.localToGlobal(local);
      void drawPath(List<Offset> points) {
        state.dragPageIndex = 0;
        state.onDrawStart(ScaleStartDetails(focalPoint: global(points.first)));
        for (final point in points.skip(1)) {
          state.onDrawUpdate(ScaleUpdateDetails(focalPoint: global(point)));
        }
        state.onDrawEnd(ScaleEndDetails());
      }

      state.currentTool = Pen.currentPen;
      drawPath(const [Offset(100, 100), Offset(140, 140)]);

      final before = renderBox.localToGlobal(Offset.zero);
      await tester.pumpAndSettle();
      final toolbarBefore = tester.getSize(find.byType(Toolbar));
      state.currentTool = Select.currentSelect;
      drawPath(const [
        Offset(50, 50),
        Offset(200, 50),
        Offset(200, 200),
        Offset(50, 200),
        Offset(50, 60),
      ]);
      expect(Select.currentSelect.doneSelecting, isTrue);
      await tester.pumpAndSettle();

      final after = renderBox.localToGlobal(Offset.zero);
      expect(
        tester.getSize(find.byType(Toolbar)),
        isNot(toolbarBefore),
        reason: 'The selection bar should have opened',
      );
      expect(after, before);
    });
  }
}
