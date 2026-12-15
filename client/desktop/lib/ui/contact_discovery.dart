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
      error = e.message ?? '无法打开摄像头或图片，请重试';
    } catch (e) {
      error = socialError(e);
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
      error = '请输入 1 至 32 个字符的名字';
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
    if (mounted && chat != null && api.current) Navigator.pop(context, chat);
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
        bytes = await const MethodChannel(
          'airim/contact_camera',
        ).invokeMethod<Uint8List>('capture');
      } else {
        final image = usesMobileMediaPicker
            ? await ImagePicker().pickImage(
                source: camera ? ImageSource.camera : ImageSource.gallery,
                maxWidth: 3000,
                maxHeight: 3000,
                requestFullMetadata: false,
              )
            : await openFile(
                acceptedTypeGroups: const [
                  XTypeGroup(
                    label: '二维码图片',
                    extensions: ['png', 'jpg', 'jpeg'],
                    uniformTypeIdentifiers: ['public.png', 'public.jpeg'],
                  ),
                ],
              );
        if (image == null) return;
        if (await image.length() > 8 * 1024 * 1024) {
          error = '请选择不超过 8 MB 的二维码图片';
          return;
        }
        bytes = await image.readAsBytes();
      }
      if (bytes != null) peer = await api.scan(bytes);
    });
    if (peer != null) await preview(peer!);
  }

  @override
  Widget build(BuildContext context) => SocialSheet(
    title: '添加朋友',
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
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: '搜索用户名字',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: busy ? null : () => search(),
                child: const Text('搜索'),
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
              label: const Text('我的二维码'),
            ),
            if (Platform.isWindows || Platform.isMacOS || usesMobileMediaPicker)
              TextButton.icon(
                onPressed: () => scan(true),
                icon: const Icon(Icons.qr_code_scanner),
                label: const Text('扫一扫'),
              ),
            TextButton.icon(
              onPressed: () => scan(false),
              icon: const Icon(Icons.image_outlined),
              label: const Text('识别图片'),
            ),
          ],
        ),
        Expanded(
          child: results.isEmpty
              ? SocialHint(
                  Icons.person_search_outlined,
                  busy
                      ? '正在查找…'
                      : name.isEmpty
                      ? '通过名字或个人二维码找到朋友'
                      : '没有找到匹配的用户',
                )
              : ListView(
                  padding: const EdgeInsets.all(10),
                  children: [
                    for (final p in results)
                      ListTile(
                        leading: Avatar(p.name, url: p.avatarUrl),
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
                        trailing: const Icon(Icons.chevron_right, color: muted),
                        onTap: () => preview(p.id),
                      ),
                    if (cursor.isNotEmpty)
                      TextButton(
                        onPressed: () => search(next: true),
                        child: const Text('加载更多'),
                      ),
                  ],
                ),
        ),
      ],
    ),
  );
}

Future<void> showMyQR(BuildContext context, SocialSession api) =>
    showDialog<void>(
      context: context,
      useRootNavigator: false,
      barrierDismissible: false,
      builder: (_) => _MyQR(api),
    );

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
        !await confirmSocial(context, '刷新二维码？', '刷新后，之前分享的二维码将立即失效。', '刷新')) {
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
      error = socialError(e);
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
        ).showSnackBar(const SnackBar(content: Text('二维码已保存')));
      }
    } catch (e) {
      if (mounted && widget.api.current) {
        error = e is PlatformException ? '无法保存或分享二维码，请重试' : socialError(e);
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final img = code;
    final p = widget.api.model.state.session.profile;
    return SocialSheet(
      title: '我的二维码',
      height: 494,
      busy: busy,
      error: error,
      actions: [
        TextButton(
          onPressed: () => load(img != null),
          child: Text(img == null ? '重试' : '刷新二维码'),
        ),
        if (img != null && Platform.isAndroid)
          TextButton(onPressed: save, child: const Text('保存图片')),
        if (img != null)
          FilledButton(
            onPressed: () => save(share: usesMobileMediaPicker),
            child: Text(usesMobileMediaPicker ? '分享图片' : '保存图片'),
          ),
      ],
      child: img == null
          ? const SizedBox()
          : ListView(
              padding: const EdgeInsets.all(18),
              children: [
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
                  '有效期至 ${DateTime.fromMillisecondsSinceEpoch(img.expiresAt.toInt() * 1000).toString().substring(0, 16)}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: muted, fontSize: 12),
                ),
              ],
            ),
    );
  }
}
