import 'package:material_ui/material_ui.dart';

import '../core/chat_model.dart';
import '../core/media_transfers.dart';
import '../core/social.dart';
import '../generated/user/api.pb.dart' as user;
import '../l10n/strings.dart';
import 'account_page.dart';
import 'avatar_crop.dart';
import 'avatar_editor.dart';
import 'progress_ring.dart';
import 'proxy_scope.dart';
import 'avatar_image.dart';
import 'theme.dart';

const _colors = {
  'mint': [Color(0xff06997b), Color(0xff63d9b3)],
  'blue': [Color(0xff2665a7), Color(0xff6dc7e6)],
  'sunset': [Color(0xffc16072), Color(0xffffc597)],
  'violet': [Color(0xff705bb9), Color(0xffc5a4f2)],
};

ImageProvider? _image(BuildContext context, String url) {
  final uri = Uri.tryParse(url);
  if (uri == null || !['https', 'http'].contains(uri.scheme)) return null;
  return ProxyScope.publicImage(context, url, uri);
}

class ProfileBanner extends StatelessWidget {
  final user.ProfileBackground background;
  final Widget? child;
  const ProfileBanner(this.background, {super.key, this.child});
  @override
  Widget build(BuildContext context) {
    final colors =
        _colors[background.palette] ?? [context.air.mint, context.air.selected];
    final image = _image(context, background.previewUrl);
    return AspectRatio(
      aspectRatio: 2.5,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: colors,
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (image != null)
              Image(
                image: image,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              )
            else if (background.pattern.isNotEmpty)
              CustomPaint(painter: _Pattern(background.pattern)),
            ?child,
          ],
        ),
      ),
    );
  }
}

