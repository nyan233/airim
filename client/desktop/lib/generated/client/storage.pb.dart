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

import 'package:fixnum/fixnum.dart' as $fixnum;
import 'package:protobuf/protobuf.dart' as $pb;

import '../message/api.pb.dart' as $1;
import 'runtime.pb.dart' as $0;
import 'storage.pbenum.dart';

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

export 'storage.pbenum.dart';

/// Local Flutter host protocol. Never exposed as a network service.
class PagedOpen extends $pb.GeneratedMessage {
  factory PagedOpen({
    $core.int? version,
    $fixnum.Int64? epoch,
    $fixnum.Int64? revision,
    $0.RuntimeState? header,
    $core.String? proxyAddress,
    $core.String? dohUrl,
    $core.String? httpdnsToken,
  }) {
    final result = PagedOpen._();
    if (version != null) result.version = version;
    if (epoch != null) result.epoch = epoch;
    if (revision != null) result.revision = revision;
    if (header != null) result.header = header;
    if (proxyAddress != null) result.proxyAddress = proxyAddress;
    if (dohUrl != null) result.dohUrl = dohUrl;
    if (httpdnsToken != null) result.httpdnsToken = httpdnsToken;
    return result;
  }

  PagedOpen._();

  factory PagedOpen.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PagedOpen()..mergeFromBuffer(data, registry);
  factory PagedOpen.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      PagedOpen()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PagedOpen',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: PagedOpen.$_createMessage)
    ..aI(1, _omitFieldNames ? '' : 'version', fieldType: $pb.PbFieldType.OU3)
    ..aInt64(2, _omitFieldNames ? '' : 'epoch')
    ..aInt64(3, _omitFieldNames ? '' : 'revision')
    ..aOM<$0.RuntimeState>(4, _omitFieldNames ? '' : 'header',
        subBuilder: $0.RuntimeState.$_createMessage)
    ..aOS(5, _omitFieldNames ? '' : 'proxyAddress')
    ..aOS(6, _omitFieldNames ? '' : 'dohUrl')
    ..aOS(7, _omitFieldNames ? '' : 'httpdnsToken')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PagedOpen clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PagedOpen copyWith(void Function(PagedOpen) updates) =>
      super.copyWith((message) => updates(message as PagedOpen)) as PagedOpen;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use PagedOpen() / PagedOpen.new instead')
  static PagedOpen create() => PagedOpen._();
  static $pb.GeneratedMessage $_createMessage() => PagedOpen._();
  @$core.override
  PagedOpen createEmptyInstance() => PagedOpen._();
  @$core.pragma('dart2js:noInline')
  static PagedOpen getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PagedOpen>(PagedOpen.$_createMessage);
  static PagedOpen? _defaultInstance;

