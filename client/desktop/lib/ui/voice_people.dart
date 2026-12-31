part of 'group_voice.dart';

// Refresh only when the roster changes. Level events, the room heartbeat and
// the elapsed-time clock must not issue a fresh directory lookup.
class _Photos extends StatefulWidget {
  const _Photos({
    required this.voice,
    required this.room,
    required this.builder,
    this.only,
  });
  final GroupVoiceController voice;
  final GroupVoice room;
  final Iterable<VoiceMember>? only;
  final Widget Function(BuildContext, Map<Int64, String>) builder;
  @override
  State<_Photos> createState() => _PhotosState();
}

class _PhotosState extends State<_Photos> {
  String key = '';
  late Future<Map<Int64, String>> future;
  @override
  Widget build(BuildContext context) {
    final ids =
        (widget.only ?? widget.room.members).map((m) => m.userId).toList()
          ..sort();
    final next = '${widget.room.callId}/${ids.join(",")}';
    if (next != key) {
      key = next;
      future = widget.voice.photos(widget.room.groupId, ids);
    }
    return FutureBuilder(
      future: future,
      builder: (context, snap) =>
          widget.builder(context, snap.data ?? const {}),
    );
  }
}

class _CallImage extends ProxyAvatarImage {
  _CallImage(GroupVoiceController v, Int64 id, String url)
    : request = GroupVoiceRequest(
        groupId: v.groupId,
        callId: v.callId,
        targetId: id,
      ),
      super(v.core, 'voice-${v.callId}', url);
  final GroupVoiceRequest request;
  static int _fetches = 0;
  static final _waiting = Queue<Completer<void>>();
  @override
  Future<Uint8List> fetch() async {
    // Leave IPC slots for media control when scrolling rapidly through 50 photos.
    if (_fetches >= 4) {
      final ready = Completer<void>();
      _waiting.add(ready);
      await ready.future;
    } else {
      _fetches++;
    }
    try {
      final bytes = await core.invoke('local/GroupVoiceAvatar', request);
      return Uint8List.fromList(RuntimeAvatarResponse.fromBuffer(bytes).data);
    } finally {
      if (_waiting.isEmpty) {
        _fetches--;
      } else {
        _waiting.removeFirst().complete();
      }
    }
  }
}

class _Face extends StatelessWidget {
  const _Face(this.voice, this.id, this.name, this.url, this.size);
  final GroupVoiceController voice;
  final Int64 id;
  final String name;
  final String? url;
  final double size;
  @override
  Widget build(BuildContext context) {
    final image = voice.callWindow && url != null && url!.isNotEmpty
        ? Image(
            image: Avatar.thumbnail(
              _CallImage(voice, id, url!),
              size * MediaQuery.devicePixelRatioOf(context),
            ),
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Avatar(name, size: size),
          )
        : Avatar(name, userId: id, url: url, size: size);
    return ClipOval(child: image);
  }
}

