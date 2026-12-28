import 'package:material_ui/material_ui.dart';

import '../core/chat_model.dart';
import '../core/media_transfers.dart' show newMessageId;
import '../core/social.dart';
import '../generated/bot/api.pb.dart' as bot;
import '../generated/client/runtime.pb.dart';
import '../generated/user/api.pb.dart' as user;
import '../l10n/strings.dart';
import 'bot_permissions.dart';
import 'progress_ring.dart';
import 'social_sheet.dart';
import 'theme.dart';

ConversationState botConversation(bot.Installation item) => item.groupId.isEmpty
    ? ConversationState(peerId: item.peerId)
    : ConversationState(groupId: item.groupId);

typedef BotChoice = ({bot.Installation item, bool mention});

Future<BotChoice?> botHub(
  BuildContext context,
  ChatModel model, {
  ConversationState? chat,
}) {
  final api = SocialSession(model);
  return showDialog<BotChoice>(
    context: context,
    useRootNavigator: false,
    barrierDismissible: false,
    builder: (_) => _BotHub(api, chat),
  );
}

class _BotHub extends StatefulWidget {
  final SocialSession api;
  final ConversationState? chat;
  const _BotHub(this.api, this.chat);
  @override
  State<_BotHub> createState() => _BotHubState();
}

