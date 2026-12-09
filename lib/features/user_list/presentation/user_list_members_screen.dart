import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mischie/core/emoji/emoji_providers.dart';
import 'package:mischie/core/error/error_handler.dart';
import 'package:mischie/core/widgets/confirm_dialog.dart';
import 'package:mischie/core/widgets/decorated_avatar.dart';
import 'package:mischie/core/widgets/mfm_text.dart';
import 'package:mischie/core/widgets/scrollable_message.dart';
import 'package:mischie/features/profile/domain/user_detailed.dart';
import 'package:mischie/features/profile/presentation/user_profile_screen.dart';
import 'package:mischie/features/user_list/domain/user_lists_notifier.dart';
import 'package:mischie/features/user_list/presentation/list_name_dialog.dart';

/// メンバーの ID の並びで取り直す。外した人は手元で消すので、取り直さない。
final _membersProvider = FutureProvider.autoDispose
    .family<List<UserDetailed>, String>((ref, joinedIds) async {
      final repo = ref.watch(userListRepositoryProvider);
      if (repo == null || joinedIds.isEmpty) return const [];
      return repo.fetchUsers(joinedIds.split(','));
    });

class UserListMembersScreen extends ConsumerStatefulWidget {
  const UserListMembersScreen({super.key, required this.listId});

  final String listId;

  @override
  ConsumerState<UserListMembersScreen> createState() =>
      _UserListMembersScreenState();
}

class _UserListMembersScreenState extends ConsumerState<UserListMembersScreen> {
  /// 画面を開いたときのメンバー。外すたびに取り直すとちらつく。
  late final String _joinedIds =
      (ref
                  .read(userListsProvider)
                  .value
                  ?.where((l) => l.id == widget.listId)
                  .firstOrNull
                  ?.userIds ??
              const <String>[])
          .join(',');

  Future<void> _remove(UserDetailed user) async {
    final ok = await showConfirmDialog(
      context,
      title: 'リストから外す',
      message: '${user.name ?? user.username} をこのリストから外します。',
      action: '外す',
    );
    if (!ok) return;
    try {
      await ref
          .read(userListsProvider.notifier)
          .removeUser(widget.listId, user.id);
    } catch (e) {
      if (mounted) showListError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final members = ref.watch(_membersProvider(_joinedIds));
    final current =
        ref
            .watch(userListsProvider)
            .value
            ?.where((l) => l.id == widget.listId)
            .firstOrNull
            ?.userIds
            .toSet() ??
        const <String>{};
    final serverEmojis = ref.watch(emojiCacheProvider).value ?? const {};

    return Scaffold(
      appBar: AppBar(title: const Text('メンバー')),
      body: members.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ScrollableMessage(child: Text(resolveErrorMessage(e))),
        data: (users) {
          final shown = [
            for (final user in users)
              if (current.contains(user.id)) user,
          ];
          if (shown.isEmpty) {
            return const ScrollableMessage(
              child: Text(
                'メンバーがいません\nプロフィールのメニューから追加できます',
                textAlign: TextAlign.center,
              ),
            );
          }
          return ListView.separated(
            itemCount: shown.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final user = shown[index];
              return ListTile(
                leading: DecoratedAvatar(
                  avatarUrl: user.avatarUrl,
                  isCat: user.isCat,
                  decorations: user.avatarDecorations,
                ),
                title: MfmText(
                  user.name ?? user.username,
                  emojis: {...serverEmojis, ...user.emojis},
                ),
                subtitle: Text(user.acct),
                trailing: IconButton(
                  icon: const Icon(Icons.remove_circle_outline),
                  tooltip: 'リストから外す',
                  onPressed: () => _remove(user),
                ),
                onTap: () => openUserProfile(context, user.id),
              );
            },
          );
        },
      ),
    );
  }
}
