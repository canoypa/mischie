import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mischie/core/widgets/mfm_text.dart';

/// [text] を含む一番内側の文字列に、親から引き継いだ分も含めて付く色。
Color? _colorOf(WidgetTester tester, String text) {
  final richText = tester
      .widgetList<RichText>(find.byType(RichText))
      .lastWhere((w) => w.text.toPlainText().contains(text));
  Color? found;
  void visit(InlineSpan span, Color? inherited) {
    final color = span.style?.color ?? inherited;
    if (span is TextSpan) {
      if (span.text?.contains(text) ?? false) found = color;
      for (final child in span.children ?? const <InlineSpan>[]) {
        visit(child, color);
      }
    }
  }

  visit(richText.text, null);
  return found;
}

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('本文はテーマの onSurface で描く / ${brightness.name}', (tester) async {
      final theme = ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFFA8E800),
        brightness: brightness,
      );
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: theme,
            home: const Scaffold(body: MfmText('ノートの本文')),
          ),
        ),
      );

      expect(_colorOf(tester, 'ノートの本文'), theme.colorScheme.onSurface);
    });
  }
}
