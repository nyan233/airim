import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:fixnum/fixnum.dart';
import 'package:flutter/foundation.dart' show SynchronousFuture, listEquals;
import 'package:material_ui/material_ui.dart';

import '../core/chat_model.dart';
import '../core/media_transfers.dart' show newMessageId;
import '../generated/client/runtime.pb.dart';
import '../generated/group/api.pb.dart' as g;
import '../l10n/strings.dart';
import 'adaptive_dialog.dart';
import 'avatar_editor.dart';
import 'group_invite_dialog.dart';
import 'progress_ring.dart';
import 'theme.dart';

String groupLabel(g.Member p) => p.card.isNotEmpty
    ? p.card
    : p.name.isNotEmpty
    ? p.name
    : 'ID ${p.userId}';
String groupRole(AppLocalizations l, g.Role r) => r == g.Role.ROLE_OWNER
    ? l.roomHost
    : r == g.Role.ROLE_ADMIN
    ? l.roomAdmin
    : l.roomRegular;

// Flutter coalesces requests for the same thumbnail. Keep neither the model
// nor the encoded file in its key, and never reuse it across memberships.
typedef _RoomPhotoKey = ({
  Object session,
  String id,
  Int64 joined,
  String file,
});

class _RoomPhoto extends ImageProvider<_RoomPhotoKey> {
  final ChatModel model;
  final _RoomPhotoKey key;

  _RoomPhoto(this.model, g.Group room)
    : key = (
        session: model.timelineSession,
        id: room.groupId,
        joined: room.self.joinedRevision,
        file: room.avatarFileId,
      );

  @override
  Future<_RoomPhotoKey> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(key);

  @override
  ImageStreamCompleter loadImage(
    _RoomPhotoKey key,
    ImageDecoderCallback decode,
  ) => MultiFrameImageStreamCompleter(codec: _load(decode), scale: 1);

  Future<ui.Codec> _load(ImageDecoderCallback decode) async {
    final bytes = await model.roomPhoto(key.id, key.file);
    return decode(await ui.ImmutableBuffer.fromUint8List(bytes));
  }

  @override
  bool operator ==(Object other) => other is _RoomPhoto && key == other.key;

  @override
  int get hashCode => key.hashCode;
}

class RoomAvatar extends StatelessWidget {
  final ChatModel model;
  final String id;
  final double size;
  const RoomAvatar(this.model, this.id, {super.key, required this.size});
  @override
  Widget build(BuildContext context) {
    final room = model.room(id);
    final fallback = Avatar(room?.name ?? '', size: size, group: true);
    if (room == null || room.avatarFileId.isEmpty) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * .22),
      child: Image(
        image: Avatar.thumbnail(
          _RoomPhoto(model, room),
          size * MediaQuery.devicePixelRatioOf(context),
        ),
        width: size,
        height: size,
        fit: BoxFit.cover,
        frameBuilder: (_, child, frame, _) => frame == null ? fallback : child,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}

Future<bool?> groupDetails(
  BuildContext context,
  ChatModel model,
  ConversationState chat, {
  Int64? member,
  bool photo = false,
}) => showDialog<bool>(
  context: context,
  builder: (context) => Align(
    alignment: Alignment.centerRight,
    child: SizedBox(
      width: usesMobileLayout(context) ? double.infinity : 368,
      child: _Details(model, chat, member, photo),
    ),
  ),
);

class _Details extends StatefulWidget {
  final ChatModel model;
  final ConversationState chat;
  final Int64? member;
  final bool photo;
  const _Details(this.model, this.chat, this.member, this.photo);
  @override
  State<_Details> createState() => _DetailsState();
}

class _DetailsState extends State<_Details> {
  ChatModel get m => widget.model;
  String get id => widget.chat.groupId;
  g.Group? get room => m.room(id);
  bool get admin => (room?.self.role.value ?? 0) >= g.Role.ROLE_ADMIN.value;
  final rows = <g.Member>[];
  Int64 after = Int64.ZERO;
  int version = 0;
  String query = '', filter = '';
  Timer? timer;
  bool busy = false, loading = false;
  Object? failure;
  late final account = m.myId;
  late final session = m.state.session.sessionToken;
  bool get current =>
      mounted &&
      !m.disposed &&
      m.myId == account &&
      session == m.state.session.sessionToken;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(load());
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    version++;
    super.dispose();
  }

