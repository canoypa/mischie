import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mischie/core/emoji/emoji_providers.dart';
import 'package:mischie/core/emoji/layered_emojis.dart';
import 'package:mischie/core/navigation/link_handler.dart';
import 'package:mischie/core/widgets/scrollable_message.dart';
import 'package:mischie/core/error/error_handler.dart';
import 'package:mischie/core/widgets/decorated_avatar.dart';
import 'package:mischie/core/widgets/emoji_text.dart';
import 'package:mischie/core/widgets/mfm_text.dart';
import 'package:mischie/features/drive/presentation/drive_screen.dart';
import 'package:mischie/features/profile/domain/profile_notifier.dart';
import 'package:mischie/features/profile/presentation/profile_header.dart';
import 'package:mischie/features/profile/presentation/user_profile_screen.dart';
import 'package:mischie/features/notification/domain/notification_item.dart';
import 'package:mischie/features/notification/domain/notification_label.dart';
import 'package:mischie/features/notification/domain/notification_notifier.dart';
import 'package:mischie/features/timeline/domain/user.dart';
import 'package:mischie/features/timeline/presentation/note_card.dart';
import 'package:mischie/features/timeline/presentation/note/reactions.dart';
import 'package:mischie/features/timeline/presentation/note_detail_screen.dart';
import 'package:timeago/timeago.dart' as timeago;

/// HomeScreen から scrollToTop() を呼ぶための GlobalKey。
final notificationScreenKey = GlobalKey<NotificationScreenState>();

class NotificationScreen extends ConsumerStatefulWidget {
  NotificationScreen() : super(key: notificationScreenKey);

  @override
  ConsumerState<NotificationScreen> createState() => NotificationScreenState();
}

class NotificationScreenState extends ConsumerState<NotificationScreen> {
  bool _loadingMore = false;
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void scrollToTop() {
    if (!_scrollController.hasClients) return;
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _loadMore() async {
    if (_loadingMore) return;
    setState(() => _loadingMore = true);
    try {
      await ref.read(notificationNotifierProvider.notifier).loadMore();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(resolveErrorMessage(e))));
      }
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final asyncState = ref.watch(notificationNotifierProvider);
    final serverEmojis = ref.watch(emojiCacheProvider).value ?? {};

    return asyncState.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => RefreshIndicator(
        onRefresh: () =>
            ref.read(notificationNotifierProvider.notifier).refresh(),
        child: ScrollableMessage(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(resolveErrorMessage(e)),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: () => ref.invalidate(notificationNotifierProvider),
                child: const Text('再試行'),
              ),
            ],
          ),
        ),
      ),
      data: (items) => RefreshIndicator(
        onRefresh: () =>
            ref.read(notificationNotifierProvider.notifier).refresh(),
        child: items.isEmpty
            ? const ScrollableMessage(child: Text('通知はありません'))
            : NotificationListener<ScrollUpdateNotification>(
                onNotification: (n) {
                  final pos = n.metrics;
                  if (pos.pixels >= pos.maxScrollExtent - 200) _loadMore();
                  return false;
                },
                child: ListView.builder(
                  controller: _scrollController,
                  itemCount: items.length + 1,
                  itemBuilder: (context, index) {
                    if (index == items.length) {
                      return _loadingMore
                          ? const Padding(
                              padding: EdgeInsets.all(16),
                              child: Center(child: CircularProgressIndicator()),
                            )
                          : const SizedBox(height: 80);
                    }
                    return _NotificationTile(
                      item: items[index],
                      serverEmojis: serverEmojis,
                    );
                  },
                ),
              ),
      ),
    );
  }
}

class _NotificationTile extends ConsumerWidget {
  const _NotificationTile({required this.item, required this.serverEmojis});

  final NotificationItem item;
  final Map<String, String> serverEmojis;

  bool get _isGrouped =>
      item.type == 'reaction:grouped' || item.type == 'renote:grouped';

