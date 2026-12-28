import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';

import '../core/media_transfers.dart';
import '../generated/message/api.pb.dart' as msg;
import '../l10n/strings.dart';

bool get usesMobileMediaPicker => Platform.isAndroid || Platform.isIOS;

String saveLabel(BuildContext context) =>
    usesMobileMediaPicker ? context.l10n.shareOrSave : context.l10n.saveAs;

/// Always export the authorized original, never the public thumbnail.
/// Only desktop saves have a confirmed destination.
Future<bool> exportAttachment(
  BuildContext anchor,
  Attachment attachment,
  Future<File> Function() original,
) async {
  if (attachment.key != null && attachment.kind == msg.Kind.KIND_IMAGE) {
    final confirmed = await showDialog<bool>(
      context: anchor,
      builder: (context) => AlertDialog(
        content: Text(context.l10n.privateImageExport),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(saveLabel(context)),
          ),
        ],
      ),
    );
    if (confirmed != true || !anchor.mounted) return false;
  }
  if (usesMobileMediaPicker) {
    final file = await original();
    if (!anchor.mounted) return false;
    await shareAttachmentFile(
      file,
      filename: attachment.filename,
      mime: attachment.mime,
      origin: shareOrigin(anchor),
    );
    return false;
  }
  final location = await getSaveLocation(suggestedName: attachment.filename);
  if (location == null || !anchor.mounted) return false;
  final source = await original();
  if (!anchor.mounted) return false;
  await XFile(source.path).saveTo(location.path);
  return true;
}

enum MediaSource { album, files }

Future<MediaSource?> chooseMediaSource(
  BuildContext context, {
  required String albumLabel,
  required String filesLabel,
  bool useRootNavigator = true,
}) => showModalBottomSheet<MediaSource>(
  context: context,
  useSafeArea: true,
  useRootNavigator: useRootNavigator,
  builder: (sheet) => SafeArea(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ListTile(
          leading: const Icon(Icons.photo_library_outlined),
          title: Text(albumLabel),
          onTap: () => Navigator.pop(sheet, MediaSource.album),
        ),
        ListTile(
          leading: const Icon(Icons.folder_open_outlined),
          title: Text(filesLabel),
          onTap: () => Navigator.pop(sheet, MediaSource.files),
        ),
      ],
    ),
  ),
);

String pickerErrorMessage(Object error, AppLocalizations l10n) {
  if (error is PlatformException && error.code.startsWith('photo_access')) {
    return l10n.photosDenied;
  }
  return l10n.pickerFailed;
}

/// Android may return a selection from a destroyed activity. Its original
/// account and conversation cannot be confirmed, so require a fresh selection.
Future<String?> interruptedPhotoSelection(
  ImagePicker picker,
  AppLocalizations l10n,
) async {
  try {
    final recovery = await picker.retrieveLostData();
    if (recovery.isEmpty) return null;
    if (recovery.exception case final error?) {
      return l10n.pickerIncomplete(pickerErrorMessage(error, l10n));
    }
  } catch (error) {
    return l10n.pickerRestoreFailed(pickerErrorMessage(error, l10n));
  }
  return l10n.pickerInterrupted;
}

Rect shareOrigin(BuildContext context) {
  final area = Offset.zero & MediaQuery.sizeOf(context);
  final object = context.findRenderObject();
  if (object is RenderBox && object.attached && object.hasSize) {
    final rect = (object.localToGlobal(Offset.zero) & object.size).intersect(
      area,
    );
    if (rect.isFinite && !rect.isEmpty) return rect;
  }
  return Rect.fromCenter(center: area.center, width: 1, height: 1);
}

Future<void> shareAttachmentFile(
  File source, {
  required String filename,
  required String mime,
  required Rect origin,
}) async {
  final safeName = filename
      .replaceAll(RegExp(r'[/\\\x00-\x1f\x7f]'), '_')
      .trim();
  final stagedName = safeName.isEmpty || safeName == '.' || safeName == '..'
      ? 'attachment${p.extension(source.path)}'
      : safeName;
  // Both platforms derive the presented filename from the file's actual path.
  final staging = await Directory.systemTemp.createTemp('airim-share-');
  try {
    final staged = await source.copy(p.join(staging.path, stagedName));
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(staged.path, mimeType: mime)],
        sharePositionOrigin: origin,
      ),
    );
  } finally {
    await staging.delete(recursive: true);
  }
}
