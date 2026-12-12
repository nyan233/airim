import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:fixnum/fixnum.dart';

import '../core/chat_model.dart';
import '../generated/client/runtime.pb.dart';
import '../generated/message/api.pb.dart' as msg;

import 'theme.dart';
import 'emoji_picker.dart';
import 'conversation_settings.dart';
import 'media_composer.dart';
import 'media_bubble.dart';

class ConversationPane extends StatefulWidget {
  final ChatModel model;
  final ConversationState conversation;
  final VoidCallback onInvite;
  const ConversationPane({
    super.key,
    required this.model,
    required this.conversation,
    required this.onInvite,
  });
  @override
  State<ConversationPane> createState() => _ConversationPaneState();
}

class _ConversationPaneState extends State<ConversationPane> {
  final draft = TextEditingController();
  final focus = FocusNode();
  bool sending = false;
  bool privateSend = false;
  Set<String> selectedDevices = {};
  String? retryMode;
  Future<void> settings() async {
    final devices = await showConversationSettings(
      context,
      m,
      c,
      selectedDevices,
    );
    if (devices != null && mounted) {
      setState(() {
        selectedDevices = devices;
        privateSend = true;
      });
    }
  }

  String? retryText;
  String? retryId;
  bool loadingHistory = false;
  ChatModel get m => widget.model;
  ConversationState get c => widget.conversation;
  @override
  void dispose() {
    draft.dispose();
    focus.dispose();
    super.dispose();
  }

