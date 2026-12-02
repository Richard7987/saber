import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:perfect_freehand/perfect_freehand.dart';
import 'package:saber/components/canvas/_stroke.dart';
import 'package:saber/components/canvas/pencil_shader.dart';
import 'package:saber/data/file_manager/file_manager.dart';
import 'package:saber/data/flavor_config.dart';
import 'package:saber/data/prefs.dart';
import 'package:saber/data/tools/eraser.dart';
import 'package:saber/data/tools/pen.dart';
import 'package:saber/pages/editor/editor.dart';
import 'package:sbn/has_size.dart';

import 'utils/test_mock_channel_handlers.dart';

void main() {
  /// A horizontal line from (0, 50) to (100, 50) with points every 25.
  Stroke line() => Stroke(
    color: Colors.black,
    pressureEnabled: false,
    options: StrokeOptions(size: 2),
    pageIndex: 0,
    page: const HasSize(Size(200, 200)),
    toolId: .fountainPen,
  )..addPoints([for (var x = 0.0; x <= 100; x += 25) Offset(x, 50)]);

  group('Stroke.eraseAround', () {
    test('splits the stroke where it is erased', () {
      final stroke = line();
      final parts = stroke.eraseAround(const Offset(50, 50), 10);
      expect(parts, hasLength(2));
      expect(parts.first.points.first.dx, 0);
      expect(parts.first.points.last.dx, lessThan(40));
      expect(parts.last.points.first.dx, greaterThan(60));
      expect(parts.last.points.last.dx, 100);
      for (final part in parts) {
        expect(part.color, stroke.color);
        expect(part.toolId, stroke.toolId);
        expect(part.options.size, stroke.options.size);
      }
    });

    test('erases between points that are far apart', () {
      // No original point is within 5 of (60, 50)
      final parts = line().eraseAround(const Offset(60, 50), 5);
      expect(parts, hasLength(2));
    });

    test('returns the same stroke when nothing is erased', () {
      final stroke = line();
      expect(stroke.eraseAround(const Offset(50, 100), 10), [stroke]);
    });

    test('erasing an end leaves one part, erasing all leaves none', () {
      expect(line().eraseAround(const Offset(100, 50), 10), hasLength(1));
      expect(line().eraseAround(const Offset(50, 50), 100), isEmpty);
    });
  });

  test('Parts created during a drag are not reported as erased', () {
    final eraser = Eraser();
    final stroke = line();
    var strokes = [stroke];

    void eraseAt(Offset position) {
      for (final (:stroke, :parts) in eraser.erasePartially(
        position,
        strokes.toList(),
      )) {
        final index = strokes.indexOf(stroke);
        strokes = [...strokes]..replaceRange(index, index + 1, parts);
      }
    }

    eraseAt(const Offset(30, 50));
    eraseAt(const Offset(70, 50));
    expect(strokes, hasLength(3));

    final (:erased, :added) = eraser.onDragEnd();
    expect(erased, [stroke]);
    expect(added, unorderedEquals(strokes));
  });

  group('In the editor', () {
    setUpAll(() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      setupMockPathProvider();
      setupMockPrinting();
      FlavorConfig.setup();
      await Future.wait([FileManager.init(), PencilShader.init()]);
    });

    testWidgets('A partial erase can be undone and redone', (tester) async {
      stows.partialEraser.value = true;
      addTearDown(() => stows.partialEraser.value = false);

      await tester.pumpWidget(MaterialApp(home: Editor()));
      final state = tester.state<EditorState>(find.byType(Editor));
      addTearDown(state.cancelAutosaveAndMarkSaved);
      await tester.pump();

      final renderBox = state.coreInfo.pages[0].renderBox!;
      void drawPath(List<Offset> points) {
        Offset global(Offset local) => renderBox.localToGlobal(local);
        state.dragPageIndex = 0;
        state.onDrawStart(ScaleStartDetails(focalPoint: global(points.first)));
        for (final point in points.skip(1)) {
          state.onDrawUpdate(ScaleUpdateDetails(focalPoint: global(point)));
        }
        state.onDrawEnd(ScaleEndDetails());
      }

      state.currentTool = Pen.currentPen;
      drawPath([for (var x = 100.0; x <= 300; x += 10) Offset(x, 100)]);
      final strokes = state.coreInfo.pages[0].strokes;
      expect(strokes, hasLength(1));
      final original = strokes.single;

      state.currentTool = Eraser();
      drawPath(const [Offset(200, 80), Offset(200, 100), Offset(200, 120)]);
      expect(strokes, hasLength(2));

      state.undo();
      expect(strokes, [original]);

      state.redo();
      expect(strokes, hasLength(2));
      expect(strokes, isNot(contains(original)));
    });
  });
}
