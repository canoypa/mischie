import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mischie/core/error/error_handler.dart';
import 'package:mischie/core/widgets/scrollable_message.dart';
import 'package:mischie/features/timeline/domain/timeline_source.dart';
import 'package:mischie/features/user_list/domain/pinned_timelines.dart';
import 'package:mischie/features/user_list/domain/user_list.dart';
import 'package:mischie/features/user_list/domain/user_lists_notifier.dart';
import 'package:mischie/features/user_list/presentation/list_name_dialog.dart';
import 'package:mischie/features/user_list/presentation/user_list_screen.dart';

TimelineSource listSource(UserList list) =>
    TimelineSource.list(id: list.id, name: list.name);

/// 自分のリストの一覧。ここからホームのタブに固定する。
class UserListsScreen extends ConsumerWidget {
  const UserListsScreen({super.key});

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final name = await showListNameDialog(context, title: 'リストを作成');
    if (name == null) return;
    try {
      await ref.read(userListsProvider.notifier).create(name);
    } catch (e) {
      if (context.mounted) showListError(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lists = ref.watch(userListsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('リスト')),
      floatingActionButton: FloatingActionButton(
        tooltip: 'リストを作成',
        onPressed: lists.hasValue ? () => _create(context, ref) : null,
        child: const Icon(Icons.add),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(userListsProvider.future),
        child: lists.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          // 古いサーバーや派生版ではリストが使えないことがある
          error: (e, _) => ScrollableMessage(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'リストを読み込めませんでした\n${resolveErrorMessage(e)}',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: () => ref.invalidate(userListsProvider),
                  child: const Text('再試行'),
                ),
              ],
            ),
          ),
          data: (lists) => lists.isEmpty
              ? const ScrollableMessage(
                  child: Text(
                    'リストがありません\n右下のボタンから作れます',
                    textAlign: TextAlign.center,
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.only(bottom: 88),
                  itemCount: lists.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) =>
                      UserListTile(list: lists[index]),
                ),
        ),
      ),
    );
  }
}

class UserListTile extends ConsumerWidget {
  const UserListTile({super.key, required this.list});

  final UserList list;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListTile(
      leading: const Icon(Icons.list_alt_outlined),
      title: Text(list.name),
      subtitle: Text('${list.userIds.length}人'),
      trailing: PinTabButton(source: listSource(list)),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => UserListScreen(listId: list.id)),
      ),
    );
  }
}

/// ホームのタブへの固定を切り替える。
class PinTabButton extends ConsumerWidget {
  const PinTabButton({super.key, required this.source});

  final TimelineSource source;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pinned =
        ref.watch(pinnedTimelinesProvider).value?.contains(source.storageKey) ??
        false;
    return IconButton(
      isSelected: pinned,
      icon: const Icon(Icons.push_pin_outlined),
      selectedIcon: const Icon(Icons.push_pin),
      tooltip: pinned ? 'タブから外す' : 'タブに固定',
      onPressed: () =>
          ref.read(pinnedTimelinesProvider.notifier).toggle(source.storageKey),
    );
  }
}
