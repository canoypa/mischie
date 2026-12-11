import 'package:material_ui/material_ui.dart';
import 'package:mischie/core/widgets/custom_emoji_image.dart';

/// `:name:` 形式のカスタム絵文字。
final _emojiPattern = RegExp(r':([\w+\-]+(?:@[\w.\-]+)?):');

/// 表示名のような、文字とカスタム絵文字だけの 1 行用テキスト。
///
/// MfmText は本文を WidgetSpan に包んで描くため、行のベースラインが文字と
/// ずれる。名前とハンドルを横に並べる行では、普通の [Text.rich] で描いて
/// ベースラインを文字に合わせる。
///
/// 絵文字の表は名前 → URL の対応だけを受け取り、サービスに依存しない。
class EmojiText extends StatelessWidget {
  const EmojiText(
    this.text, {
    super.key,
    this.emojis = const {},
    this.style,
    this.maxLines = 1,
    this.overflow = TextOverflow.ellipsis,
    this.trailing = const [],
  });

  final String text;
  final Map<String, String> emojis;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;

  /// 名前のあとに続けるもの（ハンドルなど）。同じ 1 行に入れておくと、
  /// 長い名前でも余白を残さずに詰めて省略でき、ベースラインもそろう。
  final List<InlineSpan> trailing;

  @override
  Widget build(BuildContext context) {
    final effectiveStyle = DefaultTextStyle.of(context).style.merge(style);
    final emojiSize = (effectiveStyle.fontSize ?? 14) * 1.25;

    final spans = <InlineSpan>[];
    var last = 0;
    for (final match in _emojiPattern.allMatches(text)) {
      final name = match.group(1)!;
      final url = _lookup(name);
      if (url == null) continue;
      if (match.start > last) {
        spans.add(TextSpan(text: text.substring(last, match.start)));
      }
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: CustomEmojiImage(
            url: url,
            size: emojiSize,
            fit: BoxFit.contain,
            errorFallback: Text(match.group(0)!),
          ),
        ),
      );
      last = match.end;
    }
    if (last < text.length) spans.add(TextSpan(text: text.substring(last)));
    spans.addAll(trailing);

    return Text.rich(
      TextSpan(children: spans),
      style: style,
      maxLines: maxLines,
      overflow: overflow,
    );
  }

  String? _lookup(String name) {
    final url = emojis[name];
    if (url != null) return url;
    final at = name.indexOf('@');
    return at > 0 ? emojis[name.substring(0, at)] : null;
  }
}
