import 'package:material_ui/material_ui.dart';
import 'package:mischie/core/error/error_handler.dart';

/// 空のままでは確定できない。キャンセルは null。
Future<String?> showListNameDialog(
  BuildContext context, {
  required String title,
  String initialName = '',
}) {
  return showDialog<String>(
    context: context,
    builder: (context) =>
        _ListNameDialog(title: title, initialName: initialName),
  );
}

void showListError(BuildContext context, Object error) {
  ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(resolveErrorMessage(error))));
}

class _ListNameDialog extends StatefulWidget {
  const _ListNameDialog({required this.title, required this.initialName});

  final String title;
  final String initialName;

  @override
  State<_ListNameDialog> createState() => _ListNameDialogState();
}

class _ListNameDialogState extends State<_ListNameDialog> {
  late final _controller = TextEditingController(text: widget.initialName);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _controller.text.trim();
    if (name.isEmpty) return;
    Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        // Misskey のリスト名の上限
        maxLength: 100,
        decoration: const InputDecoration(labelText: '名前'),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('キャンセル'),
        ),
        ListenableBuilder(
          listenable: _controller,
          builder: (context, _) => FilledButton(
            onPressed: _controller.text.trim().isEmpty ? null : _submit,
            child: const Text('保存'),
          ),
        ),
      ],
    );
  }
}
