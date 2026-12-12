import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:airim_desktop/ui/avatar_editor.dart';
import 'package:airim_desktop/ui/theme.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<Uint8List> avatarSource() async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawColor(const ui.Color(0xfffe0000), ui.BlendMode.src);
  canvas.drawRect(
    const ui.Rect.fromLTWH(12, 0, 12, 12),
    ui.Paint()..color = const ui.Color(0xff079000),
  );
  final picture = recorder.endRecording();
  try {
    final image = await picture.toImage(36, 12);
    try {
      final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!;
      return bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes);
    } finally {
      image.dispose();
    }
  } finally {
    picture.dispose();
  }
}

// A looping GIF with alternating red and green 1×1 frames.
Uint8List animatedGif({int width = 1, int height = 1, int frames = 2}) {
  return Uint8List.fromList([
    ...'GIF89a'.codeUnits,
    width & 0xff,
    width >> 8,
    height & 0xff,
    height >> 8,
    0x80,
    0,
    0,
    255,
    0,
    0,
    0,
    255,
    0,
    0x21,
    0xff,
    0x0b,
    ...'NETSCAPE2.0'.codeUnits,
    3,
    1,
    0,
    0,
    0,
    for (var index = 0; index < frames; index++) ...[
      0x21,
      0xf9,
      4,
      8,
      index.isEven ? 12 : 23,
      0,
      0,
      0,
      0x2c,
      0,
      0,
      0,
      0,
      1,
      0,
      1,
      0,
      0,
      2,
      2,
      index.isEven ? 0x44 : 0x4c,
      1,
      0,
    ],
    0x3b,
  ]);
}

class GifHttpClient implements HttpClient {
  final Uint8List gif;
  GifHttpClient(this.gif);

  @override
  Future<HttpClientRequest> getUrl(Uri url) async => GifHttpRequest(gif);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class GifHttpRequest implements HttpClientRequest {
  final Uint8List gif;
  GifHttpRequest(this.gif);

  @override
  Future<HttpClientResponse> close() async => GifHttpResponse(gif);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class GifHttpResponse extends StreamView<List<int>>
    implements HttpClientResponse {
  @override
  final int contentLength;

  GifHttpResponse(Uint8List gif)
    : contentLength = gif.length,
      super(Stream<List<int>>.value(gif));

  @override
  int get statusCode => HttpStatus.ok;

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> pumpGif(WidgetTester tester, Widget widget) async {
  await tester.runAsync(() async {
    await tester.pumpWidget(MaterialApp(home: widget));
    for (var i = 0; i < 100; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 8));
      await tester.pump();
      final images = tester.widgetList<RawImage>(find.byType(RawImage));
      if (images.any((image) => image.image != null)) return;
    }
    fail('GIF preview did not render');
  });
}

Future<void> expectGifFrameAdvance(WidgetTester tester) async {
  final rendered = find.byType(RawImage);
  final first = tester.widget<RawImage>(rendered).image!.clone();
  try {
    await tester.runAsync(() async {
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 25));
        final frame = tester.widget<RawImage>(rendered).image!;
        if (!frame.isCloneOf(first)) return;
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      fail('GIF did not advance to another frame');
    });
  } finally {
    first.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Avatar is a center-cropped 512x512 PNG', () async {
    final image = XFile.fromData(await avatarSource(), name: 'avatar.png');
    final png = await prepareAvatar(image);
    final codec = await ui.instantiateImageCodec(png);
    try {
      final frame = (await codec.getNextFrame()).image;
      try {
        expect(frame.width, 512);
        expect(frame.height, 512);
        final pixels = (await frame.toByteData())!;
        final offset = (256 * 512 + 32) * 4;
        expect(pixels.getUint8(offset + 1), greaterThan(100));
        expect(pixels.getUint8(offset), lessThan(30));
      } finally {
        frame.dispose();
      }
    } finally {
      codec.dispose();
    }
  });

  test('GIF keeps original bytes, loop, frame durations and pixels', () async {
    final fixture = animatedGif();
    final data = await prepareAvatar(XFile.fromData(fixture));
    expect(data, orderedEquals(fixture));
    final codec = await ui.instantiateImageCodec(data);
    try {
      expect(codec.frameCount, 2);
      expect(codec.repetitionCount, -1);
      for (final (duration, channel) in [(120, 0), (230, 1)]) {
        final frame = await codec.getNextFrame();
        try {
          expect(frame.duration.inMilliseconds, duration);
          final pixels = (await frame.image.toByteData())!;
          expect(pixels.getUint8(channel), greaterThan(240));
          expect(pixels.getUint8(1 - channel), lessThan(15));
        } finally {
          frame.image.dispose();
        }
      }
    } finally {
      codec.dispose();
    }
  });

  test(
    'GIF rejects excess file size, dimensions, frames and pixel budget',
    () async {
      final large = Uint8List(5 * 1024 * 1024 + 1);
      final fixture = animatedGif();
      large.setRange(0, fixture.length, fixture);
      for (final bytes in [
        large,
        animatedGif(width: 1025),
        animatedGif(frames: 501),
        animatedGif(width: 1024, height: 1024, frames: 33),
      ]) {
        await expectLater(
          prepareAvatar(XFile.fromData(bytes)),
          throwsA(
            isA<FormatException>().having(
              (error) => error.message,
              'message',
              contains('GIF'),
            ),
          ),
        );
      }
    },
  );

  testWidgets('GIF avatar preview advances and sends the original animation', (
    tester,
  ) async {
    final fixture = animatedGif();
    Uint8List? sent;
    await pumpGif(
      tester,
      AvatarEditor(
        initialFile: XFile.fromData(fixture),
        pick: () async => null,
        save: (data) async => sent = data,
      ),
    );
    expect(find.text('保留完整 GIF，头像将居中显示。'), findsOneWidget);
    await expectGifFrameAdvance(tester);
    await tester.tap(find.text('保存头像'));
    await tester.pump();
    expect(sent, orderedEquals(fixture));
  });

  testWidgets('Saved network avatar plays its GIF frames', (tester) async {
    final previous = debugNetworkImageHttpClientProvider;
    debugNetworkImageHttpClientProvider = () => GifHttpClient(animatedGif());
    addTearDown(() => debugNetworkImageHttpClientProvider = previous);
    await pumpGif(
      tester,
      const Center(
        child: Avatar('测试用户', url: 'https://example.test/avatar.gif'),
      ),
    );
    await expectGifFrameAdvance(tester);
  });

  test('Invalid and oversized avatar files are rejected', () async {
    final invalid = XFile.fromData(Uint8List(8), name: 'fake.png');
    final corrupt = XFile.fromData(
      Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10]),
      name: 'corrupt.png',
    );
    final tooLarge = XFile.fromData(
      Uint8List(0),
      length: 20 * 1024 * 1024 + 1,
      name: 'large.png',
    );
    for (final file in [invalid, corrupt, tooLarge]) {
      await expectLater(prepareAvatar(file), throwsFormatException);
    }
  });
}
