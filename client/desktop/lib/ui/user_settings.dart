import 'package:material_ui/material_ui.dart';
import 'package:fixnum/fixnum.dart';
import '../core/chat_model.dart';
import '../generated/contact/api.pb.dart' as contact;
import 'avatar_editor.dart';
import 'platform_media.dart';
import 'adaptive_dialog.dart';
import 'theme.dart';
import '../l10n/strings.dart';

Future<void> showUserSettings(
  BuildContext context,
  ChatModel model, {
  bool blacklist = false,
}) => showDialog<void>(
  context: context,
  useRootNavigator: !usesMobileLayout(context),
  builder: (_) => DefaultTabController(
    length: 2,
    initialIndex: blacklist ? 1 : 0,
    child: AdaptiveDialog(
      title: const Text('设置'),
      content: SizedBox(
        width: 500,
        height: 440,
        child: Column(
          children: [
            const TabBar(
              tabs: [
                Tab(text: '个人资料'),
                Tab(text: '黑名单管理'),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: TabBarView(
                children: [
                  ProfileEditor(model: model),
                  BlacklistEditor(model: model),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('关闭'),
        ),
      ],
    ),
  ),
);

class ProfileEditor extends StatefulWidget {
  final ChatModel model;
  final AvatarPicker? pickAvatar;
  const ProfileEditor({super.key, required this.model, this.pickAvatar});
  @override
  State<ProfileEditor> createState() => _ProfileEditorState();
}

class _ProfileEditorState extends State<ProfileEditor> {
  final name = TextEditingController(),
      signature = TextEditingController(),
      mood = TextEditingController();
  String account = '', gender = '', avatarUrl = '';
  bool loading = true, saving = false, editingAvatar = false;
  String? error, notice;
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
      final result = await widget.model.myProfile();
      if (!mounted) return;
      name.text = result.profile.name;
      signature.text = result.profile.signature;
      mood.text = result.profile.mood;
      setState(() {
        account = result.account;
        gender = result.profile.gender;
        avatarUrl = result.profile.avatarUrl;
      });
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> save() async {
    if (name.text.trim().isEmpty) {
      setState(() => error = '昵称不能为空');
      return;
    }
    setState(() {
      saving = true;
      error = null;
      notice = null;
    });
    try {
      await widget.model.updateProfile(
        name.text.trim(),
        gender,
        signature.text.trim(),
        mood.text.trim(),
      );
      if (mounted) setState(() => notice = '个人资料已保存');
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> editAvatar() async {
    if (loading || saving || editingAvatar) return;
    setState(() => editingAvatar = true);
    try {
      final pick = widget.pickAvatar ?? () => pickAvatarImage(context);
      final file = await pick();
      if (file == null || !mounted) return;
      final saved = await showDialog<bool>(
        context: context,
        useRootNavigator: false,
        barrierDismissible: false,
        builder: (_) => AvatarEditor(
          initialFile: file,
          pick: pick,
          save: widget.model.uploadAvatar,
        ),
      );
      if (saved == true && mounted) {
        setState(() {
          avatarUrl = widget.model.state.session.profile.avatarUrl;
          notice = '头像已保存';
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = pickerErrorMessage(e, context.l10n));
    } finally {
      if (mounted) setState(() => editingAvatar = false);
    }
  }

  @override
  void dispose() {
    name.dispose();
    signature.dispose();
    mood.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(
        child: CircularProgressIndicator(semanticsLabel: '正在加载个人资料'),
      );
    }
    if (account.isEmpty && error != null) {
      return Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                liveRegion: true,
                child: Text(
                  error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
              TextButton(onPressed: load, child: const Text('重试')),
            ],
          ),
        ),
      );
    }
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                tooltip: '更换头像',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(
                  width: 52,
                  height: 52,
                ),
                onPressed: loading || saving || editingAvatar
                    ? null
                    : editAvatar,
                icon: Avatar(widget.model.myName, url: avatarUrl, size: 48),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  '账号：$account',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: muted, fontSize: 13),
                ),
              ),
              TextButton(
                onPressed: loading || saving || editingAvatar
                    ? null
                    : editAvatar,
                child: const Text('更换头像'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            key: const ValueKey('profile-name'),
            controller: name,
            enabled: !saving,
            decoration: const InputDecoration(labelText: '昵称'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: gender,
            decoration: const InputDecoration(labelText: '性别'),
            items: const [
              DropdownMenuItem(value: '', child: Text('不设置')),
              DropdownMenuItem(value: 'male', child: Text('男')),
              DropdownMenuItem(value: 'female', child: Text('女')),
              DropdownMenuItem(value: 'other', child: Text('其他')),
            ],
            onChanged: saving
                ? null
                : (value) => setState(() => gender = value!),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('profile-signature'),
            controller: signature,
            enabled: !saving,
            maxLines: 2,
            decoration: const InputDecoration(labelText: '个性签名'),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('profile-mood'),
            controller: mood,
            enabled: !saving,
            decoration: const InputDecoration(labelText: '心情'),
          ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          if (notice != null)
            Semantics(
              liveRegion: true,
              child: Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(notice!, style: const TextStyle(color: green)),
              ),
            ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              onPressed: saving || editingAvatar ? null : save,
              child: Text(saving ? '正在保存…' : '保存资料'),
            ),
          ),
        ],
      ),
    );
  }
}

