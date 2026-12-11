@Tags(['golden'])
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mischie/core/widgets/decorated_avatar.dart';

/// 一覧・通知・プロフィールで使う大きさと、アイコンの色の明暗をそろえて並べる。
Widget _row(Brightness brightness) => Theme(
  data: ThemeData(
    useMaterial3: true,
    colorSchemeSeed: const Color(0xFFA8E800),
    brightness: brightness,
  ),
  child: Builder(
    builder: (context) => ColoredBox(
      color: Theme.of(context).colorScheme.surface,
      child: const Padding(
        padding: EdgeInsets.all(12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 16,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            DecoratedAvatar(avatarUrl: null, size: 20, isCat: true),
            DecoratedAvatar(avatarUrl: null, size: 48, isCat: true),
            // 明るい色と暗い色のアイコン（blurhash の平均色）
            DecoratedAvatar(
              avatarUrl: null,
              size: 48,
              isCat: true,
              avatarBlurhash: 'LCRp8-t7~q_3%M%MM{M{~qxuD%IU',
            ),
            DecoratedAvatar(
              avatarUrl: null,
              size: 48,
              isCat: true,
              avatarBlurhash: 'L03[%0IU00~q00xu00Rj00%M00of',
            ),
            DecoratedAvatar(avatarUrl: null, size: 96, isCat: true),
          ],
        ),
      ),
    ),
  ),
);

void main() {
  testWidgets('猫耳がアイコンの後ろから生える', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [_row(Brightness.light), _row(Brightness.dark)],
            ),
          ),
        ),
      ),
    );

    await expectLater(
      find.byType(Column).first,
      matchesGoldenFile('goldens/cat_ears.png'),
    );
  });
}