  /// 本文をそのまま読ませる種別。相手が書いたものなので、引用ではなく
  /// 普通の文字で出す。
  bool get _showsNoteBody => switch (item.type) {
    'reply' || 'mention' || 'quote' || 'note' => true,
    _ => false,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final label = notificationLabel(item.type);
    final isGrouped = _isGrouped;
    // 相手のいない種別でも user が付いて来ることがある。
    final actor = isGrouped || !label.hasActor ? null : item.user;
    final time = timeago.format(DateTime.parse(item.createdAt), locale: 'ja');
    final noteEmojis = LayeredEmojis(
      base: serverEmojis,
      overlay: {...?item.note?.emojis, ...?item.note?.reactionEmojis},
    );
    final mutedStyle = theme.textTheme.bodyMedium?.copyWith(
      color: colorScheme.onSurfaceVariant,
    );

    // 見出しは名前だけにして短く保つ。何が起きたかはアイコンのバッジと
    // 2 行目で伝える。
    final Widget title;
    if (isGrouped) {
      final count = item.reactions?.length ?? item.users?.length ?? 0;
      title = Text(
        '$count 人が${label.text}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodyMedium,
      );
    } else if (actor != null) {
      title = EmojiText(
        actor.name ?? actor.username,
        emojis: serverEmojis,
        style: theme.textTheme.bodyMedium?.copyWith(
          fontWeight: FontWeight.bold,
        ),
      );
    } else {
      title = Text(
        label.text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodyMedium,
      );
    }

    final note = item.note;
    // リノート通知の note はリノートそのもので、中身は元のノートにある。
    final target = item.type == 'renote' ? (note?.renote ?? note) : note;
    // CW 付きのノートは、本文ではなく注意書きを出す（一覧で中身を見せない）
    final summary = target?.cw ?? target?.text;

    final details = <Widget>[
      if (summary != null && _showsNoteBody)
        MfmText(
          summary,
          emojis: noteEmojis,
          host: target!.user.host,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodyMedium,
        )
      else if (summary != null)
        _QuotedNote(
          text: summary,
          emojis: noteEmojis,
          host: target!.user.host,
          style: mutedStyle,
        )
      else if (label.hasActor && !isGrouped)
        Text(label.text, style: mutedStyle),
      if (isGrouped) _GroupedActors(item: item, emojis: noteEmojis),
      if (item.type == 'follow' && actor != null) _FollowBack(user: actor),
      if (item.type == 'receiveFollowRequest' && actor != null)
        _FollowRequestActions(userId: actor.id),
    ];

    void onTap() {
      if (note != null) {
        openNoteDetail(context, note);
        return;
      }
      switch (item.type) {
        case 'chatRoomInvitationReceived':
          openOnServer(ref, '/chat');
          return;
        case 'achievementEarned':
          openOnServer(ref, '/my/achievements');
          return;
        case 'exportCompleted':
          Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const DriveScreen()));
          return;
      }
      if (actor != null) {
        openUserProfile(context, actor.id, initialUser: actor);
      }
    }

    return DecoratedBox(
      decoration: noteSeparator(context),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _LeadingIcon(
                actor: actor,
                label: label,
                reaction: item.type == 'reaction' ? item.reaction : null,
                emojis: noteEmojis,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Expanded(child: title),
                        const SizedBox(width: 8),
                        Text(
                          time,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    ...details,
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 種別の色。既製の色を直接使わず、テーマのロールから引く。
(Color, Color) _roleColors(ColorScheme colorScheme, NotificationRole role) =>
    switch (role) {
      NotificationRole.primary => (colorScheme.primary, colorScheme.onPrimary),
      NotificationRole.secondary => (
        colorScheme.secondary,
        colorScheme.onSecondary,
      ),
      NotificationRole.tertiary => (
        colorScheme.tertiary,
        colorScheme.onTertiary,
      ),
      NotificationRole.neutral => (
        colorScheme.surfaceContainerHighest,
        colorScheme.onSurfaceVariant,
      ),
    };

/// 行の左端。相手のアイコンに、何をされたかのバッジを重ねる。
/// リアクションは付けられた絵文字そのものをバッジにする。
/// 相手が 1 人に決まらない通知（まとめ・システム）は種別のアイコンだけ。
class _LeadingIcon extends StatelessWidget {
  const _LeadingIcon({
    required this.actor,
    required this.label,
    required this.reaction,
    required this.emojis,
  });

  final User? actor;
  final NotificationLabel label;
  final String? reaction;
  final Map<String, String> emojis;

  static const _size = 48.0;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final (color, onColor) = _roleColors(colorScheme, label.role);
    final actor = this.actor;

    if (actor == null) {
      return Container(
        width: _size,
        height: _size,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        child: Icon(label.icon, size: 24, color: onColor),
      );
    }

    final reaction = this.reaction;
    return SizedBox(
      width: _size,
      height: _size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // アイコンからは相手のプロフィールへ。通知そのもののタップ先
          // （ノート）とは期待される行き先が違う。
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () =>
                  openUserProfile(context, actor.id, initialUser: actor),
              child: DecoratedAvatar(
                size: _size,
                avatarUrl: actor.avatarUrl,
                isCat: actor.isCat,
                avatarBlurhash: actor.avatarBlurhash,
                decorations: actor.avatarDecorations,
              ),
            ),
          ),
          if (reaction != null)
            Positioned(
              right: -4,
              bottom: -4,
              child: _ReactionBadge(
                reaction: reaction,
                emojis: emojis,
                size: 24,
              ),
            )
          else
            Positioned(
              right: -2,
              bottom: -2,
              child: Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(color: colorScheme.surface, width: 2),
                ),
                child: Icon(label.icon, size: 12, color: onColor),
              ),
            ),
        ],
      ),
    );
  }
}

/// アイコンの右下に重ねる絵文字。横長の絵文字はアイコンの左へはみ出させ、
/// 右下の角はそろえる。
class _ReactionBadge extends StatelessWidget {
  const _ReactionBadge({
    required this.reaction,
    required this.emojis,
    required this.size,
  });