  @$pb.TagNumber(1)
  $core.int get version => $_getIZ(0);
  @$pb.TagNumber(1)
  set version($core.int value) => $_setUnsignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasVersion() => $_has(0);
  @$pb.TagNumber(1)
  void clearVersion() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get epoch => $_getI64(1);
  @$pb.TagNumber(2)
  set epoch($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasEpoch() => $_has(1);
  @$pb.TagNumber(2)
  void clearEpoch() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get revision => $_getI64(2);
  @$pb.TagNumber(3)
  set revision($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasRevision() => $_has(2);
  @$pb.TagNumber(3)
  void clearRevision() => $_clearField(3);

  @$pb.TagNumber(4)
  $0.RuntimeState get header => $_getN(3);
  @$pb.TagNumber(4)
  set header($0.RuntimeState value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasHeader() => $_has(3);
  @$pb.TagNumber(4)
  void clearHeader() => $_clearField(4);
  @$pb.TagNumber(4)
  $0.RuntimeState ensureHeader() => $_ensure(3);

  /// Supplied by the native worker, never persisted by the database.
  @$pb.TagNumber(5)
  $core.String get proxyAddress => $_getSZ(4);
  @$pb.TagNumber(5)
  set proxyAddress($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasProxyAddress() => $_has(4);
  @$pb.TagNumber(5)
  void clearProxyAddress() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get dohUrl => $_getSZ(5);
  @$pb.TagNumber(6)
  set dohUrl($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasDohUrl() => $_has(5);
  @$pb.TagNumber(6)
  void clearDohUrl() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get httpdnsToken => $_getSZ(6);
  @$pb.TagNumber(7)
  set httpdnsToken($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasHttpdnsToken() => $_has(6);
  @$pb.TagNumber(7)
  void clearHttpdnsToken() => $_clearField(7);
}

class StoreChat extends $pb.GeneratedMessage {
  factory StoreChat({
    $fixnum.Int64? peerId,
    $core.String? groupId,
    $fixnum.Int64? joinedRevision,
  }) {
    final result = StoreChat._();
    if (peerId != null) result.peerId = peerId;
    if (groupId != null) result.groupId = groupId;
    if (joinedRevision != null) result.joinedRevision = joinedRevision;
    return result;
  }

  StoreChat._();

  factory StoreChat.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StoreChat()..mergeFromBuffer(data, registry);
  factory StoreChat.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StoreChat()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StoreChat',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: StoreChat.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'peerId')
    ..aOS(2, _omitFieldNames ? '' : 'groupId')
    ..aInt64(3, _omitFieldNames ? '' : 'joinedRevision')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StoreChat clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StoreChat copyWith(void Function(StoreChat) updates) =>
      super.copyWith((message) => updates(message as StoreChat)) as StoreChat;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use StoreChat() / StoreChat.new instead')
  static StoreChat create() => StoreChat._();
  static $pb.GeneratedMessage $_createMessage() => StoreChat._();
  @$core.override
  StoreChat createEmptyInstance() => StoreChat._();
  @$core.pragma('dart2js:noInline')
  static StoreChat getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<StoreChat>(StoreChat.$_createMessage);
  static StoreChat? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get peerId => $_getI64(0);
  @$pb.TagNumber(1)
  set peerId($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasPeerId() => $_has(0);
  @$pb.TagNumber(1)
  void clearPeerId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get groupId => $_getSZ(1);
  @$pb.TagNumber(2)
  set groupId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasGroupId() => $_has(1);
  @$pb.TagNumber(2)
  void clearGroupId() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get joinedRevision => $_getI64(2);
  @$pb.TagNumber(3)
  set joinedRevision($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasJoinedRevision() => $_has(2);
  @$pb.TagNumber(3)
  void clearJoinedRevision() => $_clearField(3);
}

class StoreRequest extends $pb.GeneratedMessage {
  factory StoreRequest({
    StoreOperation? operation,
    $fixnum.Int64? epoch,
    $fixnum.Int64? ownerId,
    $fixnum.Int64? baseRevision,
    $fixnum.Int64? txId,
    $0.RuntimeState? metadata,
    $core.Iterable<$0.ConversationState>? changes,
    $core.Iterable<StoreChat>? removed,
    $core.Iterable<$0.PendingSend>? queued,
    $core.Iterable<$0.PendingSend>? completed,
    $0.RuntimeEvent? failure,
    StoreChat? chat,
    $fixnum.Int64? messageId,
    $fixnum.Int64? afterId,
    $core.String? clientMsgId,
    $core.bool? history,
    $fixnum.Int64? beforeId,
    $core.bool? hasMore,
    $core.Iterable<StoreRevocation>? revocations,
  }) {
    final result = StoreRequest._();
    if (operation != null) result.operation = operation;
    if (epoch != null) result.epoch = epoch;
    if (ownerId != null) result.ownerId = ownerId;
    if (baseRevision != null) result.baseRevision = baseRevision;
    if (txId != null) result.txId = txId;
    if (metadata != null) result.metadata = metadata;
    if (changes != null) result.changes.addAll(changes);
    if (removed != null) result.removed.addAll(removed);
    if (queued != null) result.queued.addAll(queued);
    if (completed != null) result.completed.addAll(completed);
    if (failure != null) result.failure = failure;
    if (chat != null) result.chat = chat;
    if (messageId != null) result.messageId = messageId;
    if (afterId != null) result.afterId = afterId;
    if (clientMsgId != null) result.clientMsgId = clientMsgId;
    if (history != null) result.history = history;
    if (beforeId != null) result.beforeId = beforeId;
    if (hasMore != null) result.hasMore = hasMore;
    if (revocations != null) result.revocations.addAll(revocations);
    return result;
  }

  StoreRequest._();

  factory StoreRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StoreRequest()..mergeFromBuffer(data, registry);
  factory StoreRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StoreRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StoreRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: StoreRequest.$_createMessage)
    ..aE<StoreOperation>(1, _omitFieldNames ? '' : 'operation',
        enumValues: StoreOperation.values)
    ..aInt64(2, _omitFieldNames ? '' : 'epoch')
    ..aInt64(3, _omitFieldNames ? '' : 'ownerId')
    ..aInt64(4, _omitFieldNames ? '' : 'baseRevision')
    ..aInt64(5, _omitFieldNames ? '' : 'txId')
    ..aOM<$0.RuntimeState>(6, _omitFieldNames ? '' : 'metadata',
        subBuilder: $0.RuntimeState.$_createMessage)
    ..pPM<$0.ConversationState>(7, _omitFieldNames ? '' : 'changes',
        subBuilder: $0.ConversationState.$_createMessage)
    ..pPM<StoreChat>(8, _omitFieldNames ? '' : 'removed',
        subBuilder: StoreChat.$_createMessage)
    ..pPM<$0.PendingSend>(9, _omitFieldNames ? '' : 'queued',
        subBuilder: $0.PendingSend.$_createMessage)
    ..pPM<$0.PendingSend>(10, _omitFieldNames ? '' : 'completed',
        subBuilder: $0.PendingSend.$_createMessage)
    ..aOM<$0.RuntimeEvent>(11, _omitFieldNames ? '' : 'failure',
        subBuilder: $0.RuntimeEvent.$_createMessage)
    ..aOM<StoreChat>(12, _omitFieldNames ? '' : 'chat',
        subBuilder: StoreChat.$_createMessage)
    ..aInt64(13, _omitFieldNames ? '' : 'messageId')
    ..aInt64(14, _omitFieldNames ? '' : 'afterId')
    ..aOS(15, _omitFieldNames ? '' : 'clientMsgId')
    ..aOB(16, _omitFieldNames ? '' : 'history')
    ..aInt64(17, _omitFieldNames ? '' : 'beforeId')
    ..aOB(18, _omitFieldNames ? '' : 'hasMore')
    ..pPM<StoreRevocation>(19, _omitFieldNames ? '' : 'revocations',
        subBuilder: StoreRevocation.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StoreRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StoreRequest copyWith(void Function(StoreRequest) updates) =>
      super.copyWith((message) => updates(message as StoreRequest))
          as StoreRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use StoreRequest() / StoreRequest.new instead')
  static StoreRequest create() => StoreRequest._();
  static $pb.GeneratedMessage $_createMessage() => StoreRequest._();
  @$core.override
  StoreRequest createEmptyInstance() => StoreRequest._();
  @$core.pragma('dart2js:noInline')
  static StoreRequest getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<StoreRequest>(
          StoreRequest.$_createMessage);
  static StoreRequest? _defaultInstance;

  @$pb.TagNumber(1)
  StoreOperation get operation => $_getN(0);
  @$pb.TagNumber(1)
  set operation(StoreOperation value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasOperation() => $_has(0);
  @$pb.TagNumber(1)
  void clearOperation() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get epoch => $_getI64(1);
  @$pb.TagNumber(2)
  set epoch($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasEpoch() => $_has(1);
  @$pb.TagNumber(2)
  void clearEpoch() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get ownerId => $_getI64(2);
  @$pb.TagNumber(3)
  set ownerId($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasOwnerId() => $_has(2);
  @$pb.TagNumber(3)
  void clearOwnerId() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get baseRevision => $_getI64(3);
  @$pb.TagNumber(4)
  set baseRevision($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasBaseRevision() => $_has(3);
  @$pb.TagNumber(4)
  void clearBaseRevision() => $_clearField(4);

  @$pb.TagNumber(5)
  $fixnum.Int64 get txId => $_getI64(4);
  @$pb.TagNumber(5)
  set txId($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasTxId() => $_has(4);
  @$pb.TagNumber(5)
  void clearTxId() => $_clearField(5);

  /// Non-message metadata only. Omitted if unchanged.
  @$pb.TagNumber(6)
  $0.RuntimeState get metadata => $_getN(5);
  @$pb.TagNumber(6)
  set metadata($0.RuntimeState value) => $_setField(6, value);
  @$pb.TagNumber(6)
  $core.bool hasMetadata() => $_has(5);
  @$pb.TagNumber(6)
  void clearMetadata() => $_clearField(6);
  @$pb.TagNumber(6)
  $0.RuntimeState ensureMetadata() => $_ensure(5);

  /// Each changed conversation contains its next progress and only the
  /// entries/blocks delivered during this operation.
  @$pb.TagNumber(7)
  $pb.PbList<$0.ConversationState> get changes => $_getList(6);

  @$pb.TagNumber(8)
  $pb.PbList<StoreChat> get removed => $_getList(7);

  @$pb.TagNumber(9)
  $pb.PbList<$0.PendingSend> get queued => $_getList(8);

  @$pb.TagNumber(10)
  $pb.PbList<$0.PendingSend> get completed => $_getList(9);

  @$pb.TagNumber(11)
  $0.RuntimeEvent get failure => $_getN(10);
  @$pb.TagNumber(11)
  set failure($0.RuntimeEvent value) => $_setField(11, value);
  @$pb.TagNumber(11)
  $core.bool hasFailure() => $_has(10);
  @$pb.TagNumber(11)
  void clearFailure() => $_clearField(11);
  @$pb.TagNumber(11)
  $0.RuntimeEvent ensureFailure() => $_ensure(10);

  /// Exact or range lookup. IDs are scoped to the current membership.
  @$pb.TagNumber(12)
  StoreChat get chat => $_getN(11);
  @$pb.TagNumber(12)
  set chat(StoreChat value) => $_setField(12, value);
  @$pb.TagNumber(12)
  $core.bool hasChat() => $_has(11);
  @$pb.TagNumber(12)
  void clearChat() => $_clearField(12);
  @$pb.TagNumber(12)
  StoreChat ensureChat() => $_ensure(11);

  @$pb.TagNumber(13)
  $fixnum.Int64 get messageId => $_getI64(12);
  @$pb.TagNumber(13)
  set messageId($fixnum.Int64 value) => $_setInt64(12, value);
  @$pb.TagNumber(13)
  $core.bool hasMessageId() => $_has(12);
  @$pb.TagNumber(13)
  void clearMessageId() => $_clearField(13);

  @$pb.TagNumber(14)
  $fixnum.Int64 get afterId => $_getI64(13);
  @$pb.TagNumber(14)
  set afterId($fixnum.Int64 value) => $_setInt64(13, value);
  @$pb.TagNumber(14)
  $core.bool hasAfterId() => $_has(13);
  @$pb.TagNumber(14)
  void clearAfterId() => $_clearField(14);

  @$pb.TagNumber(15)
  $core.String get clientMsgId => $_getSZ(14);
  @$pb.TagNumber(15)
  set clientMsgId($core.String value) => $_setString(14, value);
  @$pb.TagNumber(15)
  $core.bool hasClientMsgId() => $_has(14);
  @$pb.TagNumber(15)
  void clearClientMsgId() => $_clearField(15);

  /// A historical response can fill a window but cannot advance sync.
  @$pb.TagNumber(16)
  $core.bool get history => $_getBF(15);
  @$pb.TagNumber(16)
  set history($core.bool value) => $_setBool(15, value);
  @$pb.TagNumber(16)
  $core.bool hasHistory() => $_has(15);
  @$pb.TagNumber(16)
  void clearHistory() => $_clearField(16);

  @$pb.TagNumber(17)
  $fixnum.Int64 get beforeId => $_getI64(16);
  @$pb.TagNumber(17)
  set beforeId($fixnum.Int64 value) => $_setInt64(16, value);
  @$pb.TagNumber(17)
  $core.bool hasBeforeId() => $_has(16);
  @$pb.TagNumber(17)
  void clearBeforeId() => $_clearField(17);

  @$pb.TagNumber(18)
  $core.bool get hasMore => $_getBF(17);
  @$pb.TagNumber(18)
  set hasMore($core.bool value) => $_setBool(17, value);
  @$pb.TagNumber(18)
  $core.bool hasHasMore() => $_has(17);
  @$pb.TagNumber(18)
  void clearHasMore() => $_clearField(18);

  @$pb.TagNumber(19)
  $pb.PbList<StoreRevocation> get revocations => $_getList(18);
}

class StoreRevocation extends $pb.GeneratedMessage {
  factory StoreRevocation({
    StoreChat? chat,
    $fixnum.Int64? messageId,
    $fixnum.Int64? revokedAtMs,
  }) {
    final result = StoreRevocation._();
    if (chat != null) result.chat = chat;
    if (messageId != null) result.messageId = messageId;
    if (revokedAtMs != null) result.revokedAtMs = revokedAtMs;
    return result;
  }

  StoreRevocation._();

  factory StoreRevocation.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StoreRevocation()..mergeFromBuffer(data, registry);
  factory StoreRevocation.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StoreRevocation()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StoreRevocation',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: StoreRevocation.$_createMessage)
    ..aOM<StoreChat>(1, _omitFieldNames ? '' : 'chat',
        subBuilder: StoreChat.$_createMessage)
    ..aInt64(2, _omitFieldNames ? '' : 'messageId')
    ..aInt64(3, _omitFieldNames ? '' : 'revokedAtMs')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StoreRevocation clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StoreRevocation copyWith(void Function(StoreRevocation) updates) =>
      super.copyWith((message) => updates(message as StoreRevocation))
          as StoreRevocation;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use StoreRevocation() / StoreRevocation.new instead')
  static StoreRevocation create() => StoreRevocation._();
  static $pb.GeneratedMessage $_createMessage() => StoreRevocation._();
  @$core.override
  StoreRevocation createEmptyInstance() => StoreRevocation._();
  @$core.pragma('dart2js:noInline')
  static StoreRevocation getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<StoreRevocation>(
          StoreRevocation.$_createMessage);
  static StoreRevocation? _defaultInstance;

  @$pb.TagNumber(1)
  StoreChat get chat => $_getN(0);
  @$pb.TagNumber(1)
  set chat(StoreChat value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasChat() => $_has(0);
  @$pb.TagNumber(1)
  void clearChat() => $_clearField(1);
  @$pb.TagNumber(1)
  StoreChat ensureChat() => $_ensure(0);

  @$pb.TagNumber(2)
  $fixnum.Int64 get messageId => $_getI64(1);
  @$pb.TagNumber(2)
  set messageId($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasMessageId() => $_has(1);
  @$pb.TagNumber(2)
  void clearMessageId() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get revokedAtMs => $_getI64(2);
  @$pb.TagNumber(3)
  set revokedAtMs($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasRevokedAtMs() => $_has(2);
  @$pb.TagNumber(3)
  void clearRevokedAtMs() => $_clearField(3);
}

class StoreReply extends $pb.GeneratedMessage {
  factory StoreReply({
    $fixnum.Int64? revision,
    $core.Iterable<$0.ConversationState>? progress,
    $core.Iterable<$1.Entry>? entries,
    $core.Iterable<$1.Block>? blocks,
    $0.PendingSend? pending,
    $fixnum.Int64? lastBlockId,
    $core.bool? ended,
    $core.bool? rejected,
    $core.bool? conflict,
    $core.bool? hasMore,
    $0.RuntimeState? restored,
  }) {
    final result = StoreReply._();
    if (revision != null) result.revision = revision;
    if (progress != null) result.progress.addAll(progress);
    if (entries != null) result.entries.addAll(entries);
    if (blocks != null) result.blocks.addAll(blocks);
    if (pending != null) result.pending = pending;
    if (lastBlockId != null) result.lastBlockId = lastBlockId;
    if (ended != null) result.ended = ended;
    if (rejected != null) result.rejected = rejected;
    if (conflict != null) result.conflict = conflict;
    if (hasMore != null) result.hasMore = hasMore;
    if (restored != null) result.restored = restored;
    return result;
  }

  StoreReply._();

  factory StoreReply.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StoreReply()..mergeFromBuffer(data, registry);
  factory StoreReply.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      StoreReply()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StoreReply',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'airim.client'),
      createEmptyInstance: StoreReply.$_createMessage)
    ..aInt64(1, _omitFieldNames ? '' : 'revision')
    ..pPM<$0.ConversationState>(2, _omitFieldNames ? '' : 'progress',
        subBuilder: $0.ConversationState.$_createMessage)
    ..pPM<$1.Entry>(3, _omitFieldNames ? '' : 'entries',
        subBuilder: $1.Entry.$_createMessage)
    ..pPM<$1.Block>(4, _omitFieldNames ? '' : 'blocks',
        subBuilder: $1.Block.$_createMessage)
    ..aOM<$0.PendingSend>(5, _omitFieldNames ? '' : 'pending',
        subBuilder: $0.PendingSend.$_createMessage)
    ..aInt64(6, _omitFieldNames ? '' : 'lastBlockId')
    ..aOB(7, _omitFieldNames ? '' : 'ended')
    ..aOB(8, _omitFieldNames ? '' : 'rejected')
    ..aOB(9, _omitFieldNames ? '' : 'conflict')
    ..aOB(10, _omitFieldNames ? '' : 'hasMore')
    ..aOM<$0.RuntimeState>(11, _omitFieldNames ? '' : 'restored',
        subBuilder: $0.RuntimeState.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StoreReply clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StoreReply copyWith(void Function(StoreReply) updates) =>
      super.copyWith((message) => updates(message as StoreReply)) as StoreReply;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use StoreReply() / StoreReply.new instead')
  static StoreReply create() => StoreReply._();
  static $pb.GeneratedMessage $_createMessage() => StoreReply._();
  @$core.override
  StoreReply createEmptyInstance() => StoreReply._();
  @$core.pragma('dart2js:noInline')
  static StoreReply getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<StoreReply>(StoreReply.$_createMessage);
  static StoreReply? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get revision => $_getI64(0);
  @$pb.TagNumber(1)
  set revision($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasRevision() => $_has(0);
  @$pb.TagNumber(1)
  void clearRevision() => $_clearField(1);

  /// A sync page may have joined a previously delivered contiguous range.
  @$pb.TagNumber(2)
  $pb.PbList<$0.ConversationState> get progress => $_getList(1);

  @$pb.TagNumber(3)
  $pb.PbList<$1.Entry> get entries => $_getList(2);

  @$pb.TagNumber(4)
  $pb.PbList<$1.Block> get blocks => $_getList(3);

  @$pb.TagNumber(5)
  $0.PendingSend get pending => $_getN(4);
  @$pb.TagNumber(5)
  set pending($0.PendingSend value) => $_setField(5, value);
  @$pb.TagNumber(5)
  $core.bool hasPending() => $_has(4);
  @$pb.TagNumber(5)
  void clearPending() => $_clearField(5);
  @$pb.TagNumber(5)
  $0.PendingSend ensurePending() => $_ensure(4);

  @$pb.TagNumber(6)
  $fixnum.Int64 get lastBlockId => $_getI64(5);
  @$pb.TagNumber(6)
  set lastBlockId($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasLastBlockId() => $_has(5);
  @$pb.TagNumber(6)
  void clearLastBlockId() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.bool get ended => $_getBF(6);
  @$pb.TagNumber(7)
  set ended($core.bool value) => $_setBool(6, value);
  @$pb.TagNumber(7)
  $core.bool hasEnded() => $_has(6);
  @$pb.TagNumber(7)
  void clearEnded() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.bool get rejected => $_getBF(7);
  @$pb.TagNumber(8)
  set rejected($core.bool value) => $_setBool(7, value);
  @$pb.TagNumber(8)
  $core.bool hasRejected() => $_has(7);
  @$pb.TagNumber(8)
  void clearRejected() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.bool get conflict => $_getBF(8);
  @$pb.TagNumber(9)
  set conflict($core.bool value) => $_setBool(8, value);
  @$pb.TagNumber(9)
  $core.bool hasConflict() => $_has(8);
  @$pb.TagNumber(9)
  void clearConflict() => $_clearField(9);

  @$pb.TagNumber(10)
  $core.bool get hasMore => $_getBF(9);
  @$pb.TagNumber(10)
  set hasMore($core.bool value) => $_setBool(9, value);
  @$pb.TagNumber(10)
  $core.bool hasHasMore() => $_has(9);
  @$pb.TagNumber(10)
  void clearHasMore() => $_clearField(10);

  /// On account changes only. Existing chat positions and pending IDs belong
  /// to the newly authenticated owner. Never includes credentials or bodies.
  @$pb.TagNumber(11)
  $0.RuntimeState get restored => $_getN(10);
  @$pb.TagNumber(11)
  set restored($0.RuntimeState value) => $_setField(11, value);
  @$pb.TagNumber(11)
  $core.bool hasRestored() => $_has(10);
  @$pb.TagNumber(11)
  void clearRestored() => $_clearField(11);
  @$pb.TagNumber(11)
  $0.RuntimeState ensureRestored() => $_ensure(10);
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
