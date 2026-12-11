@Tags(['golden'])
library;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mischie/core/emoji/emoji_providers.dart';
import 'package:mischie/core/storage/prefs_store.dart';
import 'package:mischie/features/timeline/presentation/home_screen.dart';
import 'package:mischie/features/user_list/domain/pinned_timelines.dart';
import 'package:mischie/features/user_list/domain/user_list.dart';
import 'package:mischie/features/user_list/domain/user_lists_notifier.dart';
import 'package:mischie/features/user_list/presentation/user_lists_screen.dart';

import '../support/golden_support.dart';

class _FakeLists extends UserListsNotifier {
  @override
  Future<List<UserList>> build() async => const [
    UserList(id: 'l1', name: '友達', userIds: ['a', 'b', 'c']),
    UserList(id: 'l2', name: '絵描きさん', userIds: ['d', 'e']),
    UserList(id: 'l3', name: 'ニュース', userIds: ['f']),
  ];
}

class _FakePinned extends PinnedTimelines {
  @override
  Future<List<String>> build() async => const ['list:l2'];
}

class _MemoryPrefsStore implements PrefsStore {
  @override
  Future<T?> read<T>(String key) async => null;

  @override
  Future<void> write(String key, Object? value) async {}
}

final _overrides = [
  userListsProvider.overrideWith(_FakeLists.new),
  pinnedTimelinesProvider.overrideWith(_FakePinned.new),
  prefsStoreProvider.overrideWithValue(_MemoryPrefsStore()),
];

void main() {
  setUpAll(loadGoldenFonts);

  testWidgets('リスト一覧', (tester) async {
    await pumpGolden(tester, const UserListsScreen(), overrides: _overrides);
    await tester.pump();

    await expectLater(
      find.byType(UserListsScreen),
      matchesGoldenFile('user_lists_screen.png'),
    );
  });

  testWidgets('固定したリストがホームのタブに並ぶ', (tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('receive_sharing_intent/messages'),
          (_) async => null,
        );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockStreamHandler(
          const EventChannel('receive_sharing_intent/events-media'),
          MockStreamHandler.inline(onListen: (_, _) {}),
        );
    await pumpGolden(tester, const HomeScreen(), overrides: _overrides);
    await tester.pump();
    await tester.pump();

    await expectLater(
      find.byType(HomeScreen),
      matchesGoldenFile('home_pinned_list_tab.png'),
    );
  });
}
