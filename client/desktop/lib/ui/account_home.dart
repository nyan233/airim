import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app_version.dart';
import '../core/chat_model.dart';
import '../core/social.dart';
import '../l10n/strings.dart';
import 'account_page.dart';
import 'appearance.dart';
import 'call_settings_dialog.dart';
import 'contact_discovery.dart';
import 'conversation_settings.dart';
import 'language.dart';
import 'media_cache_dialog.dart';
import 'notification_settings.dart';
import 'platform_media.dart';
import 'profile_background.dart';
import 'profile_card.dart';
import 'progress_ring.dart';
import 'proxy_dialog.dart';
import 'proxy_scope.dart';
import 'theme.dart';
import 'timeline.dart';
import 'user_settings.dart';

class _ResumeEdits extends StatelessWidget {
  final ChatModel model;
  const _ResumeEdits(this.model);
  @override
  Widget build(BuildContext context) {
    // A popped editor leaves the underlying page mounted. Re-evaluate
    // its draft when the route becomes current again.
    if (!(ModalRoute.isCurrentOf(context) ?? true) ||
        model.profileDraft == null) {
      return const SizedBox.shrink();
    }
    return ListTile(
      title: Text(context.l10n.profileDirty),
      trailing: TextButton(
        onPressed: () => showUserSettings(context, model),
        child: Text(context.l10n.profileContinue),
      ),
    );
  }
}

Future<void> showMyProfile(
  BuildContext context,
  ChatModel model, {
  bool preview = false,
}) => openAccountPage<void>(context, (_) => _MyProfile(model, preview));

class _MyProfile extends StatefulWidget {
  final ChatModel model;
  final bool preview;
  const _MyProfile(this.model, this.preview);
  @override
  State<_MyProfile> createState() => _MyProfileState();
}

class _MyProfileState extends State<_MyProfile> {
  ChatModel get m => widget.model;
  bool loading = false;
  bool picking = false;
  String? error;
  @override
  void initState() {
    super.initState();
    if (!widget.preview) refresh();
  }

  Future<void> refresh() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      await m.myProfile();
    } catch (e) {
      if (mounted) error = context.l10n.errorText(e);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> changePhoto() async {
    if (picking) return;
    picking = true;
    try {
      final saved = await changeProfilePhoto(context, m);
      if (saved && mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.avatarSaved)));
      }
    } catch (e) {
      if (mounted) setState(() => error = pickerErrorMessage(e, context.l10n));
    } finally {
      picking = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n, preview = widget.preview;
    return AccountPage(
      title: Text(preview ? l.profilePreview : l.myProfileTitle),
      trailing: preview
          ? null
          : TextButton(
              onPressed: () => showUserSettings(context, m),
              child: Text(l.profileEdit),
            ),
      edge: true,
      content: ListenableBuilder(
        listenable: m,
        builder: (context, _) {
          final p = m.state.session.profile;
          return ListView(
            children: [
              ProfileCard(
                p,
                editCover: preview ? null : () => editBackground(context, m),
              ),
              if (loading) Center(child: ProgressRing(label: l.loadingProfile)),
              if (error != null)
                ListTile(
                  title: Text(error!),
                  trailing: TextButton(
                    onPressed: refresh,
                    child: Text(l.retry),
                  ),
                ),
              if (p.gender.isNotEmpty)
                AccountGroup([
                  ListTile(
                    title: Text(l.gender),
                    trailing: Text(
                      {
                            'male': l.male,
                            'female': l.female,
                            'other': l.other,
                          }[p.gender] ??
                          p.gender,
                    ),
                  ),
                ]),
              if (!preview) ...[
                _ResumeEdits(m),
                AccountGroup([
                  AccountItem(LucideIcons.camera, l.changeAvatar, changePhoto),
                  AccountItem(
                    LucideIcons.qrCode,
                    l.myCode,
                    () => showMyQR(context, SocialSession(m)),
                  ),
                  AccountItem(
                    LucideIcons.eye,
                    l.profilePreview,
                    () => showMyProfile(context, m, preview: true),
                  ),
                ]),
              ],
              AccountGroup([
                AccountItem(
                  LucideIcons.compass,
                  l.myMoments,
                  () => openFriendTimeline(context, m, m.myId),
                ),
              ]),
              const SizedBox(height: 20),
            ],
          );
        },
      ),
    );
  }
}

