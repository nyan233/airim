import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../core/chat_model.dart';
import '../core/social.dart';
import '../generated/client/bindings.pb.dart';
import '../generated/client/runtime.pb.dart';
import '../generated/user/api.pb.dart' as user;
import '../l10n/strings.dart';
import 'account_page.dart';
import 'contact_camera.dart';
import 'contact_profile.dart';
import 'platform_media.dart';
import 'social_sheet.dart';
import 'theme.dart';

Future<ConversationState?> findFriend(BuildContext context, ChatModel model) {
  final api = SocialSession(model);
  return showDialog<ConversationState>(
    context: context,
    useRootNavigator: false,
    barrierDismissible: false,
    builder: (_) => _Discovery(api),
  );
}

class _Discovery extends StatefulWidget {
  final SocialSession api;
  const _Discovery(this.api);
  @override
  State<_Discovery> createState() => _DiscoveryState();
}

class _DiscoveryState extends State<_Discovery> {
  final query = TextEditingController();
  final results = <user.Profile>[];
  String? error;
  String cursor = '', name = '';
  bool busy = false;
  SocialSession get api => widget.api;
  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  Future<void> run(Future<void> Function() action) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
    } on PlatformException catch (e) {
      if (!mounted) return;
      error = switch (e.code) {
        'permission' || 'camera_access_denied' => context.l10n.cameraPermission,
        'camera' => context.l10n.cameraUnavailable,
        _ => context.l10n.cameraOrImageError,
      };
    } catch (e) {
      if (mounted) error = context.l10n.errorText(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> search({bool next = false}) => run(() async {
    if (!next) {
      name = query.text.trim();
      cursor = '';
      results.clear();
    }
    if (name.isEmpty || name.runes.length > 32) {
      error = context.l10n.nameLength;
      return;
    }
    final requestedName = name;
    final page = await api.search(requestedName, cursor);
    if (!mounted || query.text.trim() != requestedName) return;
    results.addAll(page.profiles);
    cursor = page.nextCursor;
  });
  Future<void> preview(Int64 id) async {
    if (!mounted || !api.current) return;
    final chat = await contactProfile(context, api.model, id, allowChat: true);
    if (!mounted || !api.current) return;
    if (chat != null) {
      Navigator.pop(context, chat);
      return;
    }
    final index = results.indexWhere((p) => p.id == id);
    final profile = api.model.profiles['$id'];
    if (index >= 0 && profile != null) {
      setState(() => results[index] = profile);
    }
  }

  Future<void> scan(bool camera) async {
    Int64? peer;
    await run(() async {
      if (camera && (Platform.isWindows || Platform.isAndroid)) {
        FocusManager.instance.primaryFocus?.unfocus();
        peer = await scanContactCamera(context, api);
        return;
      }
      Uint8List? bytes;
      if (camera && Platform.isMacOS) {
        bytes = await const MethodChannel('airim/contact_camera')
            .invokeMethod<Uint8List>('capture', {
              'title': context.l10n.scan,
              'hint': context.l10n.scanHint,
              'cancel': context.l10n.cancel,
            });
      } else {
        final image = usesMobileMediaPicker
            ? await ImagePicker().pickImage(
                source: camera ? ImageSource.camera : ImageSource.gallery,
                maxWidth: 3000,
                maxHeight: 3000,
                requestFullMetadata: false,
              )
            : await openFile(
                acceptedTypeGroups: [
                  XTypeGroup(
                    label: context.l10n.qrImage,
                    extensions: ['png', 'jpg', 'jpeg'],
                    uniformTypeIdentifiers: ['public.png', 'public.jpeg'],
                  ),
                ],
              );
        if (image == null) return;
        if (await image.length() > 8 * 1024 * 1024) {
          if (mounted) error = context.l10n.qrImageSize;
          return;
        }
        bytes = await image.readAsBytes();
      }
      if (bytes == null) return;
      try {
        peer = await api.scan(bytes);
      } catch (e) {
        if (mounted) {
          error = context.l10n.errorText(e, action: ErrorAction.scan);
        }
      }
    });
    if (peer != null) await preview(peer!);
  }

  @override
  Widget build(BuildContext context) => SocialSheet(
    title: context.l10n.addFriend,
    busy: busy,
    error: error,
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  autofocus: true,
                  controller: query,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => search(),
                  onChanged: (text) {
                    if (text.trim() != name) {
                      setState(() {
                        results.clear();
                        name = '';
                        cursor = '';
                        error = null;
                      });
                    }
                  },
                  decoration: InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: context.l10n.searchName,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: busy ? null : () => search(),
                child: Text(context.l10n.search),
              ),
            ],
          ),
        ),
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            TextButton.icon(
              onPressed: () => showMyQR(context, api),
              icon: const Icon(Icons.qr_code),
              label: Text(context.l10n.myCode),
            ),
            if (Platform.isWindows || Platform.isMacOS || usesMobileMediaPicker)
              TextButton.icon(
                onPressed: () => scan(true),
                icon: const Icon(Icons.qr_code_scanner),
                label: Text(context.l10n.scan),
              ),
            TextButton.icon(
              onPressed: () => scan(false),
              icon: const Icon(Icons.image_outlined),
              label: Text(context.l10n.scanImage),
            ),
          ],
        ),
        Expanded(
          child: results.isEmpty
              ? SocialHint(
                  Icons.person_search_outlined,
                  busy
                      ? context.l10n.searching
                      : name.isEmpty
                      ? context.l10n.findByNameOrCode
                      : context.l10n.noProfiles,
                )
              : ListView(
                  padding: const EdgeInsets.all(10),
                  children: [
                    for (final p in results)
                      ListTile(
                        leading: Avatar(p.name, userId: p.id, url: p.avatarUrl),
                        title: Text(
                          p.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: p.signature.isEmpty
                            ? null
                            : Text(
                                p.signature,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                        trailing: Icon(
                          Icons.chevron_right,
                          color: context.air.muted,
                        ),
                        onTap: () => preview(p.id),
                      ),
                    if (cursor.isNotEmpty)
                      TextButton(
                        onPressed: () => search(next: true),
                        child: Text(context.l10n.loadMore),
                      ),
                  ],
                ),
        ),
      ],
    ),
  );
}

