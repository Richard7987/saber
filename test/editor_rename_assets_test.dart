import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saber/components/canvas/pencil_shader.dart';
import 'package:saber/components/canvas/save_indicator.dart';
import 'package:saber/data/file_manager/file_manager.dart';
import 'package:saber/data/flavor_config.dart';
import 'package:saber/data/tools/pen.dart';
import 'package:saber/pages/editor/editor.dart';

import 'utils/test_mock_channel_handlers.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    setupMockPathProvider();
    setupMockPrinting();
    setupMockWindowManager();
    FlavorConfig.setup();
    await Future.wait([FileManager.init(), PencilShader.init()]);
  });

  testWidgets('Renaming an open note keeps its images', (tester) async {
    const example = 'test/sbn_examples/v19_separate_assets.sbn2';
    await tester.runAsync(() async {
      for (final suffix in ['', '.0']) {
        await FileManager.writeFile(
          '/rename_test${Editor.extension}$suffix',
          await File('$example$suffix').readAsBytes(),
          awaitWrite: true,
        );
      }
    });

    await tester.pumpWidget(MaterialApp(home: Editor(path: '/rename_test')));
    final state = tester.state<EditorState>(find.byType(Editor));
    addTearDown(state.cancelAutosaveAndMarkSaved);
    for (var i = 0; i < 50 && state.coreInfo.filePath.isEmpty; i++) {
      await tester.runAsync(
        () => Future.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
    final imageCount = state.coreInfo.pages.fold(
      0,
      (count, page) => count + page.images.length,
    );
    expect(imageCount, greaterThan(0));

    Future<void> drawAndSave() async {
      state.currentTool = Pen.currentPen;
      final renderBox = state.coreInfo.pages[0].renderBox!;
      state.dragPageIndex = 0;
      state.onDrawStart(
        ScaleStartDetails(focalPoint: renderBox.localToGlobal(Offset.zero)),
      );
      state.onDrawUpdate(
        ScaleUpdateDetails(
          focalPoint: renderBox.localToGlobal(const Offset(20, 20)),
        ),
      );
      state.onDrawEnd(ScaleEndDetails());
      await tester.runAsync(state.saveToFile);
      await tester.pump();
      expect(state.savingState.value, SavingState.saved);
    }

    state.filenameTextEditingController.text = 'renamed';
    await drawAndSave();
    expect(state.coreInfo.filePath, '/renamed');

    await drawAndSave();

    bool exists(String path) => FileManager.getFile(path).existsSync();
    expect(exists('/renamed${Editor.extension}'), isTrue);
    expect(exists('/renamed${Editor.extension}.0'), isTrue);
    expect(exists('/rename_test${Editor.extension}'), isFalse);

    // The open images still use the old asset until the editor closes
    expect(exists('/rename_test${Editor.extension}.0'), isTrue);
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() => Future.delayed(const Duration(seconds: 1)));
    expect(exists('/rename_test${Editor.extension}.0'), isFalse);
    expect(exists('/renamed${Editor.extension}.0'), isTrue);
    await tester.pump(const Duration(seconds: 10));
  });
}