class MePage extends StatelessWidget {
  final ChatModel model;
  final VoidCallback logout;
  final VoidCallback? switchAccount;
  const MePage({
    super.key,
    required this.model,
    required this.logout,
    this.switchAccount,
  });
  @override
  Widget build(BuildContext context) {
    final l = context.l10n, m = model;
    return ColoredBox(
      color: context.air.chat,
      child: ListView(
        key: const PageStorageKey('me'),
        children: [
          ProfileCard(
            m.state.session.profile,
            open: () => showMyProfile(context, m),
            qr: () => showMyQR(context, SocialSession(m)),
          ),
          _ResumeEdits(m),
          AccountGroup([
            AccountItem(
              LucideIcons.compass,
              l.myMoments,
              () => openFriendTimeline(context, m, m.myId),
            ),
            AccountItem(
              LucideIcons.image,
              l.profileBackground,
              () => editBackground(context, m),
              tint: Colors.blue,
            ),
          ]),
          AccountGroup([
            AccountItem(
              LucideIcons.userRound,
              l.editProfile,
              () => showUserSettings(context, m),
              tint: Colors.blue,
            ),
            AccountItem(
              LucideIcons.settings,
              l.settings,
              () => openAccountPage<void>(
                context,
                (_) => AccountPage(
                  title: Text(l.settings),
                  edge: true,
                  content: SettingsDirectory(
                    model: m,
                    logout: logout,
                    switchAccount: switchAccount,
                  ),
                ),
              ),
              tint: Colors.blueGrey,
            ),
          ]),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

typedef ChooseSection =
    void Function(String key, void Function(BuildContext context) open);

class SettingsDirectory extends StatelessWidget {
  final ChatModel model;
  final VoidCallback logout;
  final VoidCallback? switchAccount;
  final ChooseSection? choose;
  final String? selected;
  final bool personal;
  const SettingsDirectory({
    super.key,
    required this.model,
    required this.logout,
    this.switchAccount,
    this.choose,
    this.selected,
    this.personal = false,
  });
  @override
  Widget build(BuildContext context) {
    final m = model, l = context.l10n;
    Widget item(
      String key,
      IconData icon,
      String label,
      void Function(BuildContext) open, [
      Color? color,
    ]) => AccountItem(
      icon,
      label,
      () {
        if (choose == null) {
          open(context);
        } else {
          choose!(key, open);
        }
      },
      selected: key == selected,
      tint: color,
    );
    final appearance = context
        .dependOnInheritedWidgetOfExactType<AppearanceScope>();
    final language = LanguageScope.of(context);
    Widget current(String value) => Text(
      value,
      style: TextStyle(fontSize: 12, color: context.air.secondary),
    );
    return ListView(
      key: PageStorageKey(personal ? 'personal' : 'settings'),
      children: [
        if (personal) ...[
          AccountGroup([
            item(
              'me',
              LucideIcons.userRound,
              l.myProfileTitle,
              (ctx) => showMyProfile(ctx, m),
            ),
            item(
              'background',
              LucideIcons.image,
              l.profileBackground,
              (ctx) => editBackground(ctx, m),
              Colors.blue,
            ),
            item(
              'qr',
              LucideIcons.qrCode,
              l.myCode,
              (ctx) => showMyQR(ctx, SocialSession(m)),
            ),
            item(
              'moments',
              LucideIcons.compass,
              l.myMoments,
              (ctx) => openFriendTimeline(ctx, m, m.myId),
            ),
          ]),
        ] else ...[
          AccountGroup([
            item(
              'defaults',
              LucideIcons.lockKeyhole,
              l.chatDefaults,
              (ctx) => showChatDefaults(ctx, m),
              Colors.blue,
            ),
            item(
              'blocked',
              LucideIcons.ban,
              l.blockedContacts,
              (ctx) => showUserSettings(ctx, m, blacklist: true),
              Colors.redAccent,
            ),
          ], title: l.personalSettings),
          AccountGroup([
            if (m.notifications != null)
              item(
                'notifications',
                LucideIcons.bell,
                l.notifySettings,
                (ctx) => showNotificationSettings(ctx, m),
                Colors.orange,
              ),
            item(
              'video',
              LucideIcons.video,
              l.callVideoSettings,
              (ctx) => showCallSettings(ctx, m.calls.settings),
            ),
          ], title: l.callNotificationSettings),
          AccountGroup([
            if (appearance?.onChanged != null)
              AccountItem(
                LucideIcons.palette,
                l.appearanceTitle,
                () => showAppearance(context),
                trailing: current(switch (appearance!.mode) {
                  ThemeMode.light => l.lightMode,
                  ThemeMode.dark => l.darkMode,
                  ThemeMode.system => l.systemAppearance,
                }),
                tint: Colors.deepPurpleAccent,
              ),
            if (language?.onChanged != null)
              AccountItem(
                LucideIcons.languages,
                l.language,
                () => chooseLanguage(context),
                trailing: current(switch (language?.locale?.languageCode) {
                  'zh' => '简体中文',
                  'en' => 'English',
                  _ => l.systemLanguage,
                }),
                tint: Colors.blue,
              ),
            item(
              'media',
              Icons.storage_rounded,
              l.mediaCache,
              (ctx) => showMediaCache(ctx, m.media.cache),
              Colors.blue,
            ),
            if (ProxyScope.of(context) != null)
              item(
                'proxy',
                Icons.lan_outlined,
                l.proxyTitle,
                (ctx) => showProxySettings(ctx),
              ),
          ], title: l.clientGeneral),
          AccountGroup([
            AccountItem(
              Icons.sync,
              l.syncDirectory,
              () async {
                await m.sync();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        m.error == null
                            ? l.syncCompleted
                            : l.errorText(m.error!),
                      ),
                    ),
                  );
                }
              },
              trailing: Icon(
                m.online ? Icons.cloud_done_outlined : Icons.cloud_off_outlined,
                color: context.air.muted,
                size: 18,
              ),
            ),
            if (switchAccount != null)
              AccountItem(
                Icons.switch_account_outlined,
                l.switchAccount,
                switchAccount!,
                tint: Colors.deepPurpleAccent,
              ),
          ], title: l.connectionAccounts),
          AccountGroup([
            ListTile(
              onTap: logout,
              title: Center(
                child: Text(
                  l.signOut,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ),
          ]),
        ],
        Center(
          child: Text(
            appVersionLabel,
            style: TextStyle(fontSize: 12, color: context.air.muted),
          ),
        ),
        const SizedBox(height: 22),
      ],
    );
  }
}

Future<void> showAppearance(BuildContext context) async {
  final change = context
      .dependOnInheritedWidgetOfExactType<AppearanceScope>()
      ?.onChanged;
  final l = context.l10n;
  final choice = await showDialog<ThemeMode>(
    context: context,
    builder: (ctx) => SimpleDialog(
      title: Text(l.appearanceTitle),
      children: [
        for (final (mode, name) in [
          (ThemeMode.system, l.systemAppearance),
          (ThemeMode.light, l.lightMode),
          (ThemeMode.dark, l.darkMode),
        ])
          ListTile(title: Text(name), onTap: () => Navigator.pop(ctx, mode)),
      ],
    ),
  );
  if (choice != null && context.mounted) change?.call(choice);
}
