import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart';

import '../core/chat_model.dart';
import '../generated/contact/api.pb.dart' as contact;
import '../generated/user/api.pb.dart' as user;
import '../l10n/strings.dart';
import 'account_page.dart';
import 'avatar_editor.dart';
import 'platform_media.dart';
import 'theme.dart';

Future<void> showUserSettings(
  BuildContext context,
  ChatModel model, {
  bool blacklist = false,
}) => openAccountPage<void>(
  context,
  (ctx) => AccountPage(
    title: Text(blacklist ? ctx.l10n.blockedContacts : ctx.l10n.editProfile),
    content: blacklist
        ? BlacklistEditor(model: model)
        : ProfileEditor(model: model),
  ),
);

class ProfileEditor extends StatefulWidget {
  final ChatModel model;
  final AvatarPicker? pickAvatar;
  const ProfileEditor({super.key, required this.model, this.pickAvatar});
  @override
  State<ProfileEditor> createState() => _ProfileEditorState();
}

Future<bool> changeProfilePhoto(
  BuildContext context,
  ChatModel model, {
  AvatarPicker? picker,
}) async {
  final owner = model.myId, session = model.timelineSession;
  bool current() =>
      !model.disposed &&
      owner == model.myId &&
      identical(session, model.timelineSession);
  final pick = picker ?? () => pickAvatarImage(context);
  final file = await pick();
  if (file == null || !context.mounted || !current()) return false;
  final saved = await openAccountPage<bool>(
    context,
    (_) => AvatarEditor(
      initialFile: file,
      pick: pick,
      save: (bytes) {
        if (!current()) throw ClientIssue.accountSwitched;
        return model.uploadAvatar(bytes);
      },
    ),
  );
  return saved == true && current();
}

