import 'package:flutter_test/flutter_test.dart';
import 'package:mischie/core/emoji/emoji_search.dart';

void main() {
  final index = EmojiSearchIndex(const [
    SearchableEmoji(name: '100wari'),
    SearchableEmoji(name: '0ji_wo_oshirase'),
    SearchableEmoji(name: 'blobcat_angry'),
    SearchableEmoji(name: 'angry'),
    SearchableEmoji(name: 'a'),
    SearchableEmoji(name: 'aho', aliases: ['あほ']),
    SearchableEmoji(name: 'kawaii_a', aliases: ['かわいい']),
    SearchableEmoji(name: 'akan', aliases: ['アカン', 'a']),
    SearchableEmoji(name: 'nya', aliases: ['ねこ', 'neko']),
  ]);

  test('完全一致 > 別名の完全一致 > 前方一致 > 語の前方一致 > 部分一致', () {
    expect(index.search('a'), [
      'a', // 名前が完全一致
      'akan', // 別名が完全一致
      'aho', // 前方一致（短い順）
      'angry',
      'kawaii_a', // 区切りのあとが前方一致
      'blobcat_angry',
      'nya', // 部分一致
      '100wari',
      '0ji_wo_oshirase',
    ]);
  });

  test('別名で見つかる。カタカナとひらがなは区別しない', () {
    expect(index.search('あか'), ['akan']);
    expect(index.search('ネコ'), ['nya']);
    expect(index.search('neko'), ['nya']);
  });

  test('大文字や全角、コロンは無視する', () {
    expect(index.search('ＡＨＯ'), ['aho']);
    expect(index.search(':aho'), ['aho']);
  });

  test('同じ一致度なら最近使ったものを先に出す', () {
    // 段階をまたいでは上げない
    expect(index.search('an', recent: ['akan']), [
      'angry',
      'blobcat_angry',
      'akan',
    ]);
    expect(index.search('a', recent: ['angry']).take(4), [
      'a',
      'akan',
      'angry',
      'aho',
    ]);
  });

  test('空白区切りはすべてを含むものだけ', () {
    expect(index.search('blob angry'), ['blobcat_angry']);
    expect(index.search('nya ねこ'), ['nya']);
  });

  test('件数を絞れる。空の検索語は何も返さない', () {
    expect(index.search('a', limit: 2), ['a', 'akan']);
    expect(index.search('  '), isEmpty);
  });
}