  final String reaction;
  final Map<String, String> emojis;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        minWidth: size,
        maxWidth: size * 2,
        maxHeight: size,
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.bottomRight,
        // 行の上下の余白ぶん縮んで小さく見えないよう、文字の絵文字も
        // 高さいっぱいに描く。
        child: DefaultTextStyle.merge(
          style: const TextStyle(height: 1),
          child: ReactionGlyph(reaction: reaction, emojis: emojis, size: size),
        ),
      ),
    );
  }
}

/// 自分のノートを、何に対する通知かの手がかりとして控えめに出す。
class _QuotedNote extends StatelessWidget {
  const _QuotedNote({
    required this.text,
    required this.emojis,
    required this.host,
    required this.style,
  });

  final String text;
  final Map<String, String> emojis;
  final String? host;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(left: 8),
      decoration: BoxDecoration(
        border: Border(
          left: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant,
            width: 2,
          ),
        ),
      ),
      child: MfmText(
        text,
        emojis: emojis,
        host: host,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: style,
      ),
    );
  }
}

/// まとめ通知の相手。誰が何を付けたかを 1 人ずつ読めるよう、重ねずに並べる。
class _GroupedActors extends StatelessWidget {
  const _GroupedActors({required this.item, required this.emojis});

  final NotificationItem item;
  final Map<String, String> emojis;

  static const _size = 36.0;
  static const _max = 10;

  @override
  Widget build(BuildContext context) {
    final reactions = item.reactions;
    final users = reactions?.map((r) => r.user).toList() ?? item.users ?? [];
    final shown = users.take(_max).toList();
    if (shown.isEmpty) return const SizedBox.shrink();
    final overflow = users.length - shown.length;

    return Padding(
      // バッジがアイコンの下へはみ出すぶん、下も空ける。
      padding: const EdgeInsets.only(top: 4, bottom: 4),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          for (var i = 0; i < shown.length; i++)
            _GroupedActor(
              user: shown[i],
              reaction: reactions?[i].reaction,
              emojis: emojis,
              size: _size,
            ),
          if (overflow > 0) _OverflowCount(count: overflow, size: _size),
        ],
      ),
    );
  }
}

class _GroupedActor extends StatelessWidget {
  const _GroupedActor({
    required this.user,
    required this.reaction,
    required this.emojis,
    required this.size,
  });

  final User user;
  final String? reaction;
  final Map<String, String> emojis;
  final double size;

  @override
  Widget build(BuildContext context) {
    final reaction = this.reaction;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => openUserProfile(context, user.id, initialUser: user),
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            DecoratedAvatar(
              avatarUrl: user.avatarUrl,
              size: size,
              isCat: user.isCat,
              avatarBlurhash: user.avatarBlurhash,
            ),
            if (reaction != null)
              Positioned(
                right: -4,
                bottom: -4,
                child: _ReactionBadge(
                  reaction: reaction,
                  emojis: emojis,
                  size: 20,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _OverflowCount extends StatelessWidget {
  const _OverflowCount({required this.count, required this.size});

  final int count;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        shape: BoxShape.circle,
      ),
      child: Text(
        '+$count',
        style: Theme.of(
          context,
        ).textTheme.labelMedium?.copyWith(color: colorScheme.onSurfaceVariant),
      ),
    );
  }
}

/// フォローされた相手をその場でフォローし返せるようにする。
/// 通知の相手には関係が載っていないので、取得できてから出す。
/// 最初からフォローしている相手には出さない。
class _FollowBack extends ConsumerWidget {
  const _FollowBack({required this.user});

  final User user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(userDetailProvider(user.id)).value;
    final touched = ref.watch(
      followOverridesProvider.select((m) => m.containsKey(user.id)),
    );
    if (detail == null || (detail.isFollowing && !touched)) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: FollowButton(detail: detail),
    );
  }
}

class _FollowRequestActions extends ConsumerStatefulWidget {
  const _FollowRequestActions({required this.userId});

  final String userId;

  @override
  ConsumerState<_FollowRequestActions> createState() =>
      _FollowRequestActionsState();
}

class _FollowRequestActionsState extends ConsumerState<_FollowRequestActions> {
  bool _busy = false;
  String? _result;

  Future<void> _answer({required bool accept}) async {
    final repo = ref.read(notificationRepositoryProvider);
    if (repo == null) return;
    setState(() => _busy = true);
    try {
      if (accept) {
        await repo.acceptFollowRequest(widget.userId);
      } else {
        await repo.rejectFollowRequest(widget.userId);
      }
      if (mounted) setState(() => _result = accept ? '承認しました' : '拒否しました');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(resolveErrorMessage(e))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    if (result != null) {
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(result, style: Theme.of(context).textTheme.bodySmall),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        spacing: 8,
        children: [
          FilledButton.tonal(
            onPressed: _busy ? null : () => _answer(accept: true),
            child: const Text('承認'),
          ),
          OutlinedButton(
            onPressed: _busy ? null : () => _answer(accept: false),
            child: const Text('拒否'),
          ),
        ],
      ),
    );
  }
}
