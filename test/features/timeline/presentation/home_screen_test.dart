import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mischie/core/emoji/emoji_providers.dart';
import 'package:mischie/core/providers/core_providers.dart';
import 'package:mischie/core/storage/prefs_store.dart';
import 'package:mischie/features/timeline/domain/timeline_kind.dart';
import 'package:mischie/features/timeline/domain/timeline_notifier.dart';
import 'package:mischie/features/timeline/domain/timeline_source.dart';
import 'package:mischie/features/timeline/presentation/home_screen.dart';
import 'package:mischie/features/user_list/domain/pinned_timelines.dart';
import 'package:mischie/features/user_list/domain/user_list.dart';
import 'package:mischie/features/user_list/domain/user_lists_notifier.dart';

import '../../../support/golden_support.dart';

class _MemoryPrefsStore implements PrefsStore {
  final values = <String, Object?>{};

  @override
  Future<T?> read<T>(String key) async => values[key] as T?;

  @override
  Future<void> write(String key, Object? value) async => values[key] = value;
}

class _FakeLists extends UserListsNotifier {
  _FakeLists(this.lists);

  final List<UserList> lists;

  @override
  Future<List<UserList>> build() async => lists;
}

class _FakePinned extends PinnedTimelines {
  _FakePinned(this.keys);

  final List<String> keys;

  @override
  Future<List<String>> build() async => keys;

  @override
  Future<void> pin(String key) async => state = AsyncValue.data([...keys, key]);
}

void main() {
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('receive_sharing_intent/messages'),
          (_) async => null,
        );
  });

  testWidgets('固定したリストだけがタブに並び、選ぶとタイムラインが切り替わる', (tester) async {
    final prefs = _MemoryPrefsStore();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          accountStoreProvider.overrideWithValue(FakeAccountStore()),
          prefsStoreProvider.overrideWithValue(prefs),
          userListsProvider.overrideWith(
            () => _FakeLists(const [
              UserList(id: 'list1', name: '友達'),
              UserList(id: 'list2', name: '仕事'),
            ]),
          ),
          pinnedTimelinesProvider.overrideWith(
            () => _FakePinned(['list:list1']),
          ),
        ],
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final tab = find.widgetWithText(Tab, '友達');
    expect(tab, findsOneWidget);
    expect(find.widgetWithText(Tab, '仕事'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.tap(tab);
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(HomeScreen)),
    );
    expect(
      container.read(selectedTimelineProvider),
      const TimelineSource.list(id: 'list1', name: '友達'),
    );
    expect(prefs.values['selected_timeline'], 'list:list1');
  });

  testWidgets('左右にスワイプするとタブが切り替わる', (tester) async {
    final prefs = _MemoryPrefsStore();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          accountStoreProvider.overrideWithValue(FakeAccountStore()),
          prefsStoreProvider.overrideWithValue(prefs),
          userListsProvider.overrideWith(() => _FakeLists(const [])),
          pinnedTimelinesProvider.overrideWith(() => _FakePinned(const [])),
        ],
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(HomeScreen)),
    );

    await tester.fling(find.byType(TabBarView), const Offset(-400, 0), 1000);
    await tester.pumpAndSettle();
    expect(
      container.read(selectedTimelineProvider),
      const TimelineSource.builtin(TimelineKind.local),
    );
    expect(prefs.values['selected_timeline'], 'kind:local');

    await tester.fling(find.byType(TabBarView), const Offset(400, 0), 1000);
    await tester.pumpAndSettle();
    expect(
      container.read(selectedTimelineProvider),
      const TimelineSource.builtin(TimelineKind.home),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('リスト画面で固定するとタブに加わる', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          accountStoreProvider.overrideWithValue(FakeAccountStore()),
          prefsStoreProvider.overrideWithValue(_MemoryPrefsStore()),
          userListsProvider.overrideWith(
            () => _FakeLists(const [UserList(id: 'list2', name: '仕事')]),
          ),
          pinnedTimelinesProvider.overrideWith(() => _FakePinned(const [])),
        ],
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.widgetWithText(Tab, '仕事'), findsNothing);

    await tester.tap(find.byTooltip('リスト'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('タブに固定'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('タブから外す'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.widgetWithText(Tab, '仕事'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