Future<void> showMyQR(BuildContext context, SocialSession api) =>
    openAccountPage<void>(context, (_) => _MyQR(api));

class _MyQR extends StatefulWidget {
  final SocialSession api;
  const _MyQR(this.api);
  @override
  State<_MyQR> createState() => _MyQRState();
}

class _MyQRState extends State<_MyQR> {
  RuntimeContactImage? code;
  bool busy = false;
  String? error;
  @override
  void initState() {
    super.initState();
    load(false);
  }

  Future<void> load(bool refresh) async {
    if (busy) return;
    if (refresh &&
        !await confirmSocial(
          context,
          context.l10n.refreshCodeQuestion,
          context.l10n.refreshCodeHint,
          context.l10n.refresh,
        )) {
      return;
    }
    if (!mounted) return;
    setState(() {
      busy = true;
      error = null;
      code = null;
    });
    try {
      code = await widget.api.qr(refresh);
    } catch (e) {
      if (mounted) error = context.l10n.errorText(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> save({bool share = false}) async {
    if (busy || code == null) return;
    setState(() {
      busy = true;
      error = null;
    });
    const filename = 'AirIM-QR.png';
    try {
      widget.api.check();
      final png = Uint8List.fromList(code!.image);
      final file = XFile.fromData(png, mimeType: 'image/png', name: filename);
      if (share) {
        await SharePlus.instance.share(
          ShareParams(
            files: [file],
            fileNameOverrides: [filename],
            sharePositionOrigin: shareOrigin(context),
          ),
        );
        return;
      } else if (Platform.isAndroid) {
        if (!await saveContactQR(widget.api, png)) {
          return;
        }
      } else {
        final dest = await getSaveLocation(suggestedName: filename);
        if (dest == null || !mounted) return;
        widget.api.check();
        await file.saveTo(dest.path);
      }
      if (mounted && widget.api.current) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.qrSaved)));
      }
    } catch (e) {
      if (mounted && widget.api.current) {
        error = e is PlatformException
            ? context.l10n.qrSaveFailed
            : context.l10n.errorText(e);
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final img = code;
    final p = widget.api.model.state.session.profile;
    return AccountPage(
      title: Text(context.l10n.myCode),
      actions: [
        if (!busy) ...[
          TextButton(
            onPressed: () => load(img != null),
            child: Text(
              img == null ? context.l10n.retry : context.l10n.refreshCode,
            ),
          ),
          if (img != null && Platform.isAndroid)
            TextButton(onPressed: save, child: Text(context.l10n.saveImage)),
          if (img != null)
            FilledButton(
              onPressed: () => save(share: usesMobileMediaPicker),
              child: Text(
                usesMobileMediaPicker
                    ? context.l10n.shareImage
                    : context.l10n.saveImage,
              ),
            ),
        ],
      ],
      content: busy
          ? const Center(child: CircularProgressIndicator())
          : img == null
          ? Center(child: Text(error ?? ''))
          : ListView(
              padding: const EdgeInsets.all(18),
              children: [
                if (error != null)
                  Text(
                    error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                Center(
                  child: Text(
                    p.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Image.memory(
                  Uint8List.fromList(img.image),
                  height: 252,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.none,
                ),
                const SizedBox(height: 12),
                Text(
                  context.l10n.validUntil(
                    dateTimeLabel(
                      context,
                      DateTime.fromMillisecondsSinceEpoch(
                        img.expiresAt.toInt() * 1000,
                      ),
                    ),
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: context.air.muted, fontSize: 12),
                ),
              ],
            ),
    );
  }
}
