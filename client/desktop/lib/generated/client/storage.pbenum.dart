// This is a generated file - do not edit.
//
// Generated from client/storage.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;

class StoreOperation extends $pb.ProtobufEnum {
  static const StoreOperation STORE_UNSPECIFIED =
      StoreOperation._(0, _omitEnumNames ? '' : 'STORE_UNSPECIFIED');
  static const StoreOperation STORE_COMMIT =
      StoreOperation._(1, _omitEnumNames ? '' : 'STORE_COMMIT');
  static const StoreOperation STORE_MESSAGE =
      StoreOperation._(2, _omitEnumNames ? '' : 'STORE_MESSAGE');
  static const StoreOperation STORE_BASELINE =
      StoreOperation._(3, _omitEnumNames ? '' : 'STORE_BASELINE');
  static const StoreOperation STORE_BLOCKS =
      StoreOperation._(4, _omitEnumNames ? '' : 'STORE_BLOCKS');
  static const StoreOperation STORE_ECHO =
      StoreOperation._(5, _omitEnumNames ? '' : 'STORE_ECHO');
  static const StoreOperation STORE_NOTICE =
      StoreOperation._(6, _omitEnumNames ? '' : 'STORE_NOTICE');
  static const StoreOperation STORE_PENDING =
      StoreOperation._(7, _omitEnumNames ? '' : 'STORE_PENDING');

  static const $core.List<StoreOperation> values = <StoreOperation>[
    STORE_UNSPECIFIED,
    STORE_COMMIT,
    STORE_MESSAGE,
    STORE_BASELINE,
    STORE_BLOCKS,
    STORE_ECHO,
    STORE_NOTICE,
    STORE_PENDING,
  ];

  static final $core.List<StoreOperation?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 7);
  static StoreOperation? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const StoreOperation._(super.value, super.name);
}

const $core.bool _omitEnumNames =
    $core.bool.fromEnvironment('protobuf.omit_enum_names');