class _Pattern extends CustomPainter {
  final String pattern;
  _Pattern(this.pattern);
  @override
  void paint(Canvas canvas, Size size) {
    final circles = pattern == 'bubbles';
    final step = circles ? 52.0 : 32.0;
    final p = Paint()..color = Colors.white.withValues(alpha: .24);
    for (double y = 10; y < size.height; y += step) {
      for (double x = 10; x < size.width; x += step) {
        p.style = circles ? PaintingStyle.stroke : PaintingStyle.fill;
        canvas.drawCircle(Offset(x, y), circles ? 8 : 1.6, p);
        p.style = PaintingStyle.fill;
        canvas.drawCircle(
          Offset(x + step / 2, y + step / 2),
          circles ? 5 : 1.3,
          p,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_Pattern old) => old.pattern != pattern;
}

void viewProfileImage(
  BuildContext context,
  String title,
  String url, {
  int? userId,
}) {
  final image = _image(context, url);
  if (image == null) return;
  final repository = userId == null ? null : ProxyScope.images(context);
  openAccountPage<void>(
    context,
    (ctx) => AccountPage(
      title: Text(title),
      edge: true,
      content: InteractiveViewer(
        maxScale: 5,
        child: Center(
          child: repository != null
              ? AvatarPicture(
                  repository: repository,
                  userId: userId,
                  url: url,
                  edge: 0,
                  fallback: const Icon(Icons.person),
                )
              : Image(
                  image: image,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) =>
                      const Icon(Icons.broken_image_outlined),
                ),
        ),
      ),
    ),
  );
}

Future<void> editBackground(BuildContext context, ChatModel model) =>
    openAccountPage<void>(context, (_) => BackgroundEditor(model: model));

class BackgroundEditor extends StatefulWidget {
  final ChatModel model;
  const BackgroundEditor({super.key, required this.model});
  @override
  State<BackgroundEditor> createState() => _BackgroundEditorState();
}

class _BackgroundEditorState extends State<BackgroundEditor> {
  late final api = SocialSession(widget.model);
  late user.ProfileBackground bg =
      widget.model.state.session.profile.background;
  AvatarCrop? crop;
  String? error, requestId, uploaded;
  Rect? pendingRect;
  bool busy = false;
  double? progress;
  @override
  void dispose() {
    crop?.dispose();
    super.dispose();
  }

  void choose(user.ProfileBackground preset) {
    setState(() {
      crop?.dispose();
      crop = null;
      requestId = null;
      uploaded = null;
      pendingRect = null;
      error = null;
      bg = preset;
    });
  }

  Future<void> pick() async {
    final l = context.l10n;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      api.check();
      final f = await pickAvatarImage(context);
      if (!mounted || f == null || !api.current) return;
      final result = await readBackgroundCrop(f, l);
      if (!mounted || !api.current) {
        result.dispose();
        return;
      }
      choose(user.ProfileBackground());
      crop = result;
    } catch (e) {
      if (mounted) error = l.errorText(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> save() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
      progress = null;
    });
    try {
      api.check();
      final source = crop;
      var update = bg;
      if (source != null) {
        if (pendingRect != source.rect) {
          pendingRect = source.rect;
          requestId = newMessageId();
          uploaded = null;
        }
        if (uploaded == null) {
          final bytes = await source.encode(context.l10n);
          if (!mounted || !api.current) return;
          uploaded = await widget.model.media.uploadBackground(
            bytes,
            requestId!,
            (fraction) {
              if (mounted) setState(() => progress = fraction);
            },
          );
        }
        api.check();
        update = user.ProfileBackground(fileId: uploaded);
      }
      await widget.model.saveBackground(update);
      if (mounted && api.current) Navigator.pop(context);
    } catch (e) {
      if (mounted) error = context.l10n.errorText(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final palettes = {
      'mint': l.mintBackground,
      'blue': l.blueBackground,
      'sunset': l.sunsetBackground,
      'violet': l.violetBackground,
    };
    final patterns = {
      '': l.plainPattern,
      'bubbles': l.bubblePattern,
      'stars': l.starPattern,
    };
    return PopScope(
      canPop: !busy,
      child: AccountPage(
        title: Text(l.profileBackground),
        scrollable: true,
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (crop != null)
              AvatarCropView(crop: crop!, edge: double.infinity, enabled: !busy)
            else
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: ProfileBanner(bg),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
              child: Row(
                children: [
                  Avatar(
                    widget.model.myName,
                    userId: widget.model.myId,
                    url: widget.model.state.session.profile.avatarUrl,
                    size: 48,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      widget.model.myName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            Row(
              children: [
                for (final entry in palettes.entries)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Semantics(
                        selected: entry.key == bg.palette,
                        button: true,
                        child: Tooltip(
                          message: entry.value,
                          child: Material(
                            borderRadius: BorderRadius.circular(10),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: busy
                                  ? null
                                  : () => choose(
                                      user.ProfileBackground(
                                        palette: entry.key,
                                        pattern: bg.pattern,
                                      ),
                                    ),
                              child: Ink(
                                height: 50,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: _colors[entry.key]!,
                                  ),
                                ),
                                child: entry.key == bg.palette
                                    ? const Icon(
                                        Icons.check,
                                        color: Colors.white,
                                      )
                                    : null,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            if (palettes.containsKey(bg.palette))
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                children: [
                  for (final entry in patterns.entries)
                    ChoiceChip(
                      label: Text(entry.value),
                      selected: bg.pattern == entry.key,
                      onSelected: busy
                          ? null
                          : (_) => choose(
                              user.ProfileBackground(
                                palette: bg.palette,
                                pattern: entry.key,
                              ),
                            ),
                    ),
                ],
              ),
            TextButton.icon(
              onPressed: busy ? null : pick,
              icon: const Icon(Icons.photo_library_outlined),
              label: Text(l.profilePhoto),
            ),
            Text(
              l.backgroundVisibility,
              style: TextStyle(color: context.air.secondary),
            ),
            if (error != null)
              Text(
                error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            if (busy)
              Center(
                child: ProgressRing(label: l.saving, value: progress),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: busy
                ? null
                : () => choose(user.ProfileBackground(palette: 'default')),
            child: Text(l.resetBackground),
          ),
          FilledButton(
            onPressed: busy || crop == null && bg.palette.isEmpty ? null : save,
            child: Text(l.saveBackground),
          ),
        ],
      ),
    );
  }
}