  Future<void> send() async {
    final text = draft.text;
    if (sending || text.trim().isEmpty) return;
    final mode = privateSend
        ? (selectedDevices.toList()..sort()).join(',')
        : 'plain';
    if (retryText != text || retryId == null || retryMode != mode) {
      retryMode = mode;
      retryText = text;
      retryId = List.generate(
        16,
        (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
      ).join();
    }
    setState(() => sending = true);
    final ok = await m.run(
      () => m.send(
        c,
        text,
        retryId!,
        encryptedDevices: privateSend ? selectedDevices : null,
      ),
    );
    if (!mounted) return;
    if (ok) {
      retryId = null;
      retryText = null;
      if (draft.text == text) draft.clear();
    }
    setState(() => sending = false);
    focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final messages = m.messages(c);
    final pending = m.state.pendingSends
        .where((p) => p.peerId == c.peerId && p.groupId == c.groupId)
        .toList();
    return LayoutBuilder(
      builder: (context, box) {
        final horizontalPadding = box.maxWidth >= 580 ? 28.0 : 16.0;
        return Column(
          children: [
            Container(
              height: 68,
              padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
              decoration: const BoxDecoration(
                color: listSurface,
                border: Border(bottom: BorderSide(color: chromeLine)),
              ),
              child: Row(
                children: [
                  Avatar(
                    m.title(c),
                    group: c.groupId.isNotEmpty,
                    size: 36,
                    url: m.profiles['${c.peerId}']?.avatarUrl,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          m.title(c),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          c.groupId.isNotEmpty
                              ? '群聊'
                              : privateSend
                              ? '单聊 · 私密发送'
                              : '单聊',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: muted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  if (c.groupId.isEmpty)
                    IconButton(
                      onPressed: settings,
                      tooltip: '会话与隐私',
                      icon: const Icon(Icons.tune_rounded, size: 21),
                    ),
                  if (c.groupId.isNotEmpty)
                    IconButton(
                      onPressed: widget.onInvite,
                      tooltip: '邀请成员',
                      icon: const Icon(Icons.person_add_alt_outlined, size: 21),
                    ),
                ],
              ),
            ),
            Expanded(
              child: messages.isEmpty
                  ? const Center(
                      child: Text(
                        '还没有消息，打个招呼吧',
                        style: TextStyle(color: muted, fontSize: 13),
                      ),
                    )
                  : ListView.builder(
                      reverse: true,
                      padding: EdgeInsets.symmetric(
                        horizontal: horizontalPadding,
                        vertical: 16,
                      ),
                      itemCount: messages.length + 1,
                      itemBuilder: (_, index) {
                        if (index == messages.length) {
                          return Center(
                            child: TextButton(
                              onPressed:
                                  loadingHistory ||
                                      m.historyMore[m.selected] == false
                                  ? null
                                  : () async {
                                      setState(() => loadingHistory = true);
                                      await m.run(() => m.history(c));
                                      if (mounted) {
                                        setState(() => loadingHistory = false);
                                      }
                                    },
                              child: Text(
                                loadingHistory
                                    ? '正在加载…'
                                    : m.historyMore[m.selected] == false
                                    ? '没有更早的消息了'
                                    : '查看更早的消息',
                                style: const TextStyle(fontSize: 11),
                              ),
                            ),
                          );
                        }
                        final e = messages[messages.length - index - 1];
                        return bubble(e, box.maxWidth - horizontalPadding * 2);
                      },
                    ),
            ),
            if (pending.isNotEmpty)
              Container(
                color: const Color(0xfffff5df),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 6,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${pending.length} 条消息等待确认，重试不会重复发送。',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                    TextButton(
                      onPressed: () => m.run(m.sync),
                      child: const Text('重试'),
                    ),
                  ],
                ),
              ),
            Container(
              height: 156,
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: chromeLine)),
              ),
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                4,
                horizontalPadding,
                10,
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      EmojiPicker(
                        onSelected: (emoji) {
                          final selection = draft.selection;
                          final start = selection.isValid
                              ? selection.start
                              : draft.text.length;
                          final end = selection.isValid ? selection.end : start;
                          draft.value = TextEditingValue(
                            text: draft.text.replaceRange(start, end, emoji),
                            selection: TextSelection.collapsed(
                              offset: start + emoji.length,
                            ),
                          );
                          focus.requestFocus();
                        },
                      ),
                      PopupMenuButton<String>(
                        key: const ValueKey('media-menu'),
                        enabled: !sending,
                        tooltip: '发送图片、音视频、文件或链接',
                        icon: const Icon(Icons.attach_file, size: 20),
                        onSelected: (value) {
                          final devices = privateSend
                              ? {...selectedDevices}
                              : null;
                          if (value == 'link') {
                            showDialog<void>(
                              context: context,
                              barrierDismissible: false,
                              builder: (_) => LinkComposer(
                                model: m,
                                conversation: c,
                                devices: devices,
                              ),
                            );
                          } else {
                            composeAttachment(
                              context,
                              m,
                              c,
                              devices,
                              asFile: value == 'file',
                            );
                          }
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(
                            value: 'media',
                            child: Text('图片 / GIF / 视频 / 音频'),
                          ),
                          PopupMenuItem(value: 'file', child: Text('文件')),
                          PopupMenuItem(value: 'link', child: Text('网页链接')),
                        ],
                      ),
                      if (c.groupId.isEmpty)
                        Tooltip(
                          message: privateSend ? '点击切换为普通消息' : '选择接收设备以私密发送',
                          child: TextButton.icon(
                            key: const ValueKey('privacy-mode-toggle'),
                            style: TextButton.styleFrom(
                              foregroundColor: privateSend
                                  ? const Color(0xff086344)
                                  : muted,
                              backgroundColor: privateSend
                                  ? mintSelection
                                  : chatSurface,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              minimumSize: const Size(0, 30),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            onPressed: sending
                                ? null
                                : () {
                                    if (privateSend) {
                                      setState(() => privateSend = false);
                                    } else {
                                      settings();
                                    }
                                  },
                            icon: Icon(
                              privateSend ? Icons.lock : Icons.lock_open,
                              size: 16,
                            ),
                            label: Text(
                              privateSend ? '私密发送' : '普通消息',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ),
                    ],
                  ),
                  Expanded(
                    child: Focus(
                      onKeyEvent: (_, event) {
                        if (event is KeyDownEvent &&
                            event.logicalKey == LogicalKeyboardKey.enter &&
                            !HardwareKeyboard.instance.isShiftPressed &&
                            draft.value.composing.isCollapsed) {
                          send();
                          return KeyEventResult.handled;
                        }
                        return KeyEventResult.ignored;
                      },
                      child: TextField(
                        key: const ValueKey('message-input'),
                        controller: draft,
                        focusNode: focus,
                        maxLines: null,
                        expands: true,
                        textAlignVertical: TextAlignVertical.top,
                        decoration: const InputDecoration(
                          hintText: '输入消息…',
                          filled: false,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(8)),
                            borderSide: BorderSide(color: chromeLine),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      if (box.maxWidth >= 380)
                        const Text(
                          'Enter 发送 · Shift + Enter 换行',
                          style: TextStyle(fontSize: 11, color: muted),
                        ),
                      const Spacer(),
                      ValueListenableBuilder<TextEditingValue>(
                        valueListenable: draft,
                        builder: (context, value, child) => FilledButton(
                          key: const ValueKey('send-message'),
                          onPressed: sending || value.text.trim().isEmpty
                              ? null
                              : send,
                          child: Text(sending ? '发送中…' : '发送'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget bubble(msg.Entry e, double rowWidth) {
    final mine = e.senderId == m.myId;
    if (e.revokedAtMs > Int64.ZERO) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Center(
          child: Text(
            mine ? '你撤回了一条消息' : '对方撤回了一条消息',
            style: const TextStyle(color: muted, fontSize: 11),
          ),
        ),
      );
    }
    final name = mine
        ? m.myName
        : m.profiles['${e.senderId}']?.name ??
              (c.groupId.isEmpty ? m.title(c) : '用户 ${e.senderId}');
    final body = Flexible(
      child: Column(
        crossAxisAlignment: mine
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              '$name · ${timeLabel(e.sentAtMs)}${e.kind == msg.Kind.KIND_ENCRYPTED ? ' · 私密' : ''}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: muted, fontSize: 11),
            ),
          ),
          GestureDetector(
            onSecondaryTapUp: (details) async {
              final choice = await showMenu<String>(
                context: context,
                position: RelativeRect.fromLTRB(
                  details.globalPosition.dx,
                  details.globalPosition.dy,
                  details.globalPosition.dx,
                  details.globalPosition.dy,
                ),
                items: [
                  const PopupMenuItem(value: 'copy', child: Text('复制')),
                  if (mine)
                    const PopupMenuItem(value: 'revoke', child: Text('撤回')),
                ],
              );
              if (choice == 'copy') {
                await Clipboard.setData(
                  ClipboardData(text: m.displayText(c, e)),
                );
              }
              if (choice == 'revoke') await m.run(() => m.revoke(c, e));
            },
            child: Container(
              constraints: BoxConstraints(
                maxWidth: max(0, min(480, rowWidth - 66)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: mine ? outgoingSurface : Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: mine ? null : Border.all(color: chromeLine),
              ),
              child: RichMessage(
                key: ValueKey('${e.msgId}/${e.content.encrypted.protocol}'),
                model: m,
                conversation: c,
                entry: e,
              ),
            ),
          ),
          if (mine && c.groupId.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                e.msgId <= c.peerRead.readThrough ||
                        c.peerRead.extra.any(
                          (r) => e.msgId >= r.first && e.msgId <= r.last,
                        )
                    ? '已读'
                    : '已发送',
                style: const TextStyle(color: muted, fontSize: 10),
              ),
            ),
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        mainAxisAlignment: mine
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: mine
            ? [
                const SizedBox(width: 24),
                body,
                const SizedBox(width: 9),
                Avatar(name, size: 33, url: m.state.session.profile.avatarUrl),
              ]
            : [
                Avatar(
                  name,
                  size: 33,
                  url: m.profiles['${e.senderId}']?.avatarUrl,
                ),
                const SizedBox(width: 9),
                body,
                const SizedBox(width: 24),
              ],
      ),
    );
  }
}
