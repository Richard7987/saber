import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saber/components/toolbar/export_pages_dialog.dart';
import 'package:saber/data/editor/page_range.dart';

void main() {
  group('parsePageRange', () {
    List<int>? parse(String input) => parsePageRange(input, pageCount: 10);

    test('empty means all pages', () {
      expect(parse(''), List.generate(10, (i) => i));
      expect(parse('  '), List.generate(10, (i) => i));
    });

    test('single pages and ranges', () {
      expect(parse('1'), [0]);
      expect(parse('1, 4-6, 9'), [0, 3, 4, 5, 8]);
      expect(parse('7-9,2'), [1, 6, 7, 8]);
      expect(parse('3 – 4'), [2, 3]);
    });

    test('duplicates are removed', () {
      expect(parse('2, 1-3, 2'), [0, 1, 2]);
    });

    test('invalid input', () {
      expect(parse('0'), isNull);
      expect(parse('11'), isNull);
      expect(parse('5-3'), isNull);
      expect(parse('1-2-3'), isNull);
      expect(parse('a'), isNull);
      expect(parse('1,,2'), isNull);
    });
  });

  testWidgets('ExportPagesDialog returns the chosen pages', (tester) async {
    List<int>? result;
    var closed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await showDialog<List<int>>(
                context: context,
                builder: (context) => const ExportPagesDialog(pageCount: 5),
              );
              closed = true;
            },
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), '9');
    await tester.tap(find.text('Export'));
    await tester.pumpAndSettle();
    expect(closed, isFalse, reason: 'Page 9 does not exist');

    await tester.enterText(find.byType(TextFormField), '2, 4-5');
    await tester.tap(find.text('Export'));
    await tester.pumpAndSettle();
    expect(closed, isTrue);
    expect(result, [1, 3, 4]);
  });
}
