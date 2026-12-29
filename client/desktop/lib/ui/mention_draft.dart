import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart';
import '../generated/message/api.pb.dart' as msg;

typedef MemberSpan = ({int start, int end, Int64 id, String label});
typedef MentionQuery = ({int start, int end, String query});

/// Dart selections and TextField offsets are both UTF-16. Only preserve a
/// binding when its entire span is outside the changed part of the draft.
class MentionDraft extends TextEditingController {
  final _spans = <MemberSpan>[];
  bool get hasMembers => _spans.isNotEmpty;
  static final _query = RegExp(r'(?:^|[\s，。！？、；：（,(])@([^@\s]*)$');

  MentionQuery? get query {
    if (!selection.isValid ||
        !selection.isCollapsed ||
        !value.composing.isCollapsed) {
      return null;
    }
    final pos = selection.extentOffset;
    final match = _query.firstMatch(text.substring(0, pos));
    if (match == null) return null;
    final word = match.group(1)!;
    return (start: pos - word.length - 1, end: pos, query: word);
  }

  @override
  set value(TextEditingValue next) {
    final old = super.value;
    if (_spans.isNotEmpty && old.text != next.text) {
      final a = old.text, b = next.text;
      var left = 0, right = a.length, tail = b.length;
      while (left < a.length &&
          left < b.length &&
          a.codeUnitAt(left) == b.codeUnitAt(left)) {
        left++;
      }
      if (old.selection.isValid &&
          !old.selection.isCollapsed &&
          left > old.selection.start) {
        left = old.selection.start;
      }
      while (right > left &&
          tail > left &&
          a.codeUnitAt(right - 1) == b.codeUnitAt(tail - 1)) {
        right--;
        tail--;
      }
      final erased = _spans
          .where((s) => s.end == right && s.start <= left && tail == left)
          .firstOrNull;
      if (erased != null) {
        left = erased.start;
        next = TextEditingValue(
          text: a.replaceRange(left, right, ''),
          selection: TextSelection.collapsed(offset: left),
        );
      }
      final delta = next.text.length - a.length;
      final updated = <MemberSpan>[];
      for (final s in _spans) {
        if (s.end <= left) {
          updated.add(s);
        } else if (s.start >= right) {
          updated.add((
            start: s.start + delta,
            end: s.end + delta,
            id: s.id,
            label: s.label,
          ));
        }
      }
      _spans
        ..clear()
        ..addAll(updated);
    }
    super.value = next;
  }

  bool choose(MentionQuery target, Int64 uid, String name, {int limit = 16}) {
    if ({..._spans.map((s) => s.id), uid}.length > limit) return false;
    if (target.end > text.length ||
        text.substring(target.start, target.end) != '@${target.query}') {
      return false;
    }
    final label = '@$name';
    final end = target.start + label.length;
    value = TextEditingValue(
      text: text.replaceRange(target.start, target.end, '$label '),
      selection: TextSelection.collapsed(offset: end + 1),
    );
    _spans.add((start: target.start, end: end, id: uid, label: label));
    _spans.sort((a, b) => a.start.compareTo(b.start));
    notifyListeners();
    return true;
  }

  List<msg.RichTextNode> nodes() {
    final out = <msg.RichTextNode>[];
    var pos = 0;
    for (final s in _spans) {
      if (pos < s.start) {
        out.add(msg.RichTextNode(text: text.substring(pos, s.start)));
      }
      out.add(msg.RichTextNode(text: s.label, mentionUserId: s.id));
      pos = s.end;
    }
    if (pos < text.length) out.add(msg.RichTextNode(text: text.substring(pos)));
    return out;
  }

  void restoreNodes(Iterable<msg.RichTextNode> parts) {
    clear();
    final body = StringBuffer();
    for (final n in parts) {
      final start = body.length;
      body.write(n.text);
      if (n.mentionUserId > Int64.ZERO) {
        _spans.add((
          start: start,
          end: body.length,
          id: n.mentionUserId,
          label: n.text,
        ));
      }
    }
    super.value = TextEditingValue(
      text: body.toString(),
      selection: TextSelection.collapsed(offset: body.length),
    );
  }

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    if (_spans.isEmpty || withComposing && !value.composing.isCollapsed) {
      return super.buildTextSpan(
        context: context,
        style: style,
        withComposing: withComposing,
      );
    }
    return TextSpan(
      style: style,
      children: [
        for (final n in nodes())
          TextSpan(
            text: n.text,
            style: n.mentionUserId > Int64.ZERO
                ? TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  )
                : null,
          ),
      ],
    );
  }
}