  Future<void> load() async {
    await run(() async {
      await m.roomInfo(id);
      if (!current) return;
      if (widget.photo) {
        await profile(photo: true);
      }
      if (widget.member != null && current) {
        final result = await m.lookupMembers(id, [widget.member!]);
        if (current) {
          if (result.isEmpty) {
            setState(() => failure = StateError(context.l10n.roomGone));
            return;
          }
          await member(result.single);
        }
      }
      if (current) await m.loadPreferences(widget.chat);
    });
    if (current) await search();
  }

  Future<void> run(Future<void> Function() fn) async {
    if (!current || busy) return;
    setState(() {
      busy = true;
      failure = null;
    });
    try {
      await fn();
    } catch (e) {
      if (current) {
        setState(() => failure = e);
        try {
          await m.roomInfo(id);
        } catch (_) {}
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> search({bool more = false}) async {
    final turn = ++version;
    if (!current) return;
    setState(() {
      loading = true;
      if (!more) {
        rows.clear();
        after = Int64.ZERO;
      }
    });
    try {
      final page = await m.findMembers(
        id,
        query.trim(),
        after: after,
        role: filter == 'admin'
            ? g.Role.ROLE_ADMIN
            : filter == 'owner'
            ? g.Role.ROLE_OWNER
            : null,
        muted: filter == 'muted' ? true : null,
      );
      if (!current || turn != version) return;
      setState(() {
        rows.addAll(page.members);
        after = page.nextUserId;
      });
    } catch (e) {
      if (current && turn == version) setState(() => failure = e);
    } finally {
      if (current && turn == version) setState(() => loading = false);
    }
  }

  Future<bool> ask(String title, String body) async {
    final l = context.l10n;
    return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(title),
            content: Text(body),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(l.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(l.roomConfirm),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> update(g.UpdateRequest req) async {
    await m.updateRoom(
      req
        ..groupId = id
        ..requestId = newMessageId(),
    );
  }

  Future<void> member(g.Member p) async {
    final l = context.l10n;
    final me = room!.self;
    final can = me.role.value > p.role.value && !p.isBot;
    final label = '${groupLabel(p)} · ${p.userId}';
    final mute = p.muted ? l.roomAllow : l.roomBan;
    final promote = p.role == g.Role.ROLE_ADMIN ? l.roomDemote : l.roomPromote;
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(label),
        children: [
          ListTile(
            leading: Avatar(groupLabel(p), userId: p.userId, url: p.avatarUrl),
            title: Text(p.name.isEmpty ? groupLabel(p) : p.name),
            subtitle: Text(
              '${groupRole(l, p.role)} · ${p.muted
                  ? l.roomMuted
                  : room?.muted == true && p.role == g.Role.ROLE_MEMBER
                  ? l.roomEveryoneMuted
                  : l.roomSpeak}',
            ),
          ),
          if (can)
            for (final action in [
              mute,
              if (me.role == g.Role.ROLE_OWNER) promote,
              l.roomRemove,
            ])
              SimpleDialogOption(
                onPressed: () => Navigator.pop(ctx, action),
                child: Text(
                  action,
                  style: TextStyle(
                    color: action == l.roomRemove
                        ? Theme.of(ctx).colorScheme.error
                        : null,
                  ),
                ),
              ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l.close),
          ),
        ],
      ),
    );
    if (!current ||
        choice == null ||
        !await ask(
          choice,
          '${room?.name} · $label${choice == l.roomRemove ? "\n${l.roomLost}" : ""}',
        )) {
      return;
    }
    if (!current) return;
    if (choice == l.roomRemove) {
      await m.changeRoomMember(
        'group/RemoveMember',
        g.MemberRequest(
          groupId: id,
          userId: p.userId,
          expectedVersion: p.version,
          requestId: newMessageId(),
        ),
        id,
      );
    } else {
      await m.changeRoomMember(
        'group/SetMember',
        g.SetMemberRequest(
          groupId: id,
          userId: p.userId,
          expectedVersion: p.version,
          requestId: newMessageId(),
          muted: choice == mute ? !p.muted : null,
          role: choice == promote
              ? (p.role == g.Role.ROLE_ADMIN
                    ? g.Role.ROLE_MEMBER
                    : g.Role.ROLE_ADMIN)
              : null,
        ),
        id,
      );
    }
    if (current) await search();
  }

  Future<void> profile({bool photo = false}) async {
    if (!current || room == null) return;
    final g0 = room!;
    final req = await showDialog<g.UpdateRequest>(
      context: context,
      builder: (_) => _EditRoom(model: m, room: g0, photo: photo, admin: admin),
    );
    if (req != null && current) await update(req);
  }

  Future<void> editText(bool history) async {
    final l = context.l10n;
    final g0 = room!;
    final field = TextEditingController(
      text: history ? '${g0.newMemberHistoryLimit}' : g0.self.card,
    );
    final value = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) {
          final n = int.tryParse(field.text);
          final valid = history
              ? n != null &&
                    n >= 0 &&
                    n <= 0xffffffff &&
                    RegExp(r'^\d+$').hasMatch(field.text)
              : field.text.trim().isNotEmpty;
          void select(String value) => set(() => field.text = value);
          return AlertDialog(
            title: Text(history ? l.roomHistory : l.roomCard),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (history) Text(l.roomHistoryHint),
                  TextField(
                    controller: field,
                    onChanged: (_) => set(() {}),
                    keyboardType: history ? TextInputType.number : null,
                    maxLength: history ? 10 : 32,
                  ),
                  if (history)
                    Wrap(
                      children: [
                        for (final value in [0, 10, 100, 500])
                          TextButton(
                            onPressed: () => select('$value'),
                            child: Text(
                              value == 100
                                  ? '100 · ${l.roomDefault}'
                                  : '$value',
                            ),
                          ),
                      ],
                    )
                  else
                    TextButton(
                      onPressed: () => select(m.myName),
                      child: Text(l.roomAdopt),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(l.cancel),
              ),
              FilledButton(
                onPressed: valid
                    ? () => Navigator.pop(ctx, field.text.trim())
                    : null,
                child: Text(l.roomConfirm),
              ),
            ],
          );
        },
      ),
    );
    if (!current || value == null) return;
    if (history) {
      await update(
        g.UpdateRequest(
          expectedVersion: g0.profileVersion,
          newMemberHistoryLimit: int.parse(value),
        ),
      );
    } else {
      await m.changeRoomMember(
        'group/SetMyCard',
        g.CardRequest(
          groupId: id,
          card: value,
          expectedVersion: g0.self.version,
          requestId: newMessageId(),
        ),
        id,
      );
      await search();
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: m,
    builder: (context, _) {
      final l = context.l10n, g0 = room;
      final prefs = m.preferences['g:$id'];
      final n = g0?.hasNewMemberHistoryLimit() == true
          ? g0!.newMemberHistoryLimit
          : 100;
      return Scaffold(
        appBar: AppBar(
          title: Text(l.roomDetails),
          leading: IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back),
          ),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
            children: [
              if (busy && ModalRoute.of(context)?.isCurrent == true)
                Center(child: ProgressRing(label: l.loadingMembers)),
              if (failure != null)
                TextButton(
                  onPressed: busy ? null : load,
                  child: Text('${l.errorText(failure!)} · ${l.retry}'),
                ),
              if (g0 != null && current) ...[
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: InkWell(
                    onTap: () => run(() => profile(photo: true)),
                    child: Stack(
                      children: [
                        RoomAvatar(m, id, size: 54),
                        if (admin)
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: CircleAvatar(
                              radius: 10,
                              child: Icon(Icons.photo_camera, size: 14),
                            ),
                          ),
                      ],
                    ),
                  ),
                  title: Text(
                    g0.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    '${l.memberTotal(g0.memberCount.toInt())} · ${groupRole(l, g0.self.role)}',
                  ),
                  trailing: admin
                      ? IconButton(
                          tooltip: l.roomEdit,
                          onPressed: () => run(profile),
                          icon: const Icon(Icons.edit_outlined),
                        )
                      : null,
                ),
                if (g0.description.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(g0.description),
                  ),
                if (admin) ...[
                  const Divider(),
                  Text(l.roomMgmt),
                  ListTile(
                    title: Text(l.roomHistory),
                    trailing: Text(l.roomCount(n)),
                    onTap: () => run(() => editText(true)),
                  ),
                  SwitchListTile(
                    title: Text(l.roomMuteAll),
                    value: g0.muted,
                    onChanged: busy
                        ? null
                        : (v) => run(() async {
                            if (await ask(l.roomMuteAll, l.roomMuteAllHelp) &&
                                current) {
                              await update(
                                g.UpdateRequest(
                                  muted: v,
                                  expectedVersion: g0.profileVersion,
                                ),
                              );
                            }
                          }),
                  ),
                ],
                const Divider(),
                Row(
                  children: [
                    Expanded(
                      child: Text(l.memberTotal(g0.memberCount.toInt())),
                    ),
                    if (admin)
                      TextButton(
                        onPressed: () => run(() async {
                          await showDialog<void>(
                            context: context,
                            barrierDismissible: false,
                            builder: (_) => GroupInviteDialog(
                              model: m,
                              conversation: widget.chat,
                            ),
                          );
                          if (current) await search();
                        }),
                        child: Text(l.roomAdd),
                      ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        decoration: InputDecoration(
                          hintText: l.roomSearch,
                          prefixIcon: const Icon(Icons.search),
                        ),
                        onChanged: (v) {
                          query = v;
                          version++;
                          timer?.cancel();
                          timer = Timer(
                            const Duration(milliseconds: 180),
                            search,
                          );
                        },
                      ),
                    ),
                    PopupMenuButton<String>(
                      tooltip: l.search,
                      icon: const Icon(Icons.filter_list),
                      initialValue: filter,
                      onSelected: (v) {
                        filter = v;
                        search();
                      },
                      itemBuilder: (_) => [
                        for (final e in {
                          '': l.roomAll,
                          'owner': l.roomHost,
                          'admin': l.roomAdmin,
                          'muted': l.roomMuted,
                        }.entries)
                          PopupMenuItem(value: e.key, child: Text(e.value)),
                      ],
                    ),
                  ],
                ),
                if (!loading && rows.isEmpty) Text(l.roomEmpty),
                for (final p in rows)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Avatar(
                      groupLabel(p),
                      userId: p.userId,
                      url: p.avatarUrl,
                      size: 36,
                    ),
                    title: Text(
                      groupLabel(p),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text('ID ${p.userId}'),
                    trailing: Text(
                      p.muted ? l.roomMuted : groupRole(l, p.role),
                    ),
                    onTap: () => run(() => member(p)),
                  ),
                if (loading)
                  Center(child: ProgressRing(label: l.loadingMembers))
                else if (after > Int64.ZERO)
                  TextButton(
                    onPressed: () => search(more: true),
                    child: Text(l.roomMore),
                  ),
                const Divider(),
                Text(l.roomMine),
                ListTile(
                  title: Text(l.roomCard),
                  subtitle: Text(g0.self.card),
                  onTap: () => run(() => editText(false)),
                ),
                SwitchListTile(
                  title: Text(l.roomPin),
                  value: prefs?.pinned ?? false,
                  onChanged: busy
                      ? null
                      : (v) =>
                            run(() => m.roomPreference(widget.chat, pinned: v)),
                ),
                SwitchListTile(
                  title: Text(l.roomQuiet),
                  value: prefs?.muted ?? false,
                  onChanged: busy
                      ? null
                      : (v) =>
                            run(() => m.roomPreference(widget.chat, muted: v)),
                ),
                if (m.unread(widget.chat) > 0)
                  TextButton(
                    onPressed: () =>
                        run(() => m.markRead(widget.chat, all: true)),
                    child: Text(l.roomReadAll),
                  ),
                if (g0.self.role == g.Role.ROLE_OWNER)
                  Text(l.roomNoExit)
                else
                  TextButton(
                    onPressed: () => run(() async {
                      if (await ask(l.roomLeave, '${g0.name}\n${l.roomLost}') &&
                          current) {
                        await m.changeRoomMember(
                          'group/RemoveMember',
                          g.MemberRequest(
                            groupId: id,
                            userId: account,
                            expectedVersion: g0.self.version,
                            requestId: newMessageId(),
                          ),
                          id,
                          leaving: true,
                        );
                        if (context.mounted) Navigator.pop(context, true);
                      }
                    }),
                    child: Text(
                      l.roomLeave,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      );
    },
  );
}

