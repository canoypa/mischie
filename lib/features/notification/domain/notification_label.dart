import 'package:material_ui/material_ui.dart';

class NotificationLabel {
  const NotificationLabel({
    required this.icon,
    required this.text,
    this.hasActor = true,
    this.role = NotificationRole.neutral,
  });

  final IconData icon;

  /// 何が起きたかを 1 文で。名前とは別の行に出すので、主語を含めずに
  /// それだけで読める形にする。まとめ通知では「N 人が」に続く語。
  final String text;

  final bool hasActor;
  final NotificationRole role;
}

/// バッジの色。既製の色を直接使わず、テーマのロールから引く。
enum NotificationRole { primary, secondary, tertiary, neutral }

NotificationLabel notificationLabel(String type) => switch (type) {
  'reaction' => const NotificationLabel(
    icon: Icons.add_reaction,
    text: 'リアクションしました',
    role: NotificationRole.tertiary,
  ),
  'reaction:grouped' => const NotificationLabel(
    icon: Icons.add_reaction,
    text: 'リアクション',
    role: NotificationRole.tertiary,
  ),
  'renote:grouped' => const NotificationLabel(
    icon: Icons.repeat,
    text: 'リノート',
    role: NotificationRole.secondary,
  ),
  'reply' => const NotificationLabel(
    icon: Icons.reply,
    text: '返信しました',
    role: NotificationRole.primary,
  ),
  'renote' => const NotificationLabel(
    icon: Icons.repeat,
    text: 'リノートしました',
    role: NotificationRole.secondary,
  ),
  'quote' => const NotificationLabel(
    icon: Icons.format_quote,
    text: '引用しました',
    role: NotificationRole.secondary,
  ),
  'mention' => const NotificationLabel(
    icon: Icons.alternate_email,
    text: 'メンションしました',
    role: NotificationRole.primary,
  ),
  'follow' => const NotificationLabel(
    icon: Icons.person_add,
    text: 'フォローされました',
    role: NotificationRole.tertiary,
  ),
  'followRequestAccepted' => const NotificationLabel(
    icon: Icons.how_to_reg,
    text: 'フォローリクエストが承認されました',
    role: NotificationRole.tertiary,
  ),
  'receiveFollowRequest' => const NotificationLabel(
    icon: Icons.person_add_alt,
    text: 'フォローリクエストが届きました',
    role: NotificationRole.tertiary,
  ),
  'note' => const NotificationLabel(
    icon: Icons.edit_note,
    text: '投稿しました',
    role: NotificationRole.primary,
  ),
  'chatRoomInvitationReceived' => const NotificationLabel(
    icon: Icons.chat_bubble_outline,
    text: 'チャットに招待されました',
    role: NotificationRole.primary,
  ),
  'pollEnded' => const NotificationLabel(
    icon: Icons.poll_outlined,
    text: '投票が終了しました',
    hasActor: false,
  ),
  'achievementEarned' => const NotificationLabel(
    icon: Icons.emoji_events_outlined,
    text: '実績を獲得しました',
    hasActor: false,
    role: NotificationRole.tertiary,
  ),
  'roleAssigned' => const NotificationLabel(
    icon: Icons.badge_outlined,
    text: 'ロールが付与されました',
    hasActor: false,
  ),
  'exportCompleted' => const NotificationLabel(
    icon: Icons.download_done,
    text: 'エクスポートが完了しました',
    hasActor: false,
  ),
  'scheduledNotePosted' => const NotificationLabel(
    icon: Icons.schedule_send,
    text: '予約投稿が投稿されました',
    hasActor: false,
  ),
  'scheduledNotePostFailed' => const NotificationLabel(
    icon: Icons.error_outline,
    text: '予約投稿に失敗しました',
    hasActor: false,
  ),
  'app' => const NotificationLabel(
    icon: Icons.apps,
    text: 'アプリからの通知',
    hasActor: false,
  ),
  'test' => const NotificationLabel(
    icon: Icons.bug_report_outlined,
    text: 'テスト通知',
    hasActor: false,
  ),
  // 知らない種別でも識別子は画面に出さない。
  _ => const NotificationLabel(
    icon: Icons.notifications,
    text: '通知',
    hasActor: false,
  ),
};