class _PreviewFaces extends StatelessWidget {
  const _PreviewFaces(this.voice, this.room);
  final GroupVoiceController voice;
  final GroupVoice room;
  @override
  Widget build(BuildContext context) {
    final members = room.members.take(3).toList();
    if (members.isEmpty) return const SizedBox.shrink();
    return _Photos(
      voice: voice,
      room: room,
      only: members,
      builder: (_, photos) => SizedBox(
        width: members.length * 16.0 + 9,
        height: 25,
        child: Stack(
          children: [
            for (final (i, m) in members.indexed)
              Positioned(
                left: 16.0 * i,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: context.air.mint,
                    shape: BoxShape.circle,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(1.5),
                    child: _Face(voice, m.userId, m.name, photos[m.userId], 22),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Roster extends StatelessWidget {
  const _Roster(this.voice, this.list);
  final GroupVoiceController voice;
  final bool list;
  @override
  Widget build(BuildContext context) {
    final room = voice.active!.room;
    final members = room.members;
    return _Photos(
      voice: voice,
      room: room,
      builder: (ctx, photos) {
        Widget tile(VoiceMember m, double size) => _Member(
          voice,
          m,
          photos[m.userId],
          list,
          size,
          key: ValueKey(m.identity),
        );
        if (list) {
          return ListView.builder(
            key: const ValueKey('voice-list'),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            itemCount: members.length,
            itemBuilder: (_, i) => tile(members[i], 42),
          );
        }
        if (members.length == 1) {
          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  tile(members.first, 92),
                  const SizedBox(height: 12),
                  Text(
                    context.l10n.gvSoloJoin,
                    style: TextStyle(
                      fontSize: 13,
                      color: context.air.secondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (voice.active!.canRemind)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: FilledButton.tonalIcon(
                        onPressed: voice.connected
                            ? () => voice.showPicker(true)
                            : null,
                        style: FilledButton.styleFrom(
                          backgroundColor: context.air.mint,
                          foregroundColor: context.air.brand,
                        ),
                        icon: const Icon(LucideIcons.userRoundPlus, size: 18),
                        label: Text(context.l10n.gvInvite),
                      ),
                    ),
                ],
              ),
            ),
          );
        }
        final count = members.length;
        final rows = (count + 2) ~/ 3;
        return LayoutBuilder(
          builder: (context, box) {
            final edge = ((box.maxWidth - 40) / 3 - 24).clamp(46.0, 72.0);
            final height =
                edge + MediaQuery.textScalerOf(context).scale(14) * 1.5 + 24;
            final spacing = rows > 1
                ? ((box.maxHeight - rows * height) / (rows + 1)).clamp(
                    8.0,
                    28.0,
                  )
                : 0.0;
            final top =
                ((box.maxHeight - rows * height - (rows - 1) * spacing) / 2)
                    .clamp(0.0, 56.0);
            return ListView.builder(
              key: const ValueKey('voice-grid'),
              padding: EdgeInsets.fromLTRB(14, top, 14, 4),
              itemCount: rows,
              itemBuilder: (context, i) {
                final end = (i * 3 + 3).clamp(0, count);
                return Padding(
                  padding: EdgeInsets.only(bottom: i == rows - 1 ? 0 : spacing),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (int j = i * 3; j < end; j++)
                        SizedBox(
                          width: (box.maxWidth - 30) / 3,
                          child: tile(members[j], edge),
                        ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}

class _Member extends StatelessWidget {
  const _Member(this.v, this.m, this.url, this.list, this.size, {super.key});
  final GroupVoiceController v;
  final VoiceMember m;
  final String? url;
  final bool list;
  final double size;
  @override
  Widget build(BuildContext context) {
    final air = context.air;
    final l = context.l10n;
    final mine = m.userId == v.me;
    final name = mine ? l.gvSelf(m.name) : m.name;
    final mic = mine ? v.mic : m.mic;
    final talking =
        v.connected && !v.recovering && v.speaking.contains(m.identity);
    final status = talking
        ? l.gvSpeaking
        : !m.connected
        ? l.callConnecting
        : mic
        ? l.gvOpen
        : l.gvMuted;
    final icon = talking
        ? LucideIcons.audioLines
        : !m.connected
        ? LucideIcons.clock
        : mic
        ? LucideIcons.mic
        : LucideIcons.micOff;
    final title = Text(
      name,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: talking ? air.brand : air.ink,
      ),
    );
    final face = Container(
      margin: const EdgeInsets.all(4),
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: talking ? air.brand : Colors.transparent,
          width: 2,
        ),
        boxShadow: talking
            ? [
                BoxShadow(
                  color: air.brand.withValues(alpha: .12),
                  spreadRadius: 4,
                ),
              ]
            : null,
      ),
      child: _Face(v, m.userId, m.name, url, size),
    );
    if (list) {
      return Row(
        children: [
          face,
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                title,
                Text(
                  status,
                  style: TextStyle(
                    fontSize: 12,
                    color: talking ? air.brand : air.secondary,
                  ),
                ),
              ],
            ),
          ),
          Icon(icon, color: talking || mic ? air.brand : air.muted, size: 18),
        ],
      );
    }
    return Semantics(
      label: '$name, $status',
      excludeSemantics: true,
      child: Tooltip(
        message: '$name · $status',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              children: [
                face,
                Positioned(
                  bottom: 6,
                  right: 6,
                  child: Container(
                    width: 25,
                    height: 25,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: talking
                          ? const Color(0xff07865f)
                          : mic
                          ? air.surface
                          : const Color(0xff50605e),
                      border: Border.all(color: air.surface, width: 2),
                      boxShadow: const [
                        BoxShadow(color: Color(0x18000000), blurRadius: 5),
                      ],
                    ),
                    child: Icon(
                      icon,
                      size: 14,
                      color: mic && !talking ? air.brand : Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            title,
          ],
        ),
      ),
    );
  }
}

class _Reminders extends StatefulWidget {
  const _Reminders(this.voice);
  final GroupVoiceController voice;
  @override
  State<_Reminders> createState() => _RemindersState();
}

class _RemindersState extends State<_Reminders> {
  late Future<List<group.Member>> loading = widget.voice.candidates();
  String query = '';
  Int64? sending;
  VoiceIssue? issue;

  Future<void> send(Int64 id) async {
    if (sending != null) return;
    setState(() {
      sending = id;
      issue = null;
    });
    try {
      await widget.voice.remind(id);
    } catch (e) {
      if (mounted) setState(() => issue = voiceIssue(e));
    } finally {
      if (mounted) setState(() => sending = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.voice;
    final l = context.l10n;
    final air = context.air;
    final here = v.active!.room.members.map((m) => m.userId).toSet();
    final limit = !v.active!.canRemind || v.reminded.length >= 3;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      backgroundColor: air.surface,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380, maxHeight: 500),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: LayoutBuilder(
            builder: (context, box) => Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l.gvInvite,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: air.ink,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => v.showPicker(false),
                      child: Text(l.gvDone),
                    ),
                  ],
                ),
                if (box.maxHeight >= 300)
                  Text(
                    l.gvInviteInfo,
                    style: TextStyle(color: air.secondary, fontSize: 13),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                if (box.maxHeight > 150)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: TextField(
                      decoration: InputDecoration(
                        prefixIcon: const Icon(LucideIcons.search, size: 18),
                        hintText: l.searchFriends,
                        filled: true,
                        fillColor: air.soft,
                        isDense: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onChanged: (s) =>
                          setState(() => query = s.trim().toLowerCase()),
                    ),
                  ),
                Expanded(
                  child: FutureBuilder(
                    future: loading,
                    builder: (context, snap) {
                      if (snap.hasError) {
                        return Center(
                          child: TextButton.icon(
                            icon: const Icon(Icons.refresh),
                            onPressed: () =>
                                setState(() => loading = v.candidates()),
                            label: Text(l.retry),
                          ),
                        );
                      }
                      if (!snap.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final targets = snap.data!
                          .where(
                            (m) =>
                                m.userId != v.me &&
                                !here.contains(m.userId) &&
                                !m.isBot &&
                                '${m.card} ${m.name} ${m.userId}'
                                    .toLowerCase()
                                    .contains(query),
                          )
                          .toList();
                      if (targets.isEmpty) {
                        return Center(
                          child: Text(query.isEmpty ? l.gvNobody : l.roomEmpty),
                        );
                      }
                      return ListView.builder(
                        padding: EdgeInsets.zero,
                        itemCount: targets.length,
                        itemBuilder: (context, i) {
                          final m = targets[i];
                          final name = m.card.isNotEmpty ? m.card : m.name;
                          final sent = v.reminded.contains(m.userId);
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              children: [
                                _Face(v, m.userId, name, m.avatarUrl, 38),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (sent)
                                  Tooltip(
                                    message: l.gvSent,
                                    child: Icon(
                                      LucideIcons.check,
                                      color: air.brand,
                                    ),
                                  )
                                else if (sending == m.userId)
                                  const SizedBox.square(
                                    dimension: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                else
                                  TextButton(
                                    onPressed: limit || sending != null
                                        ? null
                                        : () => send(m.userId),
                                    child: Text(l.gvReminder),
                                  ),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
                if (box.maxHeight > 90)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      issue == null
                          ? l.gvSentCount(v.reminded.length)
                          : voiceText(context, issue!),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: issue == null
                            ? air.brand
                            : Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
