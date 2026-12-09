import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mischie/core/widgets/confirm_dialog.dart';
import 'package:mischie/features/timeline/domain/timeline_notifier.dart';
import 'package:mischie/features/timeline/domain/timeline_source.dart';
import 'package:mischie/features/timeline/presentation/paged_note_list.dart';
import 'package:mischie/features/user_list/domain/user_list.dart';
import 'package:mischie/features/user_list/domain/user_lists_notifier.dart';
import 'package:mischie/features/user_list/presentation/list_name_dialog.dart';
import 'package:mischie/features/user_list/presentation/user_list_members_screen.dart';
import 'package:mischie/features/user_list/presentation/user_lists_screen.dart';

/// リストのタイムライン。名前の変更や削除もここから行う。
class UserListScreen extends ConsumerWidget {
  const UserListScreen({super.key, required this.listId});

  final String listId;

  Future<void> _select(
    BuildContext context,
    WidgetRef ref,
    UserList list,
    String value,
  ) async {
    final notifier = ref.read(userListsProvider.notifier);
    try {
      switch (value) {
        case 'members':
          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => UserListMembersScreen(listId: listId),
            ),
          );
        case 'rename':
          final name = await showListNameDialog(
            context,
            title: '名前を変更',
            initialName: list.name,
          );
          if (name != null) await notifier.rename(listId, name);
        case 'delete':
          final ok = await showConfirmDialog(
            context,
            title: 'リストを削除',
            message: '「${list.name}」を削除します。元に戻せません。',
            action: '削除',
          );
          if (!ok) return;
          await notifier.delete(listId);
          if (context.mounted) Navigator.of(context).pop();
      }
    } catch (e) {
      if (context.mounted) showListError(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(
      userListsProvider.select(
        (lists) => lists.value?.where((l) => l.id == listId).firstOrNull,
      ),
    );
    final repo = ref.watch(timelineRepositoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(list?.name ?? 'リスト'),
        actions: [
          if (list != null) ...[
            PinTabButton(source: listSource(list)),
            PopupMenuButton<String>(
              onSelected: (value) => _select(context, ref, list, value),
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: 'members',
                  child: ListTile(
                    leading: Icon(Icons.group_outlined),
                    title: Text('メンバー'),
                  ),
                ),
                PopupMenuItem(
                  value: 'rename',
                  child: ListTile(
                    leading: Icon(Icons.edit_outlined),
                    title: Text('名前を変更'),
                  ),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: ListTile(
                    leading: Icon(Icons.delete_outline),
                    title: Text('削除'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
      body: repo == null
          ? const SizedBox.shrink()
          : PagedNoteList(
              fetch: notePages(
                ({untilId}) => repo.fetchTimeline(
                  TimelineSource.list(id: listId, name: list?.name ?? ''),
                  untilId: untilId,
                ),
              ),
              emptyText: 'ノートがありません',
            ),
    );
  }
}