class _EditRoom extends StatefulWidget {
  final ChatModel model;
  final g.Group room;
  final bool admin, photo;
  const _EditRoom({
    required this.model,
    required this.room,
    required this.admin,
    required this.photo,
  });
  @override
  State<_EditRoom> createState() => _EditRoomState();
}

class _EditRoomState extends State<_EditRoom> {
  late String name = widget.room.name, description = widget.room.description;
  String? file;
  Uint8List? preview;
  Future<void> pick() async {
    final selected = await pickAvatarImage(context);
    if (selected == null || !mounted) return;
    String? id;
    Uint8List? data;
    String? uploadId;
    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AvatarEditor(
        initialFile: selected,
        pick: () => pickAvatarImage(context),
        staticOnly: true,
        save: (bytes) async {
          if (!listEquals(data, bytes)) uploadId = newMessageId();
          final request = uploadId!;
          data = bytes;
          id = await widget.model.uploadRoomPhoto(
            widget.room.groupId,
            bytes,
            request,
          );
        },
      ),
    );
    if (ok == true && mounted) {
      setState(() {
        file = id;
        preview = data;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final edge = widget.photo ? 208.0 : 84.0;
    return AdaptiveDialog(
      title: Text(widget.photo ? l.roomAvatar : l.roomEdit),
      content: SizedBox(
        width: 340,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (file == '')
                Avatar(widget.room.name, size: edge, group: true)
              else if (preview != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(edge * .2),
                  child: Image.memory(preview!, width: edge, height: edge),
                )
              else
                RoomAvatar(widget.model, widget.room.groupId, size: edge),
              if (widget.admin)
                Wrap(
                  children: [
                    TextButton(onPressed: pick, child: Text(l.changeAvatar)),
                    if ((file ?? widget.room.avatarFileId).isNotEmpty)
                      TextButton(
                        onPressed: () => setState(() {
                          file = '';
                          preview = null;
                        }),
                        child: Text(l.roomReset),
                      ),
                  ],
                ),
              if (!widget.photo) ...[
                TextFormField(
                  initialValue: name,
                  maxLength: 80,
                  decoration: InputDecoration(labelText: l.roomName),
                  onChanged: (v) => setState(() => name = v),
                ),
                TextFormField(
                  initialValue: description,
                  maxLength: 500,
                  maxLines: 3,
                  decoration: InputDecoration(labelText: l.roomIntro),
                  onChanged: (v) => description = v,
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(widget.admin ? l.cancel : l.close),
        ),
        if (widget.admin && (!widget.photo || file != null))
          FilledButton(
            onPressed: name.trim().isEmpty
                ? null
                : () => Navigator.pop(
                    context,
                    g.UpdateRequest(
                      expectedVersion: widget.room.profileVersion,
                      avatarFileId: file,
                      name: widget.photo ? null : name,
                      description: widget.photo ? null : description,
                    ),
                  ),
            child: Text(l.roomConfirm),
          ),
      ],
    );
  }
}
