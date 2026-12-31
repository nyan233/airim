// This is a generated file - do not edit.
//
// Generated from client/desktop_ipc.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;

class DesktopMethod extends $pb.ProtobufEnum {
  static const DesktopMethod DESKTOP_UNSPECIFIED =
      DesktopMethod._(0, _omitEnumNames ? '' : 'DESKTOP_UNSPECIFIED');
  static const DesktopMethod ACTIVATE =
      DesktopMethod._(1, _omitEnumNames ? '' : 'ACTIVATE');
  static const DesktopMethod ATTACH =
      DesktopMethod._(2, _omitEnumNames ? '' : 'ATTACH');
  static const DesktopMethod INVOKE =
      DesktopMethod._(3, _omitEnumNames ? '' : 'INVOKE');
  static const DesktopMethod PAGE =
      DesktopMethod._(4, _omitEnumNames ? '' : 'PAGE');
  static const DesktopMethod RUNTIME_EVENT =
      DesktopMethod._(5, _omitEnumNames ? '' : 'RUNTIME_EVENT');
  static const DesktopMethod WINDOW =
      DesktopMethod._(6, _omitEnumNames ? '' : 'WINDOW');
  static const DesktopMethod CALL =
      DesktopMethod._(7, _omitEnumNames ? '' : 'CALL');
  static const DesktopMethod CACHE =
      DesktopMethod._(8, _omitEnumNames ? '' : 'CACHE');
  static const DesktopMethod CALL_EVENT =
      DesktopMethod._(9, _omitEnumNames ? '' : 'CALL_EVENT');
  static const DesktopMethod PRIVATE_STORAGE =
      DesktopMethod._(10, _omitEnumNames ? '' : 'PRIVATE_STORAGE');

  static const $core.List<DesktopMethod> values = <DesktopMethod>[
    DESKTOP_UNSPECIFIED,
    ACTIVATE,
    ATTACH,
    INVOKE,
    PAGE,
    RUNTIME_EVENT,
    WINDOW,
    CALL,
    CACHE,
    CALL_EVENT,
    PRIVATE_STORAGE,
  ];

  static final $core.List<DesktopMethod?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 10);
  static DesktopMethod? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const DesktopMethod._(super.value, super.name);
}

class DesktopFrame_Kind extends $pb.ProtobufEnum {
  static const DesktopFrame_Kind UNSPECIFIED =
      DesktopFrame_Kind._(0, _omitEnumNames ? '' : 'UNSPECIFIED');
  static const DesktopFrame_Kind HELLO =
      DesktopFrame_Kind._(1, _omitEnumNames ? '' : 'HELLO');
  static const DesktopFrame_Kind WELCOME =
      DesktopFrame_Kind._(2, _omitEnumNames ? '' : 'WELCOME');
  static const DesktopFrame_Kind REQUEST =
      DesktopFrame_Kind._(3, _omitEnumNames ? '' : 'REQUEST');
  static const DesktopFrame_Kind RESPONSE =
      DesktopFrame_Kind._(4, _omitEnumNames ? '' : 'RESPONSE');
  static const DesktopFrame_Kind EVENT =
      DesktopFrame_Kind._(5, _omitEnumNames ? '' : 'EVENT');
  static const DesktopFrame_Kind CANCEL =
      DesktopFrame_Kind._(6, _omitEnumNames ? '' : 'CANCEL');
  static const DesktopFrame_Kind ERROR =
      DesktopFrame_Kind._(7, _omitEnumNames ? '' : 'ERROR');

  static const $core.List<DesktopFrame_Kind> values = <DesktopFrame_Kind>[
    UNSPECIFIED,
    HELLO,
    WELCOME,
    REQUEST,
    RESPONSE,
    EVENT,
    CANCEL,
    ERROR,
  ];

  static final $core.List<DesktopFrame_Kind?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 7);
  static DesktopFrame_Kind? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const DesktopFrame_Kind._(super.value, super.name);
}

class DesktopPrivate_Operation extends $pb.ProtobufEnum {
  static const DesktopPrivate_Operation UNKNOWN =
      DesktopPrivate_Operation._(0, _omitEnumNames ? '' : 'UNKNOWN');
  static const DesktopPrivate_Operation READ_BODIES =
      DesktopPrivate_Operation._(1, _omitEnumNames ? '' : 'READ_BODIES');
  static const DesktopPrivate_Operation OPEN_BODY =
      DesktopPrivate_Operation._(2, _omitEnumNames ? '' : 'OPEN_BODY');
  static const DesktopPrivate_Operation READ_RECORD =
      DesktopPrivate_Operation._(3, _omitEnumNames ? '' : 'READ_RECORD');
  static const DesktopPrivate_Operation WRITE_RECORD =
      DesktopPrivate_Operation._(4, _omitEnumNames ? '' : 'WRITE_RECORD');
  static const DesktopPrivate_Operation FIND_SEAL =
      DesktopPrivate_Operation._(5, _omitEnumNames ? '' : 'FIND_SEAL');
  static const DesktopPrivate_Operation FORGET_SEAL =
      DesktopPrivate_Operation._(6, _omitEnumNames ? '' : 'FORGET_SEAL');

