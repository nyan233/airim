import 'package:material_ui/material_ui.dart';
import 'package:fixnum/fixnum.dart';
import '../core/chat_model.dart';
import '../generated/client/runtime.pb.dart';
import '../generated/contact/api.pb.dart' as contact;
import 'theme.dart';
import 'adaptive_dialog.dart';

class GroupInviteDialog extends StatefulWidget {
  final ChatModel model;
  final ConversationState conversation;
  const GroupInviteDialog({
    super.key,
    required this.model,
    required this.conversation,
  });
  @override
  State<GroupInviteDialog> createState() => _GroupInviteDialogState();
}

class _GroupInviteDialogState extends State<GroupInviteDialog> {
  bool loading = true, sending = false;
  String query = '';
  String? error;
  Set<Int64> members = {}, selected = {};
  List<contact.Contact> friends = [];
  ChatModel get m => widget.model;
  String name(contact.Contact friend) => friend.remark.isNotEmpty
      ? friend.remark
      : m.profiles['${friend.peerId}']?.name ?? '用户 ${friend.peerId}';

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      await m.refresh(directory: true);
      final ids = await m.groupMemberIds(widget.conversation.groupId);
      if (!mounted) return;
      setState(() {
        members = ids;
        friends =
            m.contacts
                .where(
                  (f) =>
                      f.state == contact.State.STATE_ACCEPTED &&
                      f.peerId != m.myId &&
                      m.profiles['${f.peerId}']?.isBot != true,
                )
                .toList()
              ..sort((a, b) => name(a).compareTo(name(b)));
        selected.removeWhere(members.contains);
      });
    } catch (e) {
      if (mounted) setState(() => error = '加载好友和群成员失败：$e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> invite() async {
    setState(() {
      sending = true;
      error = null;
    });
    final failures = <String>[];
    for (final id in selected.toList()) {
      try {
        await m.invite(widget.conversation, '$id', refreshAfter: false);
        members.add(id);
        selected.remove(id);
      } catch (e) {
        failures.add('${name(friends.firstWhere((f) => f.peerId == id))}：$e');
      }
    }
    try {
      await m.refresh(directory: true);
    } catch (e) {
      failures.add('刷新群信息失败：$e');
    }
    if (!mounted) return;
    if (failures.isEmpty) {
      Navigator.pop(context);
    } else {
      setState(() {
        sending = false;
        error = failures.join('\n');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final visible = friends
        .where(
          (f) =>
              !members.contains(f.peerId) &&
              ('${name(f)} ${m.profiles['${f.peerId}']?.name ?? ''} ${f.peerId}')
                  .toLowerCase()
                  .contains(query.toLowerCase()),
        )
        .toList();
    return PopScope(
      canPop: !sending,
      child: AdaptiveDialog(
        title: const Text('邀请好友入群'),
        content: SizedBox(
          width: 440,
          height: 420,
          child: Column(
            children: [
              TextField(
                enabled: !loading && !sending,
                decoration: const InputDecoration(
                  hintText: '搜索好友昵称、备注或 ID',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (value) => setState(() => query = value.trim()),
              ),
              const SizedBox(height: 12),
              if (error != null)
                Semantics(
                  liveRegion: true,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    constraints: const BoxConstraints(maxHeight: 92),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: SingleChildScrollView(
                      child: Text(
                        error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onErrorContainer,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                ),
              Expanded(
                child: loading
                    ? const Center(
                        child: CircularProgressIndicator(
                          semanticsLabel: '正在加载好友和群成员',
                        ),
                      )
                    : error != null && friends.isEmpty
                    ? Center(
                        child: TextButton(
                          onPressed: load,
                          child: const Text('重新加载'),
                        ),
                      )
                    : visible.isEmpty
                    ? Center(
                        child: Text(
                          query.isNotEmpty
                              ? '没有匹配的好友'
                              : '暂无可邀请的好友\n已在群内的好友不会显示',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: muted, fontSize: 13),
                        ),
                      )
                    : ListView.builder(
                        itemCount: visible.length,
                        itemBuilder: (_, index) {
                          final f = visible[index];
                          return CheckboxListTile(
                            key: ValueKey('invite-friend-${f.peerId}'),
                            value: selected.contains(f.peerId),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 4,
                            ),
                            secondary: Avatar(
                              name(f),
                              size: 36,
                              url: m.profiles['${f.peerId}']?.avatarUrl,
                            ),
                            title: Text(
                              name(f),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              'ID ${f.peerId}',
                              style: const TextStyle(
                                color: muted,
                                fontSize: 12,
                              ),
                            ),
                            onChanged: sending
                                ? null
                                : (checked) => setState(() {
                                    if (checked == true) {
                                      selected.add(f.peerId);
                                    } else {
                                      selected.remove(f.peerId);
                                    }
                                  }),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: sending ? null : () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: loading || sending || selected.isEmpty ? null : invite,
            child: Text(sending ? '正在邀请…' : '邀请（${selected.length}）'),
          ),
        ],
      ),
    );
  }
}