class _ProfileEditorState extends State<ProfileEditor> {
  final name = TextEditingController(),
      signature = TextEditingController(),
      mood = TextEditingController();
  String account = '', gender = '', avatarUrl = '';
  user.Profile? original;
  bool loading = true, saving = false, editingAvatar = false;
  String? error, notice;
  void remember([String? _]) {
    final base = original;
    if (base == null || loading) return;
    final delta = user.UpdateProfileRequest(
      name: name.text == base.name ? null : name.text,
      gender: gender == base.gender ? null : gender,
      signature: signature.text == base.signature ? null : signature.text,
      mood: mood.text == base.mood ? null : mood.text,
    );
    setState(() {
      widget.model.profileDraft =
          delta.hasName() ||
              delta.hasGender() ||
              delta.hasSignature() ||
              delta.hasMood()
          ? delta
          : null;
      notice = null;
    });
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
      final result = await widget.model.myProfile();
      if (!mounted) return;
      final draft = widget.model.profileDraft;
      name.text = draft?.hasName() == true ? draft!.name : result.profile.name;
      original = result.profile;
      signature.text = draft?.hasSignature() == true
          ? draft!.signature
          : result.profile.signature;
      mood.text = draft?.hasMood() == true ? draft!.mood : result.profile.mood;
      setState(() {
        account = result.account;
        gender = draft?.hasGender() == true
            ? draft!.gender
            : result.profile.gender;
        avatarUrl = result.profile.avatarUrl;
      });
    } catch (e) {
      if (mounted) setState(() => error = context.l10n.errorText(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> save() async {
    if (name.text.trim().isEmpty) {
      setState(() => error = context.l10n.nameRequired);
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
        original: original,
      );
      if (!mounted) return;
      widget.model.profileDraft = null;
      original = user.Profile(
        name: name.text.trim(),
        gender: gender,
        signature: signature.text.trim(),
        mood: mood.text.trim(),
      );
      setState(() => notice = context.l10n.profileSaved);
    } catch (e) {
      if (mounted) {
        setState(
          () => error = context.l10n.errorText(
            e,
            fallback: context.l10n.profileSaveFailed,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> editAvatar() async {
    if (loading || saving || editingAvatar) return;
    setState(() => editingAvatar = true);
    try {
      final saved = await changeProfilePhoto(
        context,
        widget.model,
        picker: widget.pickAvatar,
      );
      if (saved && mounted) {
        setState(() {
          avatarUrl = widget.model.state.session.profile.avatarUrl;
          notice = context.l10n.avatarSaved;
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
      return Center(
        child: CircularProgressIndicator(
          semanticsLabel: context.l10n.loadingProfile,
        ),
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
              TextButton(onPressed: load, child: Text(context.l10n.retry)),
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
                tooltip: context.l10n.changeAvatar,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(
                  width: 84,
                  height: 84,
                ),
                onPressed: loading || saving || editingAvatar
                    ? null
                    : editAvatar,
                icon: Avatar(
                  widget.model.myName,
                  userId: widget.model.myId,
                  url: avatarUrl,
                  size: 80,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.accountLabel(account),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: context.air.muted, fontSize: 13),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                      onPressed: loading || saving || editingAvatar
                          ? null
                          : editAvatar,
                      child: Text(context.l10n.changeAvatar),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            key: const ValueKey('profile-name'),
            onChanged: remember,
            controller: name,
            enabled: !saving,
            decoration: InputDecoration(labelText: context.l10n.displayName),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: gender,
            decoration: InputDecoration(labelText: context.l10n.gender),
            items: [
              DropdownMenuItem(
                value: '',
                child: Text(context.l10n.unspecified),
              ),
              DropdownMenuItem(value: 'male', child: Text(context.l10n.male)),
              DropdownMenuItem(
                value: 'female',
                child: Text(context.l10n.female),
              ),
              DropdownMenuItem(value: 'other', child: Text(context.l10n.other)),
            ],
            onChanged: saving
                ? null
                : (value) {
                    gender = value!;
                    remember();
                  },
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('profile-signature'),
            onChanged: remember,
            controller: signature,
            enabled: !saving,
            maxLines: 2,
            decoration: InputDecoration(labelText: context.l10n.bio),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('profile-mood'),
            onChanged: remember,
            controller: mood,
            enabled: !saving,
            decoration: InputDecoration(labelText: context.l10n.mood),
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
                child: Text(
                  notice!,
                  style: TextStyle(color: context.air.brand),
                ),
              ),
            ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            children: [
              if (widget.model.profileDraft != null)
                TextButton(
                  onPressed: saving || editingAvatar
                      ? null
                      : () {
                          widget.model.profileDraft = null;
                          load();
                        },
                  child: Text(context.l10n.profileDiscard),
                ),
              FilledButton(
                onPressed: saving || editingAvatar ? null : save,
                child: Text(
                  saving ? context.l10n.saving : context.l10n.saveProfile,
                ),
              ),
            ],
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
    return m.profiles['$id']?.name ?? context.l10n.userId(id);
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
      if (mounted) setState(() => error = context.l10n.errorText(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> change(Int64 id, bool value) async {
    if (value) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(context.l10n.blockQuestion(name(id))),
          content: Text(context.l10n.blockHint),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(context.l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(context.l10n.block),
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
      if (mounted) setState(() => error = context.l10n.errorText(e));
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
            title: Text(context.l10n.chooseBlocked),
            content: SizedBox(
              width: 400,
              height: 340,
              child: Column(
                children: [
                  TextField(
                    decoration: InputDecoration(
                      hintText: context.l10n.searchFriends,
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (v) => update(() => query = v.trim()),
                  ),
                  Expanded(
                    child: visible.isEmpty
                        ? Center(child: Text(context.l10n.noFriends))
                        : ListView.builder(
                            itemCount: visible.length,
                            itemBuilder: (_, i) {
                              final peer = visible[i].peerId;
                              return ListTile(
                                leading: Avatar(
                                  name(peer),
                                  userId: peer,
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
                child: Text(context.l10n.cancel),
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
              loading
                  ? context.l10n.loadingBlocked
                  : context.l10n.blockedCount(blocked.length),
              style: TextStyle(color: context.air.muted, fontSize: 13),
            ),
          ),
          TextButton.icon(
            onPressed: loading || busy ? null : add,
            icon: const Icon(Icons.person_add_disabled_outlined),
            label: Text(context.l10n.add),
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
        TextButton(
          onPressed: busy ? null : load,
          child: Text(context.l10n.reload),
        ),
      Expanded(
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : blocked.isEmpty
            ? Center(
                child: Text(
                  error == null
                      ? context.l10n.noneBlocked
                      : context.l10n.blockedListFailed,
                  style: TextStyle(color: context.air.muted),
                ),
              )
            : ListView.builder(
                itemCount: blocked.length,
                itemBuilder: (_, i) {
                  final id = blocked[i];
                  return ListTile(
                    leading: Avatar(
                      name(id),
                      userId: id,
                      url: m.profiles['$id']?.avatarUrl,
                    ),
                    title: Text(name(id)),
                    subtitle: Text('ID $id'),
                    trailing: TextButton(
                      onPressed: busy ? null : () => change(id, false),
                      child: Text(context.l10n.unblock),
                    ),
                  );
                },
              ),
      ),
    ],
  );
}
