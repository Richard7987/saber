import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saber/components/toolbar/toolbar.dart';
import 'package:saber/data/file_manager/file_manager.dart';
import 'package:saber/data/flavor_config.dart';
import 'package:saber/data/pencil_interaction.dart';
import 'package:saber/data/tools/eraser.dart';
import 'package:saber/data/tools/highlighter.dart';
import 'package:saber/data/tools/pen.dart';
import 'package:saber/data/tools/pencil.dart';
import 'package:saber/pages/editor/editor.dart';

import 'utils/test_mock_channel_handlers.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    setupMockPathProvider();
    setupMockPrinting();
    FlavorConfig.setup();
    await FileManager.init();
  });
  tearDown(PencilInteraction.reset);

  test('Unknown actions are ignored', () {
    expect(
      PencilPreferredAction.parse('switchEraser'),
      PencilPreferredAction.switchEraser,
    );
    expect(
      PencilPreferredAction.parse('somethingNew'),
      PencilPreferredAction.ignore,
    );
    expect(PencilPreferredAction.parse(null), PencilPreferredAction.ignore);
  });

  Future<void> sendGesture(
    WidgetTester tester, {
    String gesture = 'doubleTap',
    required String action,
  }) async {
    await PencilInteraction.handleMethodCall(
      MethodCall('onGesture', {'gesture': gesture, 'action': action}),
    );
    await tester.pump();
  }

  Future<EditorState> pumpEditor(WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(home: Editor()));
    final state = tester.state<EditorState>(find.byType(Editor));
    addTearDown(state.cancelAutosaveAndMarkSaved);
    await tester.pump();
    return state;
  }

  void setTool(WidgetTester tester, Pen tool) =>
      tester.widget<Toolbar>(find.byType(Toolbar)).setTool(tool);

  testWidgets('Double-tap toggles the eraser', (tester) async {
    final state = await pumpEditor(tester);
    setTool(tester, Pencil.currentPencil);
    await tester.pump();

    await sendGesture(tester, action: 'switchEraser');
    expect(state.currentTool, isA<Eraser>());

    await sendGesture(tester, action: 'switchEraser');
    expect(state.currentTool, isA<Pencil>());
  });

  testWidgets('Squeeze can switch to the previous tool', (tester) async {
    final state = await pumpEditor(tester);
    setTool(tester, Highlighter.currentHighlighter);
    await tester.pump();
    setTool(tester, Pencil.currentPencil);
    await tester.pump();

    await sendGesture(tester, gesture: 'squeeze', action: 'switchPrevious');
    expect(state.currentTool, isA<Highlighter>());

    await sendGesture(tester, gesture: 'squeeze', action: 'switchPrevious');
    expect(state.currentTool, isA<Pencil>());
  });

  testWidgets('Ignored actions do nothing', (tester) async {
    final state = await pumpEditor(tester);
    setTool(tester, Pencil.currentPencil);
    await tester.pump();

    await sendGesture(tester, action: 'ignore');
    await sendGesture(tester, action: 'runSystemShortcut');
    expect(state.currentTool, isA<Pencil>());
  });
}