  static const $core.List<DesktopPrivate_Operation> values =
      <DesktopPrivate_Operation>[
    UNKNOWN,
    READ_BODIES,
    OPEN_BODY,
    READ_RECORD,
    WRITE_RECORD,
    FIND_SEAL,
    FORGET_SEAL,
  ];

  static final $core.List<DesktopPrivate_Operation?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 6);
  static DesktopPrivate_Operation? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const DesktopPrivate_Operation._(super.value, super.name);
}

class DesktopHello_Role extends $pb.ProtobufEnum {
  static const DesktopHello_Role LAUNCHER =
      DesktopHello_Role._(0, _omitEnumNames ? '' : 'LAUNCHER');
  static const DesktopHello_Role CONTROL =
      DesktopHello_Role._(1, _omitEnumNames ? '' : 'CONTROL');
  static const DesktopHello_Role DATA =
      DesktopHello_Role._(2, _omitEnumNames ? '' : 'DATA');
  static const DesktopHello_Role CALL_CONTROL =
      DesktopHello_Role._(3, _omitEnumNames ? '' : 'CALL_CONTROL');

  static const $core.List<DesktopHello_Role> values = <DesktopHello_Role>[
    LAUNCHER,
    CONTROL,
    DATA,
    CALL_CONTROL,
  ];

  static final $core.List<DesktopHello_Role?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 3);
  static DesktopHello_Role? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const DesktopHello_Role._(super.value, super.name);
}

class DesktopQuery_Kind extends $pb.ProtobufEnum {
  static const DesktopQuery_Kind UNKNOWN =
      DesktopQuery_Kind._(0, _omitEnumNames ? '' : 'UNKNOWN');
  static const DesktopQuery_Kind SUMMARIES =
      DesktopQuery_Kind._(1, _omitEnumNames ? '' : 'SUMMARIES');
  static const DesktopQuery_Kind WINDOW =
      DesktopQuery_Kind._(2, _omitEnumNames ? '' : 'WINDOW');
  static const DesktopQuery_Kind PREVIEWS =
      DesktopQuery_Kind._(3, _omitEnumNames ? '' : 'PREVIEWS');
  static const DesktopQuery_Kind CANDIDATES =
      DesktopQuery_Kind._(4, _omitEnumNames ? '' : 'CANDIDATES');
  static const DesktopQuery_Kind READ =
      DesktopQuery_Kind._(5, _omitEnumNames ? '' : 'READ');
  static const DesktopQuery_Kind FAILED =
      DesktopQuery_Kind._(6, _omitEnumNames ? '' : 'FAILED');
  static const DesktopQuery_Kind BLOCKED =
      DesktopQuery_Kind._(7, _omitEnumNames ? '' : 'BLOCKED');

  static const $core.List<DesktopQuery_Kind> values = <DesktopQuery_Kind>[
    UNKNOWN,
    SUMMARIES,
    WINDOW,
    PREVIEWS,
    CANDIDATES,
    READ,
    FAILED,
    BLOCKED,
  ];

  static final $core.List<DesktopQuery_Kind?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 7);
  static DesktopQuery_Kind? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const DesktopQuery_Kind._(super.value, super.name);
}

class DesktopWindow_Action extends $pb.ProtobufEnum {
  static const DesktopWindow_Action SHOW =
      DesktopWindow_Action._(0, _omitEnumNames ? '' : 'SHOW');
  static const DesktopWindow_Action HIDDEN =
      DesktopWindow_Action._(1, _omitEnumNames ? '' : 'HIDDEN');
  static const DesktopWindow_Action EXIT =
      DesktopWindow_Action._(2, _omitEnumNames ? '' : 'EXIT');
  static const DesktopWindow_Action VISIBLE =
      DesktopWindow_Action._(3, _omitEnumNames ? '' : 'VISIBLE');
  static const DesktopWindow_Action DETACH =
      DesktopWindow_Action._(4, _omitEnumNames ? '' : 'DETACH');
  static const DesktopWindow_Action HOLD =
      DesktopWindow_Action._(5, _omitEnumNames ? '' : 'HOLD');
  static const DesktopWindow_Action SETTINGS =
      DesktopWindow_Action._(6, _omitEnumNames ? '' : 'SETTINGS');
  static const DesktopWindow_Action READY =
      DesktopWindow_Action._(7, _omitEnumNames ? '' : 'READY');
  static const DesktopWindow_Action RESUME =
      DesktopWindow_Action._(8, _omitEnumNames ? '' : 'RESUME');

