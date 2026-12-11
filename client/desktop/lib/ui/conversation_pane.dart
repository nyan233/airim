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
    return Column(
      children: [
        Container(
          height: 80,
          padding: const EdgeInsets.symmetric(horizontal: 28),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Color(0xffe5e8e5))),
          ),
          child: Row(
            children: [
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
                        fontSize: 19,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      c.groupId.isEmpty
                          ? 'ID：${c.peerId}'
                          : '群聊 · ${c.groupId}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: muted, fontSize: 11),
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 22,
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
                    return bubble(e);
                  },
                ),
        ),
        if (pending.isNotEmpty)
          Container(
            color: const Color(0xfffff5df),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${pending.length} 条消息等待确认；同步将使用原标识重试',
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
          height: 183,
          decoration: const BoxDecoration(
            color: Color(0xfffafbfa),
            border: Border(top: BorderSide(color: Color(0xffe5e8e5))),
          ),
          padding: const EdgeInsets.fromLTRB(24, 9, 24, 15),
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
                  if (c.groupId.isEmpty)
                    Tooltip(
                      message: privateSend ? '端到端加密：仅向选中设备发送' : '普通消息：点击设置私密发送',
                      child: TextButton.icon(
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
                          privateSend ? '私密' : '普通',
                          style: const TextStyle(fontSize: 11),
                        ),
                      ),
                    ),
                  const Spacer(),
                  const Text(
                    'Enter 发送 · Shift + Enter 换行',
                    style: TextStyle(fontSize: 10, color: muted),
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
                    controller: draft,
                    focusNode: focus,
                    maxLines: null,
                    expands: true,
                    textAlignVertical: TextAlignVertical.top,
                    decoration: const InputDecoration(
                      hintText: '输入消息…',
                      filled: false,
                      contentPadding: EdgeInsets.symmetric(vertical: 8),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                    ),
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  SizedBox(
                    height: 32,
                    child: FilledButton(
                      onPressed: sending ? null : send,
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 27,
                          vertical: 0,
                        ),
                      ),
                      child: Text(
                        sending ? '发送中…' : '发送',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget bubble(msg.Entry e) {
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
              '$name  ·  ${timeLabel(e.sentAtMs)}${e.kind == msg.Kind.KIND_ENCRYPTED ? '  ·  私密' : ''}',
              style: const TextStyle(color: muted, fontSize: 10),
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
              constraints: const BoxConstraints(maxWidth: 460),
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
              decoration: BoxDecoration(
                color: mine ? const Color(0xffa9e87b) : Colors.white,
                borderRadius: BorderRadius.circular(9),
                border: mine
                    ? null
                    : Border.all(color: const Color(0xffe7ebe7)),
              ),
              child: SelectableText(
                m.displayText(c, e),
                style: const TextStyle(fontSize: 14, height: 1.5),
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
                style: const TextStyle(color: muted, fontSize: 9),
              ),
            ),
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Row(
        mainAxisAlignment: mine
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: mine
            ? [
                const SizedBox(width: 45),
                body,
                const SizedBox(width: 10),
                Avatar(name, size: 34),
              ]
            : [
                Avatar(name, size: 34),
                const SizedBox(width: 10),
                body,
                const SizedBox(width: 45),
              ],
      ),
    );
  }
}
