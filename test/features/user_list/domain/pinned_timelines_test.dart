import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mischie/core/emoji/emoji_providers.dart';
import 'package:mischie/core/storage/prefs_store.dart';
import 'package:mischie/features/auth/domain/auth_notifier.dart';
import 'package:mischie/features/user_list/domain/pinned_timelines.dart';

class _MemoryPrefsStore implements PrefsStore {
  final values = <String, Object?>{};

  @override
  Future<T?> read<T>(String key) async => values[key] as T?;

  @override
  Future<void> write(String key, Object? value) async => values[key] = value;
}

void main() {
  ProviderContainer containerFor(_MemoryPrefsStore prefs, String accountId) {
    final container = ProviderContainer(
      overrides: [
        prefsStoreProvider.overrideWithValue(prefs),
        currentAccountIdProvider.overrideWithValue(accountId),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('固定した順に保存し、アカウントごとに分けて読み出す', () async {
    final prefs = _MemoryPrefsStore();

    final a = containerFor(prefs, 'a');
    await a.read(pinnedTimelinesProvider.future);
    final notifier = a.read(pinnedTimelinesProvider.notifier);
    await notifier.pin('list:2');
    await notifier.pin('list:1');
    await notifier.pin('list:2');
    expect(a.read(pinnedTimelinesProvider).value, ['list:2', 'list:1']);

    final b = containerFor(prefs, 'b');
    expect(await b.read(pinnedTimelinesProvider.future), isEmpty);

    final reopened = containerFor(prefs, 'a');
    expect(await reopened.read(pinnedTimelinesProvider.future), [
      'list:2',
      'list:1',
    ]);
  });

  test('外すと保存からも消える', () async {
    final prefs = _MemoryPrefsStore();
    final container = containerFor(prefs, 'a');
    final notifier = container.read(pinnedTimelinesProvider.notifier);
    await notifier.toggle('list:1');
    await notifier.toggle('list:1');
    expect(container.read(pinnedTimelinesProvider).value, isEmpty);
    expect(prefs.values['pinned_timelines'], {'a': <String>[]});
  });
}
