import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mischie/features/timeline/domain/timeline_source.dart';
import 'package:mischie/core/emoji/emoji_providers.dart';
import 'package:mischie/features/auth/domain/auth_notifier.dart';

final pinnedTimelinesProvider =
    AsyncNotifierProvider<PinnedTimelines, List<String>>(PinnedTimelines.new);

/// ホームの上のタブに固定したタイムライン。
///
/// サービスを問わず扱えるよう、[TimelineSource.storageKey] を並び順のまま
/// アカウントごとに端末へ保存する。
class PinnedTimelines extends AsyncNotifier<List<String>> {
  static const _prefKey = 'pinned_timelines';

  String? _accountId;

  @override
  Future<List<String>> build() async {
    _accountId = ref.watch(currentAccountIdProvider);
    final accountId = _accountId;
    if (accountId == null) return const [];
    final all = await ref
        .read(prefsStoreProvider)
        .read<Map<String, dynamic>>(_prefKey);
    final keys = all?[accountId];
    return keys is List ? keys.whereType<String>().toList() : const [];
  }

  bool isPinned(String key) => state.value?.contains(key) ?? false;

  Future<void> pin(String key) async {
    final current = await future;
    if (current.contains(key)) return;
    await _save([...current, key]);
  }

  Future<void> unpin(String key) async {
    final current = await future;
    if (!current.contains(key)) return;
    await _save([
      for (final k in current)
        if (k != key) k,
    ]);
  }

  Future<void> toggle(String key) => isPinned(key) ? unpin(key) : pin(key);

  Future<void> _save(List<String> keys) async {
    state = AsyncValue.data(keys);
    final accountId = _accountId;
    if (accountId == null) return;
    final prefs = ref.read(prefsStoreProvider);
    final all = {...?await prefs.read<Map<String, dynamic>>(_prefKey)};
    all[accountId] = keys;
    await prefs.write(_prefKey, all);
  }
}
