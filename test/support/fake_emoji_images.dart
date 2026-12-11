import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mischie/core/image/image_cache_managers.dart';

/// ゴールデン用の絵文字。名前 → (色, 縦横比, 文字)。
///
/// 正方形だけでなく横長も混ぜて、横長が潰れないかを見られるようにする。
const fakeEmojis = {
  'blobcat_ohayo': (Color(0xFFF5B700), 1.0, 'お'),
  'blobcat_ohayo_i': (Color(0xFF3F8EFC), 3.0, 'おはよう'),
  'ikkaku_ohayo': (Color(0xFFE5484D), 4.0, 'おはようございます'),
  'tinazuna_ohayo': (Color(0xFF30A46C), 2.0, 'おはよ'),
};

String fakeEmojiUrl(String name) => 'https://example.com/emoji/$name.png';

/// [emojis]（既定は fakeEmojis）の画像を作り、絵文字の読み込み先を差し替える。テスト後に元へ戻す。
///
/// 画像のデコードは実時間で進むので、呼び出し側は描く前に
/// [settleEmojiImages] で読み込みを待つ。
Future<void> useFakeEmojiImages(
  WidgetTester tester, [
  Map<String, (Color, double, String)> emojis = fakeEmojis,
]) async {
  final files = await tester.runAsync(() async {
    return {
      for (final MapEntry(key: name, value: (color, ratio, label))
          in emojis.entries)
        fakeEmojiUrl(name): await _render(color, ratio, label),
    };
  });
  EmojiCacheManager.instance = _FakeCacheManager(files!);
  addTearDown(() => EmojiCacheManager.instance = null);
}

/// 絵文字画像の読み込みと、縦横比が分かってからの組み直しを待つ。
Future<void> settleEmojiImages(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump(const Duration(seconds: 1));
  }
}

Future<Uint8List> _render(Color color, double ratio, String label) async {
  const height = 128.0;
  final width = height * ratio;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, width, height),
      const Radius.circular(32),
    ),
    Paint()..color = color,
  );
  final paragraph =
      (ui.ParagraphBuilder(
              ui.ParagraphStyle(
                textAlign: TextAlign.center,
                fontFamily: 'Roboto',
                // 横長でも 1 行に収める
                fontSize: (width * 0.8 / label.length).clamp(0, 64),
                fontWeight: FontWeight.bold,
              ),
            )
            ..pushStyle(ui.TextStyle(color: const Color(0xFFFFFFFF)))
            ..addText(label))
          .build()
        ..layout(ui.ParagraphConstraints(width: width));
  canvas.drawParagraph(paragraph, Offset(0, (height - paragraph.height) / 2));
  final image = await recorder.endRecording().toImage(
    width.round(),
    height.round(),
  );
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}

class _FakeCacheManager implements BaseCacheManager {
  _FakeCacheManager(this._files);

  final Map<String, Uint8List> _files;
  final _fs = MemoryCacheSystem();

  @override
  Stream<FileResponse> getFileStream(
    String url, {
    String? key,
    Map<String, String>? headers,
    bool withProgress = false,
  }) async* {
    final bytes = _files[url];
    if (bytes == null) throw HttpExceptionWithStatus(404, 'not found');
    final file = await _fs.createFile(Uri.encodeComponent(url));
    await file.writeAsBytes(bytes);
    yield FileInfo(file, FileSource.Cache, DateTime(2100), url);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
