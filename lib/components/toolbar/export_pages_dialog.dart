import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saber/components/theming/adaptive_alert_dialog.dart';
import 'package:saber/components/theming/adaptive_icon.dart';
import 'package:saber/components/theming/adaptive_text_field.dart';
import 'package:saber/data/editor/page_range.dart';
import 'package:saber/i18n/strings.g.dart';

/// Asks which pages to export.
/// Pops with the chosen page indices, or null if cancelled.
class ExportPagesDialog extends StatefulWidget {
  const new({super.key, required this.pageCount});

  final int pageCount;

  @override
  State<ExportPagesDialog> createState() => _ExportPagesDialogState();
}

class _ExportPagesDialogState extends State<ExportPagesDialog> {
  final _formKey = GlobalKey<FormState>();
  final _controller = TextEditingController();

  String? _validate(String? input) {
    final pages = parsePageRange(input ?? '', pageCount: widget.pageCount);
    if (pages == null) return t.editor.exportPages.invalid(n: widget.pageCount);
    return null;
  }

  void _export() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context)
        .pop(parsePageRange(_controller.text, pageCount: widget.pageCount));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AdaptiveAlertDialog(
      title: Text(t.editor.exportPages.title),
      content: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: AdaptiveTextField(
          controller: _controller,
          keyboardType: TextInputType.text,
          textInputAction: TextInputAction.done,
          focusOrder: const NumericFocusOrder(1),
          placeholder: t.editor.exportPages.hint,
          prefixIcon: const AdaptiveIcon(
            icon: Icons.auto_stories,
            cupertinoIcon: CupertinoIcons.book,
          ),
          validator: _validate,
        ),
      ),
      actions: [
        CupertinoDialogAction(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.common.cancel),
        ),
        CupertinoDialogAction(
          onPressed: _export,
          child: Text(t.editor.exportPages.export),
        ),
      ],
    );
  }
}
