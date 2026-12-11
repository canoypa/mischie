import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mischie/core/error/error_handler.dart';
import 'package:mischie/features/user_list/domain/user_lists_notifier.dart';
import 'package:mischie/features/user_list/presentation/list_name_dialog.dart';

/// ユーザーをどのリストに入れるかを選ぶ。チェックした時点で反映する。
Future<void> showListMembershipSheet(BuildContext context, String userId) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => _ListMembershipSheet(userId: userId),
    );

class _ListMembershipSheet extends ConsumerStatefulWidget {
  const _ListMembershipSheet({required this.userId});

  final String userId;

  @override
  ConsumerState<_ListMembershipSheet> createState() =>
      _ListMembershipSheetState();
}

class _ListMembershipSheetState extends ConsumerState<_ListMembershipSheet> {
  /// 反映待ちのリスト。連打で二重に送らない。
  final Set<String> _busy = {};

  Future<void> _toggle(String listId, bool add) async {
    setState(() => _busy.add(listId));
    final notifier = ref.read(userListsProvider.notifier);
    try {
      if (add) {
        await notifier.addUser(listId, widget.userId);
      } else {
        await notifier.removeUser(listId, widget.userId);
      }
    } catch (e) {
      if (mounted) showListError(context, e);
    } finally {
      if (mounted) setState(() => _busy.remove(listId));
    }
  }

  Future<void> _create() async {
    final name = await showListNameDialog(context, title: 'リストを作成');
    if (name == null) return;
    try {
      final list = await ref.read(userListsProvider.notifier).create(name);
      await _toggle(list.id, true);
    } catch (e) {
      if (mounted) showListError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lists = ref.watch(userListsProvider);
    return SafeArea(
      child: lists.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (e, _) => Padding(
          padding: const EdgeInsets.all(24),
          child: Text('リストを読み込めませんでした\n${resolveErrorMessage(e)}'),
        ),
        data: (lists) => ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(
                'リストに追加',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            for (final list in lists)
              CheckboxListTile(
                value: list.userIds.contains(widget.userId),
                title: Text(list.name),
                onChanged: _busy.contains(list.id)
                    ? null
                    : (checked) => _toggle(list.id, checked ?? false),
              ),
            ListTile(
              leading: const Icon(Icons.add),
              title: const Text('新しいリスト'),
              onTap: _create,
            ),
          ],
        ),
      ),
    );
  }
}
