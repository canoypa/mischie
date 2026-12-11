import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mischie/core/providers/core_providers.dart';
import 'package:mischie/core/storage/account_store.dart';
import 'package:mischie/features/auth/domain/account.dart';
import 'package:timeago/timeago.dart' as timeago;

class FakeAccountStore implements AccountStore {
  FakeAccountStore({this.accounts = const []});

  final List<Account> accounts;

  @override
  Future<List<Account>> readAccounts() async => accounts;

  @override
  Future<String?> readActiveId() async =>
      accounts.isEmpty ? null : accounts.first.id;

  @override
  Future<void> writeAccounts(List<Account> accounts) async {}

  @override
  Future<void> writeActiveId(String? id) async {}

  @override
  Future<void> clear() async {}
}

/// 既定では文字もアイコンも箱で描かれ、見た目を確かめられない。
///
/// ゴールデンは CI (Ubuntu) で描いたものを正とする。日本語は Ubuntu の
/// fonts-noto-cjk パッケージの Noto Sans CJK を、絵文字は fonts-noto-color-emoji
/// を使う (dart_test.yaml 参照)。
Future<void> loadGoldenFonts() async {
  timeago.setLocaleMessages('ja', timeago.JaMessages());
  await _loadFont('Roboto', const [
    '$_notoCjkDir/NotoSansCJK-Regular.ttc',
    '$_notoCjkDir/NotoSansCJK-Bold.ttc',
  ]);
  // fonts-noto-color-emoji パッケージ。
  await _loadFont(_emojiFamily, const [
    '/usr/share/fonts/truetype/noto/NotoColorEmoji.ttf',
  ]);
  final flutterRoot = Platform.environment['FLUTTER_ROOT'];
  if (flutterRoot != null) {
    await _loadFont('MaterialIcons', [
      '$flutterRoot/bin/cache/artifacts/material_fonts/'
          'MaterialIcons-Regular.otf',
    ]);
  }
}

const _emojiFamily = 'Noto Color Emoji';
const _notoCjkDir = '/usr/share/fonts/opentype/noto';

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final path in paths) {
    final file = File(path);
    if (!await file.exists()) {
      throw StateError('ゴールデン用のフォントが無い: $path');
    }
    loader.addFont(file.readAsBytes().then((b) => ByteData.view(b.buffer)));
  }
  await loader.load();
}

/// 端末では OS が絵文字のフォントへ切り替えるが、テストでは指定しないと
/// 箱になる。リアクションの見た目を確かめられるようにする。
ThemeData _withEmojiFallback(ThemeData theme) => theme.copyWith(
  textTheme: theme.textTheme.apply(fontFamilyFallback: const [_emojiFamily]),
);

/// アプリと同じテーマで包んで描く。
///
/// overrides は型を書かずに受ける（Riverpod 3 の Override 型は公開されて
/// いないため）。
Future<void> pumpGolden(
  WidgetTester tester,
  Widget child, {
  List<dynamic> overrides = const [],
  Brightness brightness = Brightness.light,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        accountStoreProvider.overrideWithValue(FakeAccountStore()),
        ...overrides.cast(),
      ],
      child: MaterialApp(
        theme: _withEmojiFallback(
          ThemeData(
            useMaterial3: true,
            colorSchemeSeed: const Color(0xFFA8E800),
            brightness: brightness,
          ),
        ),
        home: child,
      ),
    ),
  );
  await tester.pump();
}
