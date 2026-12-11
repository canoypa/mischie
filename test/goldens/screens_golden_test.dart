@Tags(['golden'])
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import '../support/fake_emoji_images.dart';
import '../support/golden_support.dart';
import 'package:mischie/core/emoji/emoji_providers.dart';
import 'package:mischie/core/emoji/emoji_repository.dart';
import 'package:mischie/features/channel/domain/channel.dart';
import 'package:mischie/features/channel/domain/channel_notifier.dart';
import 'package:mischie/features/channel/presentation/channel_list.dart';
import 'package:mischie/features/compose/data/draft_store.dart';
import 'package:mischie/features/compose/domain/draft_notifier.dart';
import 'package:mischie/features/compose/presentation/compose_screen.dart';
import 'package:mischie/features/timeline/presentation/reaction_picker.dart';

class _EmptyDraftStore implements DraftStore {
  @override
  Future<List<Draft>> load() async => const [];
  @override
  Future<List<Draft>> put(Draft draft) async => const [];
  @override
  Future<List<Draft>> remove(String id) async => const [];
}

class _EmptyReactionHistory extends ReactionHistory {
  @override
  Future<List<String>> build() async => const [];
}

final _fakeEmojiCatalog = EmojiCatalog(
  urls: {for (final name in fakeEmojis.keys) name: fakeEmojiUrl(name)},
  categories: const {},
);

/// 並び順を見るための絵文字。数字で始まる長い名前など、名前順だと先に来てしまうものを混ぜる。
const _rankingEmojis = {
  '0ji_oshirase': (Color(0xFF3F8EFC), 4.0, '0時をお知らせ'),
  '100wari': (Color(0xFF202020), 2.0, '100割'),
  '10ren': (Color(0xFFE5484D), 3.0, '10連'),
  '1play': (Color(0xFF6E6E6E), 2.0, '1PLAY'),
  '200iro_annen': (Color(0xFFB65CE0), 3.0, '200色'),
  'a': (Color(0xFF3F8EFC), 1.0, 'a'),
  'a_exclaim': (Color(0xFFE5484D), 1.0, 'ア!'),
  'aho': (Color(0xFFF5B700), 1.0, 'あほ'),
  'akan': (Color(0xFF30A46C), 1.5, 'あかん'),
  'arigatou': (Color(0xFFF76B15), 2.5, 'ありがとう'),
  'blobcat_angry': (Color(0xFFE5484D), 1.0, '怒'),
  'kawaii': (Color(0xFFE93D82), 1.0, 'かわ'),
  'nya': (Color(0xFFF5B700), 1.0, 'にゃ'),
};

final _rankingEmojiCatalog = EmojiCatalog(
  urls: {for (final name in _rankingEmojis.keys) name: fakeEmojiUrl(name)},
  categories: const {},
  aliases: const {
    'a_exclaim': ['a', 'あ'],
    'arigatou': ['thanks', '感謝'],
  },
);

Channel _channel(
  String name, {
  String? description,
  bool isFollowing = false,
}) => Channel(
  id: name,
  name: name,
  description: description,
  usersCount: 100,
  notesCount: 1000,
  isFollowing: isFollowing,
);

void main() {
  setUpAll(loadGoldenFonts);

  testWidgets('投稿画面', (tester) async {
    await pumpGolden(
      tester,
      const ComposeScreen(),
      overrides: [draftStoreProvider.overrideWithValue(_EmptyDraftStore())],
    );
    await tester.pump();

    await expectLater(
      find.byType(ComposeScreen),
      matchesGoldenFile('compose_screen.png'),
    );
  });

  testWidgets('投稿画面（投票つき）', (tester) async {
    await pumpGolden(
      tester,
      const ComposeScreen(),
      overrides: [draftStoreProvider.overrideWithValue(_EmptyDraftStore())],
    );
    await tester.pump();

    await tester.tap(find.byIcon(Icons.poll_outlined).first);
    await tester.pump();

    await expectLater(
      find.byType(ComposeScreen),
      matchesGoldenFile('compose_poll.png'),
    );
  });

  testWidgets('入力補完', (tester) async {
    await pumpGolden(
      tester,
      const ComposeScreen(),
      overrides: [draftStoreProvider.overrideWithValue(_EmptyDraftStore())],
    );
    await tester.pump();

    // 絵文字候補はテスト環境で画像を読めないので、候補欄は MFM の装飾で確かめる。
    await tester.enterText(find.byType(TextField).last, r'すごい $[j');
    await tester.pump();

    await expectLater(
      find.byType(ComposeScreen),
      matchesGoldenFile('compose_completion.png'),
    );
  });

  testWidgets('絵文字の入力補完', (tester) async {
    await useFakeEmojiImages(tester);
    await pumpGolden(
      tester,
      const ComposeScreen(),
      overrides: [
        draftStoreProvider.overrideWithValue(_EmptyDraftStore()),
        emojiCatalogProvider.overrideWith((ref) async => _fakeEmojiCatalog),
      ],
    );
    await tester.pump();

    await tester.enterText(find.byType(TextField).last, ':ohayo');
    await settleEmojiImages(tester);

    await expectLater(
      find.byType(ComposeScreen),
      matchesGoldenFile('compose_emoji_completion.png'),
    );
  });

  testWidgets('リアクションの絵文字検索', (tester) async {
    await useFakeEmojiImages(tester);
    await pumpGolden(
      tester,
      Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: TextButton(
              onPressed: () => showReactionPicker(context),
              child: const Text('open'),
            ),
          ),
        ),
      ),
      overrides: [
        emojiCatalogProvider.overrideWith((ref) async => _fakeEmojiCatalog),
        reactionHistoryProvider.overrideWith(_EmptyReactionHistory.new),
      ],
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'ohayo');
    await settleEmojiImages(tester);

    await expectLater(
      find.byType(BottomSheet),
      matchesGoldenFile('reaction_picker_search.png'),
    );
  });

  testWidgets('リアクションの絵文字検索の並び順', (tester) async {
    await useFakeEmojiImages(tester, _rankingEmojis);
    await pumpGolden(
      tester,
      Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: TextButton(
              onPressed: () => showReactionPicker(context),
              child: const Text('open'),
            ),
          ),
        ),
      ),
      overrides: [
        emojiCatalogProvider.overrideWith((ref) async => _rankingEmojiCatalog),
        reactionHistoryProvider.overrideWith(_EmptyReactionHistory.new),
      ],
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'a');
    await settleEmojiImages(tester);

    await expectLater(
      find.byType(BottomSheet),
      matchesGoldenFile('reaction_picker_search_ranking.png'),
    );
  });

  testWidgets('チャンネル一覧', (tester) async {
    await pumpGolden(
      tester,
      const Scaffold(body: ChannelResults(query: '')),
      overrides: [
        followedChannelsProvider.overrideWith(
          (ref) async => [_channel('写真部', isFollowing: true)],
        ),
        featuredChannelsProvider.overrideWith(
          (ref) async => [
            _channel('お絵かき', description: '絵を描く人の集まり'),
            _channel('ゲーム'),
          ],
        ),
      ],
    );
    await tester.pump();

    await expectLater(
      find.byType(ChannelResults),
      matchesGoldenFile('channel_list.png'),
    );
  });
}