class BlacklistEditor extends StatefulWidget {
  final ChatModel model;
  const BlacklistEditor({super.key, required this.model});
  @override
  State<BlacklistEditor> createState() => _BlacklistEditorState();
}

class _BlacklistEditorState extends State<BlacklistEditor> {
  List<Int64> blocked = [];
  bool loading = true, busy = false;
  String? error;
  ChatModel get m => widget.model;
  String name(Int64 id) {
    for (final c in m.contacts) {
      if (c.peerId == id && c.remark.isNotEmpty) return c.remark;
    }
    return m.profiles['$id']?.name ?? '用户 $id';
  }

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
      final result = await m.blockedUsers();
      if (mounted) setState(() => blocked = result);
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> change(Int64 id, bool value) async {
    if (value) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('将 ${name(id)} 加入黑名单？'),
          content: const Text('拉黑后双方无法互发私聊消息，已读回执也不再共享。群聊不受影响。'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('加入黑名单'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await m.setBlocked(id, value);
      if (mounted) {
        setState(() {
          if (value) {
            blocked.add(id);
          } else {
            blocked.remove(id);
          }
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> add() async {
    final friends = m.contacts
        .where(
          (c) =>
              c.state == contact.State.STATE_ACCEPTED &&
              !blocked.contains(c.peerId) &&
              c.peerId != m.myId,
        )
        .toList();
    String query = '';
    final id = await showDialog<Int64>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) {
          final visible = friends
              .where(
                (c) => '${name(c.peerId)} ${c.peerId}'.toLowerCase().contains(
                  query.toLowerCase(),
                ),
              )
              .toList();
          return AlertDialog(
            title: const Text('选择要拉黑的好友'),
            content: SizedBox(
              width: 400,
              height: 340,
              child: Column(
                children: [
                  TextField(
                    decoration: const InputDecoration(
                      hintText: '搜索好友',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (v) => update(() => query = v.trim()),
                  ),
                  Expanded(
                    child: visible.isEmpty
                        ? const Center(child: Text('没有可选择的好友'))
                        : ListView.builder(
                            itemCount: visible.length,
                            itemBuilder: (_, i) {
                              final peer = visible[i].peerId;
                              return ListTile(
                                leading: Avatar(
                                  name(peer),
                                  url: m.profiles['$peer']?.avatarUrl,
                                ),
                                title: Text(name(peer)),
                                subtitle: Text('ID $peer'),
                                onTap: () => Navigator.pop(ctx, peer),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('取消'),
              ),
            ],
          );
        },
      ),
    );
    if (id != null && mounted) await change(id, true);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Expanded(
            child: Text(
              loading ? '正在加载黑名单…' : '已拉黑 ${blocked.length} 人',
              style: const TextStyle(color: muted, fontSize: 13),
            ),
          ),
          TextButton.icon(
            onPressed: loading || busy ? null : add,
            icon: const Icon(Icons.person_add_disabled_outlined),
            label: const Text('添加'),
          ),
        ],
      ),
      if (error != null)
        Semantics(
          liveRegion: true,
          child: Text(
            error!,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
      if (error != null)
        TextButton(onPressed: busy ? null : load, child: const Text('重新加载')),
      Expanded(
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : blocked.isEmpty
            ? Center(
                child: Text(
                  error == null ? '黑名单为空' : '暂时无法显示黑名单',
                  style: const TextStyle(color: muted),
                ),
              )
            : ListView.builder(
                itemCount: blocked.length,
                itemBuilder: (_, i) {
                  final id = blocked[i];
                  return ListTile(
                    leading: Avatar(
                      name(id),
                      url: m.profiles['$id']?.avatarUrl,
                    ),
                    title: Text(name(id)),
                    subtitle: Text('ID $id'),
                    trailing: TextButton(
                      onPressed: busy ? null : () => change(id, false),
                      child: const Text('解除拉黑'),
                    ),
                  );
                },
              ),
      ),
    ],
  );
}
