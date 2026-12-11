import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mischie/core/providers/core_providers.dart';
import 'package:mischie/features/user_list/data/user_list_repository.dart';
import 'package:mischie/features/user_list/domain/pinned_timelines.dart';
import 'package:mischie/features/user_list/domain/user_list.dart';
import 'package:mischie/features/timeline/domain/timeline_source.dart';

final userListRepositoryProvider = Provider<UserListRepository?>((ref) {
  final client = ref.watch(misskeyApiClientProvider);
  if (client == null) return null;
  return UserListRepository(client);
});

final userListsProvider =
    AsyncNotifierProvider<UserListsNotifier, List<UserList>>(
      UserListsNotifier.new,
    );

/// 自分のリスト。操作のたびに取り直さず、返ってきた内容で手元を書き換える。
class UserListsNotifier extends AsyncNotifier<List<UserList>> {
  UserListRepository get _repo => ref.read(userListRepositoryProvider)!;

  @override
  Future<List<UserList>> build() async {
    final repo = ref.watch(userListRepositoryProvider);
    if (repo == null) return const [];
    return repo.fetchLists();
  }

  List<UserList> get _lists => state.value ?? const [];

  Future<UserList> create(String name) async {
    final list = await _repo.create(name);
    state = AsyncValue.data([..._lists, list]);
    return list;
  }

  Future<void> rename(String listId, String name) async {
    await _repo.rename(listId, name);
    _update(listId, (list) => list.copyWith(name: name));
  }

  Future<void> delete(String listId) async {
    await _repo.delete(listId);
    state = AsyncValue.data([
      for (final list in _lists)
        if (list.id != listId) list,
    ]);
    await ref
        .read(pinnedTimelinesProvider.notifier)
        .unpin(TimelineSource.list(id: listId, name: '').storageKey);
  }

  Future<void> addUser(String listId, String userId) async {
    await _repo.addUser(listId, userId);
    _update(
      listId,
      (list) => list.userIds.contains(userId)
          ? list
          : list.copyWith(userIds: [...list.userIds, userId]),
    );
  }

  Future<void> removeUser(String listId, String userId) async {
    await _repo.removeUser(listId, userId);
    _update(
      listId,
      (list) => list.copyWith(
        userIds: [
          for (final id in list.userIds)
            if (id != userId) id,
        ],
      ),
    );
  }

  void _update(String listId, UserList Function(UserList) change) {
    state = AsyncValue.data([
      for (final list in _lists) list.id == listId ? change(list) : list,
    ]);
  }
}