  static const $core.List<DesktopWindow_Action> values = <DesktopWindow_Action>[
    SHOW,
    HIDDEN,
    EXIT,
    VISIBLE,
    DETACH,
    HOLD,
    SETTINGS,
    READY,
    RESUME,
  ];

  static final $core.List<DesktopWindow_Action?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 8);
  static DesktopWindow_Action? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const DesktopWindow_Action._(super.value, super.name);
}

class DesktopCall_Action extends $pb.ProtobufEnum {
  static const DesktopCall_Action STATUS =
      DesktopCall_Action._(0, _omitEnumNames ? '' : 'STATUS');
  static const DesktopCall_Action DIAL =
      DesktopCall_Action._(1, _omitEnumNames ? '' : 'DIAL');
  static const DesktopCall_Action READY =
      DesktopCall_Action._(2, _omitEnumNames ? '' : 'READY');
  static const DesktopCall_Action RETURN =
      DesktopCall_Action._(3, _omitEnumNames ? '' : 'RETURN');
  static const DesktopCall_Action END =
      DesktopCall_Action._(4, _omitEnumNames ? '' : 'END');
  static const DesktopCall_Action ANSWER =
      DesktopCall_Action._(5, _omitEnumNames ? '' : 'ANSWER');
  static const DesktopCall_Action REJECT =
      DesktopCall_Action._(6, _omitEnumNames ? '' : 'REJECT');
  static const DesktopCall_Action GROUP_VOICE =
      DesktopCall_Action._(7, _omitEnumNames ? '' : 'GROUP_VOICE');

  static const $core.List<DesktopCall_Action> values = <DesktopCall_Action>[
    STATUS,
    DIAL,
    READY,
    RETURN,
    END,
    ANSWER,
    REJECT,
    GROUP_VOICE,
  ];

  static final $core.List<DesktopCall_Action?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 7);
  static DesktopCall_Action? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const DesktopCall_Action._(super.value, super.name);
}

class DesktopMedia_Action extends $pb.ProtobufEnum {
  static const DesktopMedia_Action RESOLVE =
      DesktopMedia_Action._(0, _omitEnumNames ? '' : 'RESOLVE');
  static const DesktopMedia_Action BIND =
      DesktopMedia_Action._(1, _omitEnumNames ? '' : 'BIND');
  static const DesktopMedia_Action READ =
      DesktopMedia_Action._(2, _omitEnumNames ? '' : 'READ');
  static const DesktopMedia_Action PUT =
      DesktopMedia_Action._(3, _omitEnumNames ? '' : 'PUT');
  static const DesktopMedia_Action REMOVE =
      DesktopMedia_Action._(4, _omitEnumNames ? '' : 'REMOVE');
  static const DesktopMedia_Action TOUCH =
      DesktopMedia_Action._(5, _omitEnumNames ? '' : 'TOUCH');
  static const DesktopMedia_Action USAGE =
      DesktopMedia_Action._(6, _omitEnumNames ? '' : 'USAGE');
  static const DesktopMedia_Action CLEAR =
      DesktopMedia_Action._(7, _omitEnumNames ? '' : 'CLEAR');
  static const DesktopMedia_Action RELEASE =
      DesktopMedia_Action._(8, _omitEnumNames ? '' : 'RELEASE');
  static const DesktopMedia_Action PRUNE =
      DesktopMedia_Action._(9, _omitEnumNames ? '' : 'PRUNE');
  static const DesktopMedia_Action PUBLISH =
      DesktopMedia_Action._(10, _omitEnumNames ? '' : 'PUBLISH');
  static const DesktopMedia_Action APPEND =
      DesktopMedia_Action._(11, _omitEnumNames ? '' : 'APPEND');
  static const DesktopMedia_Action ABORT =
      DesktopMedia_Action._(12, _omitEnumNames ? '' : 'ABORT');
  static const DesktopMedia_Action PROBE =
      DesktopMedia_Action._(13, _omitEnumNames ? '' : 'PROBE');

  static const $core.List<DesktopMedia_Action> values = <DesktopMedia_Action>[
    RESOLVE,
    BIND,
    READ,
    PUT,
    REMOVE,
    TOUCH,
    USAGE,
    CLEAR,
    RELEASE,
    PRUNE,
    PUBLISH,
    APPEND,
    ABORT,
    PROBE,
  ];

  static final $core.List<DesktopMedia_Action?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 13);
  static DesktopMedia_Action? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const DesktopMedia_Action._(super.value, super.name);
}

const $core.bool _omitEnumNames =
    $core.bool.fromEnvironment('protobuf.omit_enum_names');
