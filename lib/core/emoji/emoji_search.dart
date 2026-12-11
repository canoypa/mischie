/// カスタム絵文字の検索。サーバーの種類に依らず、名前と別名だけで順位を付ける。
///
/// 一致の度合いで段階を分け、同じ段階の中では最近使ったもの、短い名前の順に並べる。
/// 段階は上から:
///
/// 1. 名前が完全一致
/// 2. 別名が完全一致
/// 3. 名前が前方一致
/// 4. 別名が前方一致
/// 5. 名前の `_` / `-` で区切られた語が前方一致（`blobcat_ohayo` に `oha`）
/// 6. 名前が部分一致
/// 7. 別名が部分一致
///
/// 空白で区切った検索語はすべてを含むもの (AND) だけを出し、名前だけで満たすものを先にする。
library;

class SearchableEmoji {
  const SearchableEmoji({required this.name, this.aliases = const []});

  final String name;
  final List<String> aliases;
}

class EmojiSearchIndex {
  EmojiSearchIndex(Iterable<SearchableEmoji> emojis)
    : _entries = [
        for (final emoji in emojis)
          _Entry(emoji.name, normalizeEmojiQuery(emoji.name), [
            for (final alias in emoji.aliases)
              if (normalizeEmojiQuery(alias) case final a when a.isNotEmpty) a,
          ]),
      ];

  static final empty = EmojiSearchIndex(const []);

  final List<_Entry> _entries;

  /// [recent] は新しい順の絵文字名。同じ段階の中で前に出す。
  List<String> search(
    String query, {
    List<String> recent = const [],
    int limit = 100,
  }) {
    final keywords = normalizeEmojiQuery(
      query.replaceAll(':', ' '),
    ).split(' ').where((k) => k.isNotEmpty).toList();
    if (keywords.isEmpty) return const [];

    final recentRank = <String, int>{
      for (final (i, name) in recent.indexed) name: i,
    };

    final hits = <(int, _Entry)>[];
    for (final entry in _entries) {
      final tier = keywords.length == 1
          ? entry.tier(keywords.single)
          : entry.tierAll(keywords);
      if (tier != null) hits.add((tier, entry));
    }

    hits.sort((a, b) {
      final byTier = a.$1.compareTo(b.$1);
      if (byTier != 0) return byTier;
      final ra = recentRank[a.$2.name];
      final rb = recentRank[b.$2.name];
      if (ra != null || rb != null) {
        if (ra == null) return 1;
        if (rb == null) return -1;
        if (ra != rb) return ra.compareTo(rb);
      }
      final byLength = a.$2.key.length.compareTo(b.$2.key.length);
      if (byLength != 0) return byLength;
      return a.$2.key.compareTo(b.$2.key);
    });

    return [for (final (_, entry) in hits.take(limit)) entry.name];
  }
}

class _Entry {
  _Entry(this.name, this.key, this.aliases);

  final String name;
  final String key;
  final List<String> aliases;

  static final _separator = RegExp(r'[_\-]');

  int? tier(String q) {
    if (key == q) return 0;
    if (aliases.any((a) => a == q)) return 1;
    if (key.startsWith(q)) return 2;
    if (aliases.any((a) => a.startsWith(q))) return 3;
    if (_wordStarts(q)) return 4;
    if (key.contains(q)) return 5;
    if (aliases.any((a) => a.contains(q))) return 6;
    return null;
  }

  int? tierAll(List<String> keywords) {
    if (keywords.every(key.contains)) return 5;
    if (keywords.every(
      (k) => key.contains(k) || aliases.any((a) => a.contains(k)),
    )) {
      return 6;
    }
    return null;
  }

  bool _wordStarts(String q) {
    for (final match in _separator.allMatches(key)) {
      if (key.startsWith(q, match.end)) return true;
    }
    return false;
  }
}

/// 大文字小文字・全角半角・カタカナひらがなの違いを無視して比べるための形。
String normalizeEmojiQuery(String input) {
  final buffer = StringBuffer();
  for (final rune in input.trim().toLowerCase().runes) {
    var c = rune;
    // 全角英数記号 → 半角
    if (c >= 0xFF01 && c <= 0xFF5E) c -= 0xFEE0;
    // 全角スペース
    if (c == 0x3000) c = 0x20;
    // カタカナ → ひらがな（ァ..ヶ）
    if (c >= 0x30A1 && c <= 0x30F6) c -= 0x60;
    buffer.writeCharCode(c);
  }
  // 全角英字を半角にしたあとの大文字を落とす
  return buffer.toString().toLowerCase();
}
