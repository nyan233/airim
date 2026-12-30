import 'package:material_ui/material_ui.dart';

import '../core/media_cache.dart';
import '../core/media_transfers.dart';
import '../l10n/strings.dart';
import 'account_page.dart';
import 'chat_thumbnail.dart';
import 'progress_ring.dart';

Future<void> showMediaCache(BuildContext context, MediaCache cache) =>
    openAccountPage<void>(context, (_) => _MediaCacheDialog(cache));

class _MediaCacheDialog extends StatefulWidget {
  final MediaCache cache;
  const _MediaCacheDialog(this.cache);

  @override
  State<_MediaCacheDialog> createState() => _MediaCacheDialogState();
}

class _MediaCacheDialogState extends State<_MediaCacheDialog> {
  final selected = <CacheKind>{};
  Map<CacheKind, CacheUsage>? usage;
  bool busy = true, error = false, confirming = false;
  int? freed;

  @override
  void initState() {
    super.initState();
    refresh();
  }

  int bytes(Iterable<CacheKind> kinds) =>
      kinds.fold(0, (sum, k) => sum + usage![k]!.bytes);

  Future<void> refresh({bool clear = false}) async {
    final size = clear ? bytes(selected) : 0;
    setState(() {
      busy = true;
      error = confirming = false;
      freed = null;
    });
    try {
      final cache = widget.cache;
      final failed = clear
          ? await cache.clear(
              selected,
              onRemoved: (file, kind) => evictChatImage(cache, file, kind),
            )
          : 0;
      usage = await cache.usage();
      error = failed > 0;
      if (clear) freed = (size - bytes(selected)).clamp(0, size);
    } catch (_) {
      error = true;
      usage = null;
    } finally {
      selected.clear();
      if (mounted) setState(() => busy = false);
    }
  }

  String title(CacheKind kind, AppLocalizations l) => switch (kind) {
    CacheKind.avatar => l.cacheAvatars,
    CacheKind.image => l.cacheImages,
    CacheKind.thumbnail => l.cachePreviews,
    CacheKind.audio => l.cacheAudio,
    CacheKind.video => l.video,
    CacheKind.file => l.file,
  };

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final data = usage;
    final available = CacheKind.values.where((k) => (data?[k]?.count ?? 0) > 0);
    final all = selected.length == available.length;
    return AccountPage(
      scrollable: true,
      title: Text(confirming ? l.cacheConfirm : l.mediaCache),
      content: SizedBox(
        width: 380,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (busy)
              Center(child: ProgressRing(label: l.mediaCache))
            else if (confirming) ...[
              Text(selected.map((k) => title(k, l)).join(' · ')),
              const SizedBox(height: 12),
              Text(
                l.cacheWarning,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ] else ...[
              if (data != null) ...[
                Text(
                  fileSize(bytes(data.keys)),
                  style: theme.textTheme.headlineMedium,
                ),
                const SizedBox(height: 6),
                Text(l.cacheScope, style: theme.textTheme.bodySmall),
                if (widget.cache.images != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      l.cacheAvatarExpiry(
                        fileSize(widget.cache.avatarDiskBytes),
                      ),
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                if (available.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 20),
                    child: Text(l.cacheEmpty),
                  )
                else ...[
                  for (final k in CacheKind.values)
                    CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: Text(title(k, l)),
                      subtitle: Text(
                        '${l.cacheItems(data[k]!.count)} · ${fileSize(data[k]!.bytes)}',
                      ),
                      value: selected.contains(k),
                      onChanged: data[k]!.count == 0
                          ? null
                          : (on) => setState(() {
                              if (on == true) {
                                selected.add(k);
                              } else {
                                selected.remove(k);
                              }
                            }),
                    ),
                  TextButton(
                    onPressed: () => setState(() {
                      if (all) {
                        selected.clear();
                      } else {
                        selected.addAll(available);
                      }
                    }),
                    child: Text(all ? l.cacheDeselect : l.cacheSelectAll),
                  ),
                ],
                if (freed != null && freed! > 0)
                  Text(
                    l.cacheCleared(fileSize(freed!)),
                    style: TextStyle(color: theme.colorScheme.primary),
                  ),
              ],
              if (error) ...[
                Text(
                  l.cacheError,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
                TextButton(onPressed: refresh, child: Text(l.retry)),
              ],
            ],
          ],
        ),
      ),
      actions: [
        if (confirming)
          TextButton(
            onPressed: () => setState(() => confirming = false),
            child: Text(l.cancel),
          ),
        if (!busy && available.isNotEmpty)
          FilledButton(
            style: confirming
                ? FilledButton.styleFrom(
                    backgroundColor: theme.colorScheme.error,
                  )
                : null,
            onPressed: selected.isEmpty
                ? null
                : confirming
                ? () => refresh(clear: true)
                : () => setState(() => confirming = true),
            child: Text(
              selected.isEmpty
                  ? l.cacheClear
                  : '${l.cacheClear} ${fileSize(bytes(selected))}',
            ),
          ),
      ],
    );
  }
}
