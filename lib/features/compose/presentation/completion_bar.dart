import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mischie/core/emoji/emoji_providers.dart';
import 'package:mischie/core/emoji/emoji_search.dart';
import 'package:mischie/core/widgets/custom_emoji_image.dart';
import 'package:mischie/features/compose/domain/compose_completion.dart';

class CompletionBar extends ConsumerWidget {
  const CompletionBar({
    super.key,
    required this.query,
    required this.emojis,
    required this.mentionQuery,
    required this.onSelected,
  });

  final CompletionQuery query;
  final Map<String, String> emojis;

  /// 打鍵を間引いたあとの検索語。
  final String mentionQuery;

  final ValueChanged<String> onSelected;

  static const _maxItems = 30;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = _items(ref);
    if (items.isEmpty) return const SizedBox.shrink();

    final isEmoji = query.kind == CompletionKind.emoji;

    return Container(
      height: isEmoji ? _emojiBarHeight : 48,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        border: Border(
          top: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
        ),
      ),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        itemCount: items.length,
        itemBuilder: (context, index) {
          final item = items[index];
          if (isEmoji) {
            return _EmojiTile(
              item: item,
              onTap: () => onSelected(item.replacement),
            );
          }
          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: ActionChip(
                avatar: item.imageUrl == null
                    ? null
                    : CustomEmojiImage(
                        url: item.imageUrl!,
                        size: 18,
                        errorFallback: const SizedBox.shrink(),
                      ),
                label: Text(item.label),
                visualDensity: VisualDensity.compact,
                onPressed: () => onSelected(item.replacement),
              ),
            ),
          );
        },
      ),
    );
  }

  static const _emojiBarHeight = 76.0;

  List<_Item> _items(WidgetRef ref) {
    final needle = query.query.toLowerCase();

    return switch (query.kind) {
      CompletionKind.emoji => [
        for (final name in _emojiNames(ref))
          if (emojis[name] case final String url)
            _Item(label: name, replacement: ':$name:', imageUrl: url),
      ],
      CompletionKind.mfmFunction => [
        for (final fn in mfmFunctions.where((f) => f.startsWith(needle)))
          // 装飾は対象の文字が要るので、開いた形で差し込む
          _Item(label: fn, replacement: '\$[$fn '),
      ],
      CompletionKind.mention => [
        for (final user
            in ref.watch(mentionSuggestionsProvider(mentionQuery)).value ??
                const [])
          _Item(
            label: user.host == null
                ? '@${user.username}'
                : '@${user.username}@${user.host}',
            replacement: user.host == null
                ? '@${user.username} '
                : '@${user.username}@${user.host} ',
            imageUrl: user.avatarUrl,
          ),
      ],
    };
  }

  /// 打ち始め（`:` だけ）は最近使ったものを出す。
  List<String> _emojiNames(WidgetRef ref) {
    final recent = ref.watch(recentCustomEmojiNamesProvider);
    if (query.query.isEmpty) return recent.take(_maxItems).toList();
    final index =
        ref.watch(emojiSearchIndexProvider).value ?? EmojiSearchIndex.empty;
    return index.search(query.query, recent: recent, limit: _maxItems);
  }
}

class _Item {
  const _Item({required this.label, required this.replacement, this.imageUrl});

  final String label;
  final String replacement;
  final String? imageUrl;
}

/// 絵文字は見分けられることが第一なので、画像を大きく出して名前は下に小さく添える。
class _EmojiTile extends StatelessWidget {
  const _EmojiTile({required this.item, required this.onTap});

  final _Item item;
  final VoidCallback onTap;

  static const _emojiSize = 36.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 56, maxWidth: 136),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CustomEmojiImage(
                  url: item.imageUrl!,
                  size: _emojiSize,
                  // 横長の絵文字も潰さずに出す
                  maxWidth: 124,
                  errorFallback: const SizedBox.square(
                    dimension: _emojiSize,
                    child: Icon(Icons.broken_image_outlined, size: 20),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
