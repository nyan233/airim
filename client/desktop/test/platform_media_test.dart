import 'dart:io';

import 'package:airim_desktop/l10n/strings.dart';
import 'package:airim_desktop/ui/platform_media.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

class _LostDataPicker extends ImagePicker {
  final LostDataResponse result;

  _LostDataPicker(this.result);

  @override
  Future<LostDataResponse> retrieveLostData() async => result;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('requests a fresh choice for a recovered Android selection', () async {
    final file = XFile('/tmp/photo.jpg');
    final picker = _LostDataPicker(LostDataResponse(files: [file]));
    expect(
      await interruptedPhotoSelection(picker, defaultStrings),
      contains('重新选择'),
    );
  });

  test('keeps startup quiet when there is no lost selection', () async {
    final picker = _LostDataPicker(LostDataResponse.empty());
    expect(await interruptedPhotoSelection(picker, defaultStrings), isNull);
  });

  test('explains photo permission errors recovered on startup', () async {
    final picker = _LostDataPicker(
      LostDataResponse(
        exception: PlatformException(code: 'photo_access_denied'),
      ),
    );
    expect(
      await interruptedPhotoSelection(picker, defaultStrings),
      contains('照片权限'),
    );
  });

  testWidgets('source sheet can be dismissed or return the chosen source', (
    tester,
  ) async {
    MediaSource? source;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                source = await chooseMediaSource(
                  context,
                  albumLabel: '相册',
                  filesLabel: '文件',
                );
              },
              child: const Text('选择'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('选择'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(source, isNull);
    await tester.tap(find.text('选择'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('文件'));
    await tester.pumpAndSettle();
    expect(source, MediaSource.files);
  });

  testWidgets('share popover origin fits a narrow viewport', (tester) async {
    tester.view.physicalSize = const Size(240, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Rect? origin;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomRight,
            child: Builder(
              builder: (context) => TextButton(
                onPressed: () => origin = shareOrigin(context),
                child: const Text('分享 / 保存'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('分享 / 保存'));
    expect(origin!.width, greaterThan(0));
    expect(origin!.height, greaterThan(0));
    expect(origin!.right, lessThanOrEqualTo(240));
    expect(origin!.bottom, lessThanOrEqualTo(480));
  });

  test('share uses a named copy and cleans it after dismissal', () async {
    final directory = await Directory.systemTemp.createTemp(
      'airim-share-test-',
    );
    addTearDown(() => directory.delete(recursive: true));
    final source = await File(
      '${directory.path}/cached.bin',
    ).writeAsString('data');
    const channel = MethodChannel('dev.fluttercommunity.plus/share');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    late File staged;
    messenger.setMockMethodCallHandler(channel, (call) {
      expect(call.method, 'share');
      final arguments = call.arguments as Map;
      staged = File((arguments['paths'] as List).single as String);
      expect(staged.uri.pathSegments.last, 'photo.gif');
      expect(staged.readAsStringSync(), 'data');
      expect(arguments['originWidth'], 2);
      return Future.value('');
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await shareAttachmentFile(
      source,
      filename: 'photo.gif',
      mime: 'image/gif',
      origin: const Rect.fromLTWH(1, 1, 2, 2),
    );
    expect(staged.existsSync(), isFalse);
    expect(source.readAsStringSync(), 'data');
  });
}