class _BotHubState extends State<_BotHub> {
  SocialSession get api => widget.api;
  ChatModel get model => api.model;
  late String group = widget.chat?.groupId ?? '';
  late int tab = widget.chat == null ? 0 : 1;
  final query = TextEditingController(), code = TextEditingController();
  String? error;
  String category = '';
  bool busy = false;
  List<bot.Bot> market = [];
  List<bot.Installation> installed = [];
  String get target => group.isEmpty
      ? context.l10n.myDirectChats
      : model.title(ConversationState(groupId: group), context.l10n);
  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    query.dispose();
    code.dispose();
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
    } catch (e) {
      if (mounted) error = context.l10n.errorText(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> load() => run(() async {
    installed = await api.installations(group);
    if (tab == 0) {
      market = await api.market(query.text);
      category = '';
    }
  });
  Future<void> preview({bot.Bot? listed, bot.Installation? current}) async {
    if (busy) return;
    final invitation = listed == null && current == null
        ? code.text.trim()
        : '';
    if (current == null && listed == null && invitation.isEmpty) {
      setState(() => error = context.l10n.enterBotCode);
      return;
    }
    bot.Bot? info;
    await run(() async {
      info =
          current?.bot ??
          (listed != null
              ? await api.details(listed.botId)
              : await api.invitation(invitation, group));
    });
    if (!mounted || info == null) return;
    final existing =
        current ??
        installed.where((i) => i.bot.botId == info!.botId).firstOrNull;
    final result = await showDialog<bot.Installation>(
      context: context,
      useRootNavigator: false,
      barrierDismissible: false,
      builder: (_) => BotPermissions(
        api: api,
        info: info!,
        group: group,
        target: target,
        invitation: invitation,
        installed: existing,
      ),
    );
    if (!mounted || result == null || !api.current) return;
    code.clear();
    if (group.isEmpty) {
      model.profiles['${result.peerId}'] = user.Profile(
        id: result.peerId,
        name: result.bot.name,
        avatarUrl: result.bot.avatarUrl,
        isBot: true,
      );
    }
    setState(() {
      tab = 1;
      installed = [
        result,
        ...installed.where((v) => v.installationId != result.installationId),
      ];
    });
    await model.run(() => model.refresh(directory: true));
    if (mounted && api.current && existing == null && widget.chat == null) {
      choose(result, false);
    }
  }

  void choose(bot.Installation i, bool mention) {
    if (!api.current) return;
    Navigator.pop(context, (item: i, mention: mention));
  }

  Future<void> remove(bot.Installation i) async {
    if (!await confirmSocial(
          context,
          context.l10n.removeBotQuestion,
          context.l10n.removeBotDetails(i.bot.name, target),
          context.l10n.remove,
        ) ||
        !mounted) {
      return;
    }
    await run(() async {
      await api.remove(i);
      installed = installed
          .where((v) => v.installationId != i.installationId)
          .toList();
      await model.run(() => model.refresh(directory: true));
    });
  }

  void selectTab(int next) {
    if (next == tab || busy) return;
    setState(() {
      tab = next;
      error = null;
      code.clear();
    });
    load();
  }

  @override
  Widget build(BuildContext context) {
    final privateChat = widget.chat != null && group.isEmpty;
    final rows = installed
        .where((i) => !privateChat || i.peerId == widget.chat!.peerId)
        .toList();
    return SocialSheet(
      title: privateChat ? context.l10n.botMenu : context.l10n.bots,
      busy: busy,
      height: 572,
      error: error,
      child: Column(
        children: [
          if (!privateChat) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 10, 6),
              child: Row(
                children: [
                  Icon(
                    Icons.chat_bubble_outline,
                    size: 17,
                    color: context.air.muted,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: widget.chat != null
                        ? Text(
                            target,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          )
                        : PopupMenuButton<String>(
                            tooltip: context.l10n.chooseBotChat,
                            onSelected: (value) {
                              setState(() {
                                group = value;
                                installed = [];
                                code.clear();
                              });
                              load();
                            },
                            itemBuilder: (_) => [
                              PopupMenuItem(
                                value: '',
                                child: Text(context.l10n.myDirectChats),
                              ),
                              for (final g in model.groups)
                                PopupMenuItem(
                                  value: g.groupId,
                                  child: Text(
                                    g.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                            child: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    target,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const Icon(Icons.expand_more),
                              ],
                            ),
                          ),
                  ),
                  IconButton(
                    onPressed: load,
                    tooltip: context.l10n.refreshBots,
                    icon: const Icon(Icons.refresh, size: 20),
                  ),
                ],
              ),
            ),
            SegmentedButton<int>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(value: 0, label: Text(context.l10n.botMarket)),
                ButtonSegment(
                  value: 1,
                  label: Text(context.l10n.installedBots),
                ),
                ButtonSegment(
                  value: 2,
                  label: Text(context.l10n.invitationCode),
                ),
              ],
              selected: {tab},
              onSelectionChanged: (s) => selectTab(s.first),
            ),
            const SizedBox(height: 10),
          ],
          Expanded(
            child: switch (tab) {
              0 => marketPage(),
              1 =>
                rows.isEmpty
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: SocialHint(
                              Icons.smart_toy_outlined,
                              context.l10n.noBots,
                            ),
                          ),
                          TextButton(
                            onPressed: load,
                            child: Text(context.l10n.reload),
                          ),
                        ],
                      )
                    : ListView(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        children: [
                          for (final i in rows)
                            _InstalledBot(
                              key: ValueKey(i.installationId),
                              api: api,
                              item: i,
                              chat: widget.chat != null,
                              choose: (mention) => choose(i, mention),
                              onEdit: () => preview(current: i),
                              onRemove: () => remove(i),
                            ),
                        ],
                      ),
              _ => ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  TextField(
                    controller: code,
                    autocorrect: false,
                    enableSuggestions: false,
                    obscureText: true,
                    onSubmitted: (_) => preview(),
                    decoration: InputDecoration(
                      labelText: context.l10n.botCode,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    context.l10n.botCodeHint,
                    style: TextStyle(color: context.air.muted),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () => preview(),
                    child: Text(context.l10n.previewBot),
                  ),
                ],
              ),
            },
          ),
        ],
      ),
    );
  }

  Widget marketPage() {
    final categories = market
        .map((v) => v.category)
        .where((v) => v.isNotEmpty)
        .toSet();
    final rows = market
        .where((b) => category.isEmpty || category == b.category)
        .toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
          child: TextField(
            controller: query,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => load(),
            decoration: InputDecoration(
              hintText: context.l10n.searchBots,
              suffixIcon: IconButton(
                icon: const Icon(Icons.search),
                tooltip: context.l10n.searchBots,
                onPressed: load,
              ),
            ),
          ),
        ),
        if (categories.isNotEmpty)
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              children: [
                for (final v in ['', ...categories])
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(v.isEmpty ? context.l10n.all : v),
                      selected: v == category,
                      onSelected: (_) => setState(() => category = v),
                    ),
                  ),
              ],
            ),
          ),
        Expanded(
          child: rows.isEmpty
              ? SocialHint(
                  Icons.smart_toy_outlined,
                  busy ? context.l10n.loading : context.l10n.noPublicBots,
                )
              : ListView.builder(
                  itemCount: rows.length,
                  itemBuilder: (_, index) {
                    final b = rows[index];
                    final existing = installed
                        .where((i) => i.bot.botId == b.botId)
                        .firstOrNull;
                    return ListTile(
                      leading: Avatar(b.name, url: b.avatarUrl),
                      title: Text(
                        b.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        '${b.merchant} · @${b.username}\n${b.description}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      isThreeLine: true,
                      trailing: Text(
                        existing == null
                            ? context.l10n.view
                            : context.l10n.installedBots,
                        style: TextStyle(color: context.air.brand),
                      ),
                      onTap: () => preview(listed: b, current: existing),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _InstalledBot extends StatefulWidget {
  final SocialSession api;
  final bot.Installation item;
  final bool chat;
  final ValueChanged<bool> choose;
  final VoidCallback onEdit, onRemove;
  const _InstalledBot({
    super.key,
    required this.api,
    required this.item,
    required this.chat,
    required this.choose,
    required this.onEdit,
    required this.onRemove,
  });
  @override
  State<_InstalledBot> createState() => _InstalledBotState();
}

class _InstalledBotState extends State<_InstalledBot> {
  bot.MenuResponse? menu;
  final args = TextEditingController();
  final ids = <(bool, String, String), String>{};
  bool busy = false;
  String? error, selected, notice;
  bot.Installation get item => widget.item;
  bool get enabled =>
      !item.bot.disabled && item.receiveMode != bot.ReceiveMode.NONE;
  @override
  void initState() {
    super.initState();
    if (widget.chat && item.groupId.isEmpty && enabled) load();
  }

  @override
  void didUpdateWidget(_InstalledBot old) {
    super.didUpdateWidget(old);
    if (old.item.receiveMode != item.receiveMode ||
        old.item.bot.disabled != item.bot.disabled) {
      menu = null;
      selected = null;
      args.clear();
      error = null;
    }
  }

  @override
  void dispose() {
    args.dispose();
    super.dispose();
  }

  Future<void> run(Future<void> Function() work) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
      notice = null;
    });
    try {
      await work();
    } catch (e) {
      if (mounted) error = context.l10n.errorText(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> load() => run(() async {
    selected = null;
    args.clear();
    menu = null;
    menu = await widget.api.interactions(item);
  });
  Future<void> invoke(String name, bool command) => run(() async {
    final value = command ? args.text.trim() : '';
    final key = (command, name, value);
    await widget.api.invoke(
      item,
      command: command,
      name: name,
      arguments: value,
      request: ids.putIfAbsent(key, newMessageId),
    );
    ids.remove(key);
    if (!mounted) return;
    notice = command
        ? context.l10n.commandSubmitted
        : context.l10n.actionSubmitted;
    selected = null;
    args.clear();
  });
  @override
  Widget build(BuildContext context) {
    final b = item.bot;
    final data = menu;
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 14, 6, 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Avatar(b.name, url: b.avatarUrl),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      b.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '@${b.username} · ${b.merchant}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: context.air.muted),
                    ),
                  ],
                ),
              ),
              if (busy) ProgressRing(label: context.l10n.loading),
              PopupMenuButton<String>(
                enabled: !busy,
                tooltip: context.l10n.manageBot,
                onSelected: (s) =>
                    s == 'edit' ? widget.onEdit() : widget.onRemove(),
                itemBuilder: (_) => [
                  if (!b.disabled)
                    PopupMenuItem(
                      value: 'edit',
                      child: Text(context.l10n.editPermissions),
                    ),
                  PopupMenuItem(
                    value: 'remove',
                    child: Text(context.l10n.removeBot),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            b.disabled
                ? context.l10n.botDisabled
                : '${receiveLabel(context, item.receiveMode)}${item.canSendMessage ? ' · ${context.l10n.canInitiate}' : ''}',
            style: TextStyle(color: context.air.muted, fontSize: 13),
          ),
          Wrap(
            children: [
              if (!widget.chat && !b.disabled)
                TextButton(
                  onPressed: busy ? null : () => widget.choose(false),
                  child: Text(context.l10n.openChat),
                ),
              if (widget.chat && enabled)
                TextButton(
                  onPressed: busy ? null : () => widget.choose(true),
                  child: Text(context.l10n.mentionBot),
                ),
              if (enabled)
                TextButton(
                  onPressed: busy ? null : load,
                  child: Text(
                    data == null
                        ? context.l10n.botCommands
                        : context.l10n.refreshMenu,
                  ),
                ),
            ],
          ),
          if (error != null)
            Text(
              error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          if (notice != null)
            Text(notice!, style: TextStyle(color: context.air.brand)),
          if (enabled && data != null) ...[
            if (data.commands.isEmpty && data.menu.isEmpty)
              Text(
                context.l10n.noCommands,
                style: TextStyle(color: context.air.muted),
              ),
            for (final command in data.commands)
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                enabled: !busy,
                selected: selected == command.name,
                title: Text('/${command.name}'),
                subtitle: Text(command.description),
                onTap: () => setState(() {
                  args.clear();
                  selected = command.name;
                  notice = null;
                }),
              ),
            if (selected != null)
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: args,
                      enabled: !busy,
                      onSubmitted: (_) => invoke(selected!, true),
                      decoration: InputDecoration(
                        labelText: context.l10n.commandArgs(selected!),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: busy ? null : () => invoke(selected!, true),
                    child: Text(context.l10n.runCommand),
                  ),
                ],
              ),
            Wrap(
              spacing: 6,
              children: [
                for (final button in data.menu)
                  OutlinedButton(
                    onPressed: busy ? null : () => invoke(button.value, false),
                    child: Text(button.title),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          const Divider(),
        ],
      ),
    );
  }
}
