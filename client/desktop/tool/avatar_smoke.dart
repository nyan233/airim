// Opt-in: creates one isolated account and retains its state and uploaded avatar.
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:fixnum/fixnum.dart';
import 'package:airim_desktop/generated/media/api.pb.dart' as media;
import 'package:airim_desktop/core/native_core.dart';
import 'package:airim_desktop/generated/client/bindings.pb.dart';
import 'package:airim_desktop/generated/client/protocol.pb.dart';
import 'package:airim_desktop/generated/client/runtime.pb.dart';
import 'package:airim_desktop/generated/user/api.pb.dart' as user;
import 'package:protobuf/well_known_types/google/protobuf/empty.pb.dart';
import 'native_smoke.dart' show call, check, testInvitationCodes;

Future<void> main(List<String> args) => runAvatarSmoke(args);

Future<void> runAvatarSmoke(
  List<String> args, {
  int invitationOffset = 0,
}) async {
  if (args.length < 2) {
    throw ArgumentError(
      'native library path, PNG/GIF fixture, optional gateway',
    );
  }
  final code = testInvitationCodes(1, offset: invitationOffset).single;
  final gateway = args.length > 2 ? args[2] : 'http://localhost:8080';
  final directory = await Directory.systemTemp.createTemp(
    'airim-avatar-smoke-',
  );
  final statePath = '${directory.path}/state.pb';
  final stamp = DateTime.now().microsecondsSinceEpoch;
  var core = await NativeCore.open(args[0], gateway, statePath);
  try {
    await core.invoke(
      'runtime/Register',
      RuntimeCredentials(
        account: 'avatar_$stamp',
        password: 'Avatar-test-$stamp',
        name: '头像测试',
        invitationCode: code,
      ),
    );
    await core.invoke(
      'user/UpdateProfile',
      user.UpdateProfileRequest(signature: '头像更新保留签名'),
    );
    final bytes = await File(args[1]).readAsBytes();
    final isGif =
        bytes.length >= 6 &&
        String.fromCharCodes(bytes.take(6)).startsWith('GIF8');
    final uploaded = await call(
      core,
      'runtime/UploadAvatar',
      UploadAvatarRequest(data: bytes),
      user.ProfileResponse.fromBuffer,
    );
    check(uploaded.profile.avatarUrl.isNotEmpty, 'avatar URL returned');
    check(uploaded.profile.name == '头像测试', 'name preserved');
    check(uploaded.profile.signature == '头像更新保留签名', 'signature preserved');
    final mine = await call(
      core,
      'user/GetMyProfile',
      user.GetMyProfileRequest(),
      user.MyProfileResponse.fromBuffer,
    );
    final public = await call(
      core,
      'user/GetProfile',
      user.GetProfileRequest(userId: uploaded.profile.id),
      user.ProfileResponse.fromBuffer,
    );
    check(mine.profile.avatarUrl == uploaded.profile.avatarUrl, 'own profile');
    check(
      public.profile.avatarUrl == uploaded.profile.avatarUrl,
      'public profile',
    );
    final http = HttpClient();
    try {
      final response = await (await http.getUrl(
        Uri.parse(uploaded.profile.avatarUrl),
      )).close();
      check(response.statusCode == 200, 'public avatar is readable');
      check(
        response.headers.contentType?.mimeType == 'image/jpeg',
        'public thumbnail MIME',
      );
      final downloaded = await response.fold<List<int>>(
        [],
        (all, b) => all..addAll(b),
      );
      check(
        downloaded.isNotEmpty && downloaded.length <= 1 << 20,
        'public thumbnail size',
      );
      final ref = media.DownloadRequest(
        avatarUserId: uploaded.profile.id,
        resourceId: uploaded.profile.avatarFileId,
      );
      final original = (await call(
        core,
        'media/Get',
        ref,
        media.AssetResponse.fromBuffer,
      )).asset;
      check(
        original.fileContentType == (isGif ? 'image/gif' : 'image/png') &&
            original.fileSize.toInt() == bytes.length &&
            original.fileSha256 == sha256.convert(bytes).toString() &&
            original.fileUrl != uploaded.profile.avatarUrl,
        'private original metadata',
      );
      final anonymous = await (await http.getUrl(
        Uri.parse(original.fileUrl),
      )).close();
      check(anonymous.statusCode == 403, 'original access requires header');
      await anonymous.drain<void>();
      final plain = <int>[];
      for (var i = 0; plain.length < bytes.length; i++) {
        final chunk = await call(
          core,
          'media/DownloadChunk',
          media.DownloadChunkRequest(resource: ref, index: Int64(i)),
          media.ChunkResponse.fromBuffer,
        );
        check(chunk.data.isNotEmpty, 'original frame');
        plain.addAll(chunk.data);
      }
      check(
        sha256.convert(plain) == sha256.convert(bytes),
        'decrypted avatar bytes',
      );
    } finally {
      http.close(force: true);
    }
    await core.close();
    core = await NativeCore.open(args[0], gateway, statePath);
    final reopened = await call(
      core,
      'runtime/Snapshot',
      Empty(),
      RuntimeState.fromBuffer,
    );
    check(
      reopened.session.profile.avatarUrl == uploaded.profile.avatarUrl,
      'avatar persisted across reopen',
    );
    stdout.writeln(
      'PASS: native avatar upload, public download, profile preservation and reopen',
    );
    stdout.writeln(
      'Isolated account ID: ${uploaded.profile.id}; state: $statePath',
    );
  } finally {
    await core.close();
  }
}
