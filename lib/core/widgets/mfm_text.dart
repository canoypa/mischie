// mfm パッケージは旧 Material ライブラリの Theme を読むため、橋渡しに使う。
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mfm/mfm.dart';
import 'package:mfm_parser/mfm_parser.dart';
import 'package:mischie/core/navigation/link_handler.dart';
import 'package:mischie/core/widgets/custom_emoji_image.dart';
import 'package:mischie/features/search/presentation/hashtag_screen.dart';

class MfmText extends ConsumerStatefulWidget {
  const MfmText(
    this.text, {
    super.key,
    this.emojis = const {},
    this.style,
    this.maxLines,
    this.overflow,
    this.host,
  });

  final String text;
  final Map<String, String> emojis;
  final TextStyle? style;

  /// 本文を書いた人のサーバー（ローカルなら null）。ホストの無い `@name` は
  /// そのサーバーのユーザーを指すので、ログイン中のサーバーと取り違えない。
  final String? host;

  final int? maxLines;
  final TextOverflow? overflow;

  @override
  ConsumerState<MfmText> createState() => _MfmTextState();
}

class _MfmTextState extends ConsumerState<MfmText> {
  late EmojiBuilder _emojiBuilder;
  late LinkTapCallback _linkTap;
  late HashtagCallback _hashtagTap;
  late MentionTapCallBack _mentionTap;
  late List<MfmNode> _parsed;

  @override
  void initState() {
    super.initState();
    _parsed = const MfmParser().parse(widget.text);
    _linkTap = (url) => openLink(context, ref, url);
    _hashtagTap = (tag) => openHashtag(context, tag);
    _mentionTap = (userName, host, acct) => openUserByAcct(
      context,
      ref,
      username: userName,
      host: host ?? widget.host,
    );
    _emojiBuilder = _buildEmojiBuilder(widget.emojis);
  }

  @override
  void didUpdateWidget(MfmText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      _parsed = const MfmParser().parse(widget.text);
    }
    if (!identical(oldWidget.emojis, widget.emojis)) {
      _emojiBuilder = _buildEmojiBuilder(widget.emojis);
    }
  }

  EmojiBuilder _buildEmojiBuilder(Map<String, String> emojis) {
    return (context, emojiName, emojiStyle) {
      final url = emojis[emojiName];
      if (url == null) {
        return Text(':$emojiName:', style: emojiStyle);
      }
      // これ以上大きくすると、名前や本文が読み取りにくくなる。
      final fontSize = (emojiStyle?.fontSize ?? 14.0) * 1.25;
      return CustomEmojiImage(
        url: url,
        size: fontSize,
        fit: BoxFit.contain,
        errorFallback: Text(':$emojiName:', style: emojiStyle),
      );
    };
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final linkColor = colorScheme.primary;
    final mfm = Mfm(
      mfmNode: _parsed,
      style: widget.style,
      maxLines: widget.maxLines,
      overflow: widget.overflow,
      isUseAnimation: false,
      linkStyle: TextStyle(
        color: linkColor,
        decoration: TextDecoration.underline,
      ),
      hashtagStyle: TextStyle(color: linkColor),
      // メンションにはウィジェットを差し込めないため、背景色で押せることを示す。
      mentionStyle: TextStyle(
        color: colorScheme.onPrimaryContainer,
        backgroundColor: colorScheme.primaryContainer,
        fontWeight: FontWeight.w600,
      ),
      emojiBuilder: _emojiBuilder,
      linkTap: _linkTap,
      hashtagTap: _hashtagTap,
      mentionTap: _mentionTap,
    );
    // mfm は旧ライブラリの Theme.of で本文の色を決める。アプリのテーマは
    // material_ui 側にしかないので、渡さないと常に既定の明るいテーマの黒文字になり、
    // ダークテーマでは読めなくなる。
    return legacy.Theme(
      data: _legacyThemes[colorScheme] ??= _legacyTheme(colorScheme),
      child: mfm,
    );
  }
}

/// ThemeData の生成は重いので、ノートごとに作らず配色ごとに使い回す。
final _legacyThemes = Expando<legacy.ThemeData>();

legacy.ThemeData _legacyTheme(ColorScheme c) => legacy.ThemeData(
  useMaterial3: true,
  colorScheme: legacy.ColorScheme(
    brightness: c.brightness,
    primary: c.primary,
    onPrimary: c.onPrimary,
    primaryContainer: c.primaryContainer,
    onPrimaryContainer: c.onPrimaryContainer,
    secondary: c.secondary,
    onSecondary: c.onSecondary,
    secondaryContainer: c.secondaryContainer,
    onSecondaryContainer: c.onSecondaryContainer,
    tertiary: c.tertiary,
    onTertiary: c.onTertiary,
    error: c.error,
    onError: c.onError,
    surface: c.surface,
    onSurface: c.onSurface,
    onSurfaceVariant: c.onSurfaceVariant,
    outline: c.outline,
    outlineVariant: c.outlineVariant,
  ),
);
