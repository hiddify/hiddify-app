// This is a generated file - do not edit.
//
// Generated from v2/hcore/hcore.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names

import 'dart:core' as $core;

import 'package:fixnum/fixnum.dart' as $fixnum;
import 'package:protobuf/protobuf.dart' as $pb;

import '../../google/protobuf/timestamp.pb.dart' as $0;
import '../hcommon/common.pbenum.dart' as $1;
import 'hcore.pbenum.dart';

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

export 'hcore.pbenum.dart';

class CoreInfoResponse extends $pb.GeneratedMessage {
  factory CoreInfoResponse({
    CoreStates? coreState,
    MessageType? messageType,
    $core.String? message,
  }) {
    final result = create();
    if (coreState != null) result.coreState = coreState;
    if (messageType != null) result.messageType = messageType;
    if (message != null) result.message = message;
    return result;
  }

  CoreInfoResponse._();

  factory CoreInfoResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory CoreInfoResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CoreInfoResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aE<CoreStates>(1, _omitFieldNames ? '' : 'coreState',
        enumValues: CoreStates.values)
    ..aE<MessageType>(2, _omitFieldNames ? '' : 'messageType',
        enumValues: MessageType.values)
    ..aOS(3, _omitFieldNames ? '' : 'message')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CoreInfoResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CoreInfoResponse copyWith(void Function(CoreInfoResponse) updates) =>
      super.copyWith((message) => updates(message as CoreInfoResponse))
          as CoreInfoResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static CoreInfoResponse create() => CoreInfoResponse._();
  @$core.override
  CoreInfoResponse createEmptyInstance() => create();
  static $pb.PbList<CoreInfoResponse> createRepeated() =>
      $pb.PbList<CoreInfoResponse>();
  @$core.pragma('dart2js:noInline')
  static CoreInfoResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<CoreInfoResponse>(create);
  static CoreInfoResponse? _defaultInstance;

  @$pb.TagNumber(1)
  CoreStates get coreState => $_getN(0);
  @$pb.TagNumber(1)
  set coreState(CoreStates value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasCoreState() => $_has(0);
  @$pb.TagNumber(1)
  void clearCoreState() => $_clearField(1);

  @$pb.TagNumber(2)
  MessageType get messageType => $_getN(1);
  @$pb.TagNumber(2)
  set messageType(MessageType value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasMessageType() => $_has(1);
  @$pb.TagNumber(2)
  void clearMessageType() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get message => $_getSZ(2);
  @$pb.TagNumber(3)
  set message($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasMessage() => $_has(2);
  @$pb.TagNumber(3)
  void clearMessage() => $_clearField(3);
}

class StartRequest extends $pb.GeneratedMessage {
  factory StartRequest({
    $core.String? configPath,
    $core.String? configContent,
    $core.bool? disableMemoryLimit,
    $core.bool? delayStart,
    $core.bool? enableOldCommandServer,
    $core.bool? enableRawConfig,
    $core.String? configName,
  }) {
    final result = create();
    if (configPath != null) result.configPath = configPath;
    if (configContent != null) result.configContent = configContent;
    if (disableMemoryLimit != null)
      result.disableMemoryLimit = disableMemoryLimit;
    if (delayStart != null) result.delayStart = delayStart;
    if (enableOldCommandServer != null)
      result.enableOldCommandServer = enableOldCommandServer;
    if (enableRawConfig != null) result.enableRawConfig = enableRawConfig;
    if (configName != null) result.configName = configName;
    return result;
  }

  StartRequest._();

  factory StartRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory StartRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StartRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'configPath')
    ..aOS(2, _omitFieldNames ? '' : 'configContent')
    ..aOB(3, _omitFieldNames ? '' : 'disableMemoryLimit')
    ..aOB(4, _omitFieldNames ? '' : 'delayStart')
    ..aOB(5, _omitFieldNames ? '' : 'enableOldCommandServer')
    ..aOB(6, _omitFieldNames ? '' : 'enableRawConfig')
    ..aOS(7, _omitFieldNames ? '' : 'configName')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StartRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StartRequest copyWith(void Function(StartRequest) updates) =>
      super.copyWith((message) => updates(message as StartRequest))
          as StartRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static StartRequest create() => StartRequest._();
  @$core.override
  StartRequest createEmptyInstance() => create();
  static $pb.PbList<StartRequest> createRepeated() =>
      $pb.PbList<StartRequest>();
  @$core.pragma('dart2js:noInline')
  static StartRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<StartRequest>(create);
  static StartRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get configPath => $_getSZ(0);
  @$pb.TagNumber(1)
  set configPath($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasConfigPath() => $_has(0);
  @$pb.TagNumber(1)
  void clearConfigPath() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get configContent => $_getSZ(1);
  @$pb.TagNumber(2)
  set configContent($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasConfigContent() => $_has(1);
  @$pb.TagNumber(2)
  void clearConfigContent() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.bool get disableMemoryLimit => $_getBF(2);
  @$pb.TagNumber(3)
  set disableMemoryLimit($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDisableMemoryLimit() => $_has(2);
  @$pb.TagNumber(3)
  void clearDisableMemoryLimit() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.bool get delayStart => $_getBF(3);
  @$pb.TagNumber(4)
  set delayStart($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasDelayStart() => $_has(3);
  @$pb.TagNumber(4)
  void clearDelayStart() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.bool get enableOldCommandServer => $_getBF(4);
  @$pb.TagNumber(5)
  set enableOldCommandServer($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasEnableOldCommandServer() => $_has(4);
  @$pb.TagNumber(5)
  void clearEnableOldCommandServer() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.bool get enableRawConfig => $_getBF(5);
  @$pb.TagNumber(6)
  set enableRawConfig($core.bool value) => $_setBool(5, value);
  @$pb.TagNumber(6)
  $core.bool hasEnableRawConfig() => $_has(5);
  @$pb.TagNumber(6)
  void clearEnableRawConfig() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get configName => $_getSZ(6);
  @$pb.TagNumber(7)
  set configName($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasConfigName() => $_has(6);
  @$pb.TagNumber(7)
  void clearConfigName() => $_clearField(7);
}

class CloseRequest extends $pb.GeneratedMessage {
  factory CloseRequest({
    SetupMode? mode,
  }) {
    final result = create();
    if (mode != null) result.mode = mode;
    return result;
  }

  CloseRequest._();

  factory CloseRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory CloseRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CloseRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aE<SetupMode>(1, _omitFieldNames ? '' : 'mode',
        enumValues: SetupMode.values)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CloseRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CloseRequest copyWith(void Function(CloseRequest) updates) =>
      super.copyWith((message) => updates(message as CloseRequest))
          as CloseRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static CloseRequest create() => CloseRequest._();
  @$core.override
  CloseRequest createEmptyInstance() => create();
  static $pb.PbList<CloseRequest> createRepeated() =>
      $pb.PbList<CloseRequest>();
  @$core.pragma('dart2js:noInline')
  static CloseRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<CloseRequest>(create);
  static CloseRequest? _defaultInstance;

  @$pb.TagNumber(1)
  SetupMode get mode => $_getN(0);
  @$pb.TagNumber(1)
  set mode(SetupMode value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasMode() => $_has(0);
  @$pb.TagNumber(1)
  void clearMode() => $_clearField(1);
}

/// Define the message equivalent of SetupParameters
class SetupRequest extends $pb.GeneratedMessage {
  factory SetupRequest({
    $core.String? basePath,
    $core.String? workingDir,
    $core.String? tempDir,
    $fixnum.Int64? flutterStatusPort,
    $core.String? listen,
    $core.String? secret,
    $core.bool? debug,
    SetupMode? mode,
    $core.bool? fixAndroidStack,
  }) {
    final result = create();
    if (basePath != null) result.basePath = basePath;
    if (workingDir != null) result.workingDir = workingDir;
    if (tempDir != null) result.tempDir = tempDir;
    if (flutterStatusPort != null) result.flutterStatusPort = flutterStatusPort;
    if (listen != null) result.listen = listen;
    if (secret != null) result.secret = secret;
    if (debug != null) result.debug = debug;
    if (mode != null) result.mode = mode;
    if (fixAndroidStack != null) result.fixAndroidStack = fixAndroidStack;
    return result;
  }

  SetupRequest._();

  factory SetupRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory SetupRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SetupRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'basePath')
    ..aOS(2, _omitFieldNames ? '' : 'workingDir')
    ..aOS(3, _omitFieldNames ? '' : 'tempDir')
    ..aInt64(4, _omitFieldNames ? '' : 'flutterStatusPort')
    ..aOS(5, _omitFieldNames ? '' : 'listen')
    ..aOS(6, _omitFieldNames ? '' : 'secret')
    ..aOB(7, _omitFieldNames ? '' : 'debug')
    ..aE<SetupMode>(8, _omitFieldNames ? '' : 'mode',
        enumValues: SetupMode.values)
    ..aOB(9, _omitFieldNames ? '' : 'fixAndroidStack')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetupRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetupRequest copyWith(void Function(SetupRequest) updates) =>
      super.copyWith((message) => updates(message as SetupRequest))
          as SetupRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static SetupRequest create() => SetupRequest._();
  @$core.override
  SetupRequest createEmptyInstance() => create();
  static $pb.PbList<SetupRequest> createRepeated() =>
      $pb.PbList<SetupRequest>();
  @$core.pragma('dart2js:noInline')
  static SetupRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<SetupRequest>(create);
  static SetupRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get basePath => $_getSZ(0);
  @$pb.TagNumber(1)
  set basePath($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasBasePath() => $_has(0);
  @$pb.TagNumber(1)
  void clearBasePath() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get workingDir => $_getSZ(1);
  @$pb.TagNumber(2)
  set workingDir($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasWorkingDir() => $_has(1);
  @$pb.TagNumber(2)
  void clearWorkingDir() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get tempDir => $_getSZ(2);
  @$pb.TagNumber(3)
  set tempDir($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasTempDir() => $_has(2);
  @$pb.TagNumber(3)
  void clearTempDir() => $_clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get flutterStatusPort => $_getI64(3);
  @$pb.TagNumber(4)
  set flutterStatusPort($fixnum.Int64 value) => $_setInt64(3, value);
  @$pb.TagNumber(4)
  $core.bool hasFlutterStatusPort() => $_has(3);
  @$pb.TagNumber(4)
  void clearFlutterStatusPort() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get listen => $_getSZ(4);
  @$pb.TagNumber(5)
  set listen($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasListen() => $_has(4);
  @$pb.TagNumber(5)
  void clearListen() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get secret => $_getSZ(5);
  @$pb.TagNumber(6)
  set secret($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasSecret() => $_has(5);
  @$pb.TagNumber(6)
  void clearSecret() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.bool get debug => $_getBF(6);
  @$pb.TagNumber(7)
  set debug($core.bool value) => $_setBool(6, value);
  @$pb.TagNumber(7)
  $core.bool hasDebug() => $_has(6);
  @$pb.TagNumber(7)
  void clearDebug() => $_clearField(7);

  @$pb.TagNumber(8)
  SetupMode get mode => $_getN(7);
  @$pb.TagNumber(8)
  set mode(SetupMode value) => $_setField(8, value);
  @$pb.TagNumber(8)
  $core.bool hasMode() => $_has(7);
  @$pb.TagNumber(8)
  void clearMode() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.bool get fixAndroidStack => $_getBF(8);
  @$pb.TagNumber(9)
  set fixAndroidStack($core.bool value) => $_setBool(8, value);
  @$pb.TagNumber(9)
  $core.bool hasFixAndroidStack() => $_has(8);
  @$pb.TagNumber(9)
  void clearFixAndroidStack() => $_clearField(9);
}

class SystemInfo extends $pb.GeneratedMessage {
  factory SystemInfo({
    $fixnum.Int64? memory,
    $core.int? goroutines,
    $core.int? connectionsIn,
    $core.int? connectionsOut,
    $core.bool? trafficAvailable,
    $fixnum.Int64? uplink,
    $fixnum.Int64? downlink,
    $fixnum.Int64? uplinkTotal,
    $fixnum.Int64? downlinkTotal,
    $core.String? currentOutbound,
    $core.String? currentProfile,
  }) {
    final result = create();
    if (memory != null) result.memory = memory;
    if (goroutines != null) result.goroutines = goroutines;
    if (connectionsIn != null) result.connectionsIn = connectionsIn;
    if (connectionsOut != null) result.connectionsOut = connectionsOut;
    if (trafficAvailable != null) result.trafficAvailable = trafficAvailable;
    if (uplink != null) result.uplink = uplink;
    if (downlink != null) result.downlink = downlink;
    if (uplinkTotal != null) result.uplinkTotal = uplinkTotal;
    if (downlinkTotal != null) result.downlinkTotal = downlinkTotal;
    if (currentOutbound != null) result.currentOutbound = currentOutbound;
    if (currentProfile != null) result.currentProfile = currentProfile;
    return result;
  }

  SystemInfo._();

  factory SystemInfo.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory SystemInfo.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SystemInfo',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aInt64(1, _omitFieldNames ? '' : 'memory')
    ..aI(2, _omitFieldNames ? '' : 'goroutines')
    ..aI(3, _omitFieldNames ? '' : 'connectionsIn')
    ..aI(4, _omitFieldNames ? '' : 'connectionsOut')
    ..aOB(5, _omitFieldNames ? '' : 'trafficAvailable')
    ..aInt64(6, _omitFieldNames ? '' : 'uplink')
    ..aInt64(7, _omitFieldNames ? '' : 'downlink')
    ..aInt64(8, _omitFieldNames ? '' : 'uplinkTotal')
    ..aInt64(9, _omitFieldNames ? '' : 'downlinkTotal')
    ..aOS(10, _omitFieldNames ? '' : 'currentOutbound')
    ..aOS(11, _omitFieldNames ? '' : 'currentProfile')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SystemInfo clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SystemInfo copyWith(void Function(SystemInfo) updates) =>
      super.copyWith((message) => updates(message as SystemInfo)) as SystemInfo;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static SystemInfo create() => SystemInfo._();
  @$core.override
  SystemInfo createEmptyInstance() => create();
  static $pb.PbList<SystemInfo> createRepeated() => $pb.PbList<SystemInfo>();
  @$core.pragma('dart2js:noInline')
  static SystemInfo getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<SystemInfo>(create);
  static SystemInfo? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get memory => $_getI64(0);
  @$pb.TagNumber(1)
  set memory($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasMemory() => $_has(0);
  @$pb.TagNumber(1)
  void clearMemory() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.int get goroutines => $_getIZ(1);
  @$pb.TagNumber(2)
  set goroutines($core.int value) => $_setSignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasGoroutines() => $_has(1);
  @$pb.TagNumber(2)
  void clearGoroutines() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.int get connectionsIn => $_getIZ(2);
  @$pb.TagNumber(3)
  set connectionsIn($core.int value) => $_setSignedInt32(2, value);
  @$pb.TagNumber(3)
  $core.bool hasConnectionsIn() => $_has(2);
  @$pb.TagNumber(3)
  void clearConnectionsIn() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.int get connectionsOut => $_getIZ(3);
  @$pb.TagNumber(4)
  set connectionsOut($core.int value) => $_setSignedInt32(3, value);
  @$pb.TagNumber(4)
  $core.bool hasConnectionsOut() => $_has(3);
  @$pb.TagNumber(4)
  void clearConnectionsOut() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.bool get trafficAvailable => $_getBF(4);
  @$pb.TagNumber(5)
  set trafficAvailable($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasTrafficAvailable() => $_has(4);
  @$pb.TagNumber(5)
  void clearTrafficAvailable() => $_clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get uplink => $_getI64(5);
  @$pb.TagNumber(6)
  set uplink($fixnum.Int64 value) => $_setInt64(5, value);
  @$pb.TagNumber(6)
  $core.bool hasUplink() => $_has(5);
  @$pb.TagNumber(6)
  void clearUplink() => $_clearField(6);

  @$pb.TagNumber(7)
  $fixnum.Int64 get downlink => $_getI64(6);
  @$pb.TagNumber(7)
  set downlink($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasDownlink() => $_has(6);
  @$pb.TagNumber(7)
  void clearDownlink() => $_clearField(7);

  @$pb.TagNumber(8)
  $fixnum.Int64 get uplinkTotal => $_getI64(7);
  @$pb.TagNumber(8)
  set uplinkTotal($fixnum.Int64 value) => $_setInt64(7, value);
  @$pb.TagNumber(8)
  $core.bool hasUplinkTotal() => $_has(7);
  @$pb.TagNumber(8)
  void clearUplinkTotal() => $_clearField(8);

  @$pb.TagNumber(9)
  $fixnum.Int64 get downlinkTotal => $_getI64(8);
  @$pb.TagNumber(9)
  set downlinkTotal($fixnum.Int64 value) => $_setInt64(8, value);
  @$pb.TagNumber(9)
  $core.bool hasDownlinkTotal() => $_has(8);
  @$pb.TagNumber(9)
  void clearDownlinkTotal() => $_clearField(9);

  @$pb.TagNumber(10)
  $core.String get currentOutbound => $_getSZ(9);
  @$pb.TagNumber(10)
  set currentOutbound($core.String value) => $_setString(9, value);
  @$pb.TagNumber(10)
  $core.bool hasCurrentOutbound() => $_has(9);
  @$pb.TagNumber(10)
  void clearCurrentOutbound() => $_clearField(10);

  @$pb.TagNumber(11)
  $core.String get currentProfile => $_getSZ(10);
  @$pb.TagNumber(11)
  set currentProfile($core.String value) => $_setString(10, value);
  @$pb.TagNumber(11)
  $core.bool hasCurrentProfile() => $_has(10);
  @$pb.TagNumber(11)
  void clearCurrentProfile() => $_clearField(11);
}

class OutboundInfo extends $pb.GeneratedMessage {
  factory OutboundInfo({
    $core.String? tag,
    $core.String? type,
    $0.Timestamp? urlTestTime,
    $core.int? urlTestDelay,
    IpInfo? ipinfo,
    $core.bool? isSelected,
    $core.bool? isGroup,
    $core.bool? isSecure,
    $core.bool? isVisible,
    $core.int? port,
    $core.String? host,
    $core.String? tagDisplay,
    $core.String? groupSelectedTag,
    $core.String? groupSelectedTagDisplay,
    $fixnum.Int64? upload,
    $fixnum.Int64? download,
    $core.String? detour,
    Status? status,
    $fixnum.Int64? uploadSpeed,
    $core.bool? uploadTesting,
    $fixnum.Int64? downloadSpeed,
    $core.bool? downloadTesting,
    $core.bool? uploadSpeedCached,
    $core.bool? downloadSpeedCached,
    $core.String? error,
    $core.int? sortDelay,
    $core.bool? resting,
    $core.String? insecureReason,
    $core.bool? deepSearchAvailable,
    $core.Iterable<ServerUpgrade>? needsUpgrade,
    $fixnum.Int64? lastUse,
    IpInfo? serverIpinfo,
    $core.bool? uploadQueued,
    $core.bool? downloadQueued,
    AuthChallenge? authChallenge,
    TransferCheck? transferCheck,
    $core.Iterable<FieldError>? fieldErrors,
  }) {
    final result = create();
    if (tag != null) result.tag = tag;
    if (type != null) result.type = type;
    if (urlTestTime != null) result.urlTestTime = urlTestTime;
    if (urlTestDelay != null) result.urlTestDelay = urlTestDelay;
    if (ipinfo != null) result.ipinfo = ipinfo;
    if (isSelected != null) result.isSelected = isSelected;
    if (isGroup != null) result.isGroup = isGroup;
    if (isSecure != null) result.isSecure = isSecure;
    if (isVisible != null) result.isVisible = isVisible;
    if (port != null) result.port = port;
    if (host != null) result.host = host;
    if (tagDisplay != null) result.tagDisplay = tagDisplay;
    if (groupSelectedTag != null) result.groupSelectedTag = groupSelectedTag;
    if (groupSelectedTagDisplay != null)
      result.groupSelectedTagDisplay = groupSelectedTagDisplay;
    if (upload != null) result.upload = upload;
    if (download != null) result.download = download;
    if (detour != null) result.detour = detour;
    if (status != null) result.status = status;
    if (uploadSpeed != null) result.uploadSpeed = uploadSpeed;
    if (uploadTesting != null) result.uploadTesting = uploadTesting;
    if (downloadSpeed != null) result.downloadSpeed = downloadSpeed;
    if (downloadTesting != null) result.downloadTesting = downloadTesting;
    if (uploadSpeedCached != null) result.uploadSpeedCached = uploadSpeedCached;
    if (downloadSpeedCached != null)
      result.downloadSpeedCached = downloadSpeedCached;
    if (error != null) result.error = error;
    if (sortDelay != null) result.sortDelay = sortDelay;
    if (resting != null) result.resting = resting;
    if (insecureReason != null) result.insecureReason = insecureReason;
    if (deepSearchAvailable != null)
      result.deepSearchAvailable = deepSearchAvailable;
    if (needsUpgrade != null) result.needsUpgrade.addAll(needsUpgrade);
    if (lastUse != null) result.lastUse = lastUse;
    if (serverIpinfo != null) result.serverIpinfo = serverIpinfo;
    if (uploadQueued != null) result.uploadQueued = uploadQueued;
    if (downloadQueued != null) result.downloadQueued = downloadQueued;
    if (authChallenge != null) result.authChallenge = authChallenge;
    if (transferCheck != null) result.transferCheck = transferCheck;
    if (fieldErrors != null) result.fieldErrors.addAll(fieldErrors);
    return result;
  }

  OutboundInfo._();

  factory OutboundInfo.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory OutboundInfo.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'OutboundInfo',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'tag')
    ..aOS(2, _omitFieldNames ? '' : 'type')
    ..aOM<$0.Timestamp>(3, _omitFieldNames ? '' : 'urlTestTime',
        subBuilder: $0.Timestamp.create)
    ..aI(4, _omitFieldNames ? '' : 'urlTestDelay')
    ..aOM<IpInfo>(5, _omitFieldNames ? '' : 'ipinfo', subBuilder: IpInfo.create)
    ..aOB(6, _omitFieldNames ? '' : 'isSelected')
    ..aOB(7, _omitFieldNames ? '' : 'isGroup')
    ..aOB(8, _omitFieldNames ? '' : 'isSecure')
    ..aOB(9, _omitFieldNames ? '' : 'isVisible')
    ..aI(10, _omitFieldNames ? '' : 'port', fieldType: $pb.PbFieldType.OU3)
    ..aOS(11, _omitFieldNames ? '' : 'host')
    ..aOS(12, _omitFieldNames ? '' : 'tagDisplay')
    ..aOS(13, _omitFieldNames ? '' : 'groupSelectedTag')
    ..aOS(14, _omitFieldNames ? '' : 'groupSelectedTagDisplay')
    ..aInt64(15, _omitFieldNames ? '' : 'upload')
    ..aInt64(16, _omitFieldNames ? '' : 'download')
    ..aOS(17, _omitFieldNames ? '' : 'detour')
    ..aE<Status>(18, _omitFieldNames ? '' : 'status', enumValues: Status.values)
    ..aInt64(19, _omitFieldNames ? '' : 'uploadSpeed')
    ..aOB(20, _omitFieldNames ? '' : 'uploadTesting')
    ..aInt64(21, _omitFieldNames ? '' : 'downloadSpeed')
    ..aOB(22, _omitFieldNames ? '' : 'downloadTesting')
    ..aOB(23, _omitFieldNames ? '' : 'uploadSpeedCached')
    ..aOB(24, _omitFieldNames ? '' : 'downloadSpeedCached')
    ..aOS(25, _omitFieldNames ? '' : 'error')
    ..aI(26, _omitFieldNames ? '' : 'sortDelay')
    ..aOB(27, _omitFieldNames ? '' : 'resting')
    ..aOS(28, _omitFieldNames ? '' : 'insecureReason')
    ..aOB(29, _omitFieldNames ? '' : 'deepSearchAvailable')
    ..pPM<ServerUpgrade>(30, _omitFieldNames ? '' : 'needsUpgrade',
        subBuilder: ServerUpgrade.create)
    ..aInt64(31, _omitFieldNames ? '' : 'lastUse')
    ..aOM<IpInfo>(32, _omitFieldNames ? '' : 'serverIpinfo',
        subBuilder: IpInfo.create)
    ..aOB(33, _omitFieldNames ? '' : 'uploadQueued')
    ..aOB(34, _omitFieldNames ? '' : 'downloadQueued')
    ..aOM<AuthChallenge>(35, _omitFieldNames ? '' : 'authChallenge',
        subBuilder: AuthChallenge.create)
    ..aOM<TransferCheck>(36, _omitFieldNames ? '' : 'transferCheck',
        subBuilder: TransferCheck.create)
    ..pPM<FieldError>(37, _omitFieldNames ? '' : 'fieldErrors',
        subBuilder: FieldError.create)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  OutboundInfo clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  OutboundInfo copyWith(void Function(OutboundInfo) updates) =>
      super.copyWith((message) => updates(message as OutboundInfo))
          as OutboundInfo;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static OutboundInfo create() => OutboundInfo._();
  @$core.override
  OutboundInfo createEmptyInstance() => create();
  static $pb.PbList<OutboundInfo> createRepeated() =>
      $pb.PbList<OutboundInfo>();
  @$core.pragma('dart2js:noInline')
  static OutboundInfo getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<OutboundInfo>(create);
  static OutboundInfo? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get tag => $_getSZ(0);
  @$pb.TagNumber(1)
  set tag($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTag() => $_has(0);
  @$pb.TagNumber(1)
  void clearTag() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get type => $_getSZ(1);
  @$pb.TagNumber(2)
  set type($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasType() => $_has(1);
  @$pb.TagNumber(2)
  void clearType() => $_clearField(2);

  @$pb.TagNumber(3)
  $0.Timestamp get urlTestTime => $_getN(2);
  @$pb.TagNumber(3)
  set urlTestTime($0.Timestamp value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasUrlTestTime() => $_has(2);
  @$pb.TagNumber(3)
  void clearUrlTestTime() => $_clearField(3);
  @$pb.TagNumber(3)
  $0.Timestamp ensureUrlTestTime() => $_ensure(2);

  @$pb.TagNumber(4)
  $core.int get urlTestDelay => $_getIZ(3);
  @$pb.TagNumber(4)
  set urlTestDelay($core.int value) => $_setSignedInt32(3, value);
  @$pb.TagNumber(4)
  $core.bool hasUrlTestDelay() => $_has(3);
  @$pb.TagNumber(4)
  void clearUrlTestDelay() => $_clearField(4);

  @$pb.TagNumber(5)
  IpInfo get ipinfo => $_getN(4);
  @$pb.TagNumber(5)
  set ipinfo(IpInfo value) => $_setField(5, value);
  @$pb.TagNumber(5)
  $core.bool hasIpinfo() => $_has(4);
  @$pb.TagNumber(5)
  void clearIpinfo() => $_clearField(5);
  @$pb.TagNumber(5)
  IpInfo ensureIpinfo() => $_ensure(4);

  @$pb.TagNumber(6)
  $core.bool get isSelected => $_getBF(5);
  @$pb.TagNumber(6)
  set isSelected($core.bool value) => $_setBool(5, value);
  @$pb.TagNumber(6)
  $core.bool hasIsSelected() => $_has(5);
  @$pb.TagNumber(6)
  void clearIsSelected() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.bool get isGroup => $_getBF(6);
  @$pb.TagNumber(7)
  set isGroup($core.bool value) => $_setBool(6, value);
  @$pb.TagNumber(7)
  $core.bool hasIsGroup() => $_has(6);
  @$pb.TagNumber(7)
  void clearIsGroup() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.bool get isSecure => $_getBF(7);
  @$pb.TagNumber(8)
  set isSecure($core.bool value) => $_setBool(7, value);
  @$pb.TagNumber(8)
  $core.bool hasIsSecure() => $_has(7);
  @$pb.TagNumber(8)
  void clearIsSecure() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.bool get isVisible => $_getBF(8);
  @$pb.TagNumber(9)
  set isVisible($core.bool value) => $_setBool(8, value);
  @$pb.TagNumber(9)
  $core.bool hasIsVisible() => $_has(8);
  @$pb.TagNumber(9)
  void clearIsVisible() => $_clearField(9);

  @$pb.TagNumber(10)
  $core.int get port => $_getIZ(9);
  @$pb.TagNumber(10)
  set port($core.int value) => $_setUnsignedInt32(9, value);
  @$pb.TagNumber(10)
  $core.bool hasPort() => $_has(9);
  @$pb.TagNumber(10)
  void clearPort() => $_clearField(10);

  @$pb.TagNumber(11)
  $core.String get host => $_getSZ(10);
  @$pb.TagNumber(11)
  set host($core.String value) => $_setString(10, value);
  @$pb.TagNumber(11)
  $core.bool hasHost() => $_has(10);
  @$pb.TagNumber(11)
  void clearHost() => $_clearField(11);

  @$pb.TagNumber(12)
  $core.String get tagDisplay => $_getSZ(11);
  @$pb.TagNumber(12)
  set tagDisplay($core.String value) => $_setString(11, value);
  @$pb.TagNumber(12)
  $core.bool hasTagDisplay() => $_has(11);
  @$pb.TagNumber(12)
  void clearTagDisplay() => $_clearField(12);

  @$pb.TagNumber(13)
  $core.String get groupSelectedTag => $_getSZ(12);
  @$pb.TagNumber(13)
  set groupSelectedTag($core.String value) => $_setString(12, value);
  @$pb.TagNumber(13)
  $core.bool hasGroupSelectedTag() => $_has(12);
  @$pb.TagNumber(13)
  void clearGroupSelectedTag() => $_clearField(13);

  @$pb.TagNumber(14)
  $core.String get groupSelectedTagDisplay => $_getSZ(13);
  @$pb.TagNumber(14)
  set groupSelectedTagDisplay($core.String value) => $_setString(13, value);
  @$pb.TagNumber(14)
  $core.bool hasGroupSelectedTagDisplay() => $_has(13);
  @$pb.TagNumber(14)
  void clearGroupSelectedTagDisplay() => $_clearField(14);

  @$pb.TagNumber(15)
  $fixnum.Int64 get upload => $_getI64(14);
  @$pb.TagNumber(15)
  set upload($fixnum.Int64 value) => $_setInt64(14, value);
  @$pb.TagNumber(15)
  $core.bool hasUpload() => $_has(14);
  @$pb.TagNumber(15)
  void clearUpload() => $_clearField(15);

  @$pb.TagNumber(16)
  $fixnum.Int64 get download => $_getI64(15);
  @$pb.TagNumber(16)
  set download($fixnum.Int64 value) => $_setInt64(15, value);
  @$pb.TagNumber(16)
  $core.bool hasDownload() => $_has(15);
  @$pb.TagNumber(16)
  void clearDownload() => $_clearField(16);

  @$pb.TagNumber(17)
  $core.String get detour => $_getSZ(16);
  @$pb.TagNumber(17)
  set detour($core.String value) => $_setString(16, value);
  @$pb.TagNumber(17)
  $core.bool hasDetour() => $_has(16);
  @$pb.TagNumber(17)
  void clearDetour() => $_clearField(17);

  @$pb.TagNumber(18)
  Status get status => $_getN(17);
  @$pb.TagNumber(18)
  set status(Status value) => $_setField(18, value);
  @$pb.TagNumber(18)
  $core.bool hasStatus() => $_has(17);
  @$pb.TagNumber(18)
  void clearStatus() => $_clearField(18);

  @$pb.TagNumber(19)
  $fixnum.Int64 get uploadSpeed => $_getI64(18);
  @$pb.TagNumber(19)
  set uploadSpeed($fixnum.Int64 value) => $_setInt64(18, value);
  @$pb.TagNumber(19)
  $core.bool hasUploadSpeed() => $_has(18);
  @$pb.TagNumber(19)
  void clearUploadSpeed() => $_clearField(19);

  @$pb.TagNumber(20)
  $core.bool get uploadTesting => $_getBF(19);
  @$pb.TagNumber(20)
  set uploadTesting($core.bool value) => $_setBool(19, value);
  @$pb.TagNumber(20)
  $core.bool hasUploadTesting() => $_has(19);
  @$pb.TagNumber(20)
  void clearUploadTesting() => $_clearField(20);

  @$pb.TagNumber(21)
  $fixnum.Int64 get downloadSpeed => $_getI64(20);
  @$pb.TagNumber(21)
  set downloadSpeed($fixnum.Int64 value) => $_setInt64(20, value);
  @$pb.TagNumber(21)
  $core.bool hasDownloadSpeed() => $_has(20);
  @$pb.TagNumber(21)
  void clearDownloadSpeed() => $_clearField(21);

  @$pb.TagNumber(22)
  $core.bool get downloadTesting => $_getBF(21);
  @$pb.TagNumber(22)
  set downloadTesting($core.bool value) => $_setBool(21, value);
  @$pb.TagNumber(22)
  $core.bool hasDownloadTesting() => $_has(21);
  @$pb.TagNumber(22)
  void clearDownloadTesting() => $_clearField(22);

  @$pb.TagNumber(23)
  $core.bool get uploadSpeedCached => $_getBF(22);
  @$pb.TagNumber(23)
  set uploadSpeedCached($core.bool value) => $_setBool(22, value);
  @$pb.TagNumber(23)
  $core.bool hasUploadSpeedCached() => $_has(22);
  @$pb.TagNumber(23)
  void clearUploadSpeedCached() => $_clearField(23);

  @$pb.TagNumber(24)
  $core.bool get downloadSpeedCached => $_getBF(23);
  @$pb.TagNumber(24)
  set downloadSpeedCached($core.bool value) => $_setBool(23, value);
  @$pb.TagNumber(24)
  $core.bool hasDownloadSpeedCached() => $_has(23);
  @$pb.TagNumber(24)
  void clearDownloadSpeedCached() => $_clearField(24);

  @$pb.TagNumber(25)
  $core.String get error => $_getSZ(24);
  @$pb.TagNumber(25)
  set error($core.String value) => $_setString(24, value);
  @$pb.TagNumber(25)
  $core.bool hasError() => $_has(24);
  @$pb.TagNumber(25)
  void clearError() => $_clearField(25);

  @$pb.TagNumber(26)
  $core.int get sortDelay => $_getIZ(25);
  @$pb.TagNumber(26)
  set sortDelay($core.int value) => $_setSignedInt32(25, value);
  @$pb.TagNumber(26)
  $core.bool hasSortDelay() => $_has(25);
  @$pb.TagNumber(26)
  void clearSortDelay() => $_clearField(26);

  @$pb.TagNumber(27)
  $core.bool get resting => $_getBF(26);
  @$pb.TagNumber(27)
  set resting($core.bool value) => $_setBool(26, value);
  @$pb.TagNumber(27)
  $core.bool hasResting() => $_has(26);
  @$pb.TagNumber(27)
  void clearResting() => $_clearField(27);

  @$pb.TagNumber(28)
  $core.String get insecureReason => $_getSZ(27);
  @$pb.TagNumber(28)
  set insecureReason($core.String value) => $_setString(27, value);
  @$pb.TagNumber(28)
  $core.bool hasInsecureReason() => $_has(27);
  @$pb.TagNumber(28)
  void clearInsecureReason() => $_clearField(28);

  @$pb.TagNumber(29)
  $core.bool get deepSearchAvailable => $_getBF(28);
  @$pb.TagNumber(29)
  set deepSearchAvailable($core.bool value) => $_setBool(28, value);
  @$pb.TagNumber(29)
  $core.bool hasDeepSearchAvailable() => $_has(28);
  @$pb.TagNumber(29)
  void clearDeepSearchAvailable() => $_clearField(29);

  @$pb.TagNumber(30)
  $pb.PbList<ServerUpgrade> get needsUpgrade => $_getList(29);

  @$pb.TagNumber(31)
  $fixnum.Int64 get lastUse => $_getI64(30);
  @$pb.TagNumber(31)
  set lastUse($fixnum.Int64 value) => $_setInt64(30, value);
  @$pb.TagNumber(31)
  $core.bool hasLastUse() => $_has(30);
  @$pb.TagNumber(31)
  void clearLastUse() => $_clearField(31);

  @$pb.TagNumber(32)
  IpInfo get serverIpinfo => $_getN(31);
  @$pb.TagNumber(32)
  set serverIpinfo(IpInfo value) => $_setField(32, value);
  @$pb.TagNumber(32)
  $core.bool hasServerIpinfo() => $_has(31);
  @$pb.TagNumber(32)
  void clearServerIpinfo() => $_clearField(32);
  @$pb.TagNumber(32)
  IpInfo ensureServerIpinfo() => $_ensure(31);

  @$pb.TagNumber(33)
  $core.bool get uploadQueued => $_getBF(32);
  @$pb.TagNumber(33)
  set uploadQueued($core.bool value) => $_setBool(32, value);
  @$pb.TagNumber(33)
  $core.bool hasUploadQueued() => $_has(32);
  @$pb.TagNumber(33)
  void clearUploadQueued() => $_clearField(33);

  @$pb.TagNumber(34)
  $core.bool get downloadQueued => $_getBF(33);
  @$pb.TagNumber(34)
  set downloadQueued($core.bool value) => $_setBool(33, value);
  @$pb.TagNumber(34)
  $core.bool hasDownloadQueued() => $_has(33);
  @$pb.TagNumber(34)
  void clearDownloadQueued() => $_clearField(34);

  @$pb.TagNumber(35)
  AuthChallenge get authChallenge => $_getN(34);
  @$pb.TagNumber(35)
  set authChallenge(AuthChallenge value) => $_setField(35, value);
  @$pb.TagNumber(35)
  $core.bool hasAuthChallenge() => $_has(34);
  @$pb.TagNumber(35)
  void clearAuthChallenge() => $_clearField(35);
  @$pb.TagNumber(35)
  AuthChallenge ensureAuthChallenge() => $_ensure(34);

  @$pb.TagNumber(36)
  TransferCheck get transferCheck => $_getN(35);
  @$pb.TagNumber(36)
  set transferCheck(TransferCheck value) => $_setField(36, value);
  @$pb.TagNumber(36)
  $core.bool hasTransferCheck() => $_has(35);
  @$pb.TagNumber(36)
  void clearTransferCheck() => $_clearField(36);
  @$pb.TagNumber(36)
  TransferCheck ensureTransferCheck() => $_ensure(35);

  @$pb.TagNumber(37)
  $pb.PbList<FieldError> get fieldErrors => $_getList(36);
}

/// FieldError is a field of a proxy's link that could not be read and is not used.
class FieldError extends $pb.GeneratedMessage {
  factory FieldError({
    $core.String? name,
    $core.String? reason,
  }) {
    final result = create();
    if (name != null) result.name = name;
    if (reason != null) result.reason = reason;
    return result;
  }

  FieldError._();

  factory FieldError.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory FieldError.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'FieldError',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'name')
    ..aOS(2, _omitFieldNames ? '' : 'reason')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  FieldError clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  FieldError copyWith(void Function(FieldError) updates) =>
      super.copyWith((message) => updates(message as FieldError)) as FieldError;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static FieldError create() => FieldError._();
  @$core.override
  FieldError createEmptyInstance() => create();
  static $pb.PbList<FieldError> createRepeated() => $pb.PbList<FieldError>();
  @$core.pragma('dart2js:noInline')
  static FieldError getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<FieldError>(create);
  static FieldError? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get name => $_getSZ(0);
  @$pb.TagNumber(1)
  set name($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasName() => $_has(0);
  @$pb.TagNumber(1)
  void clearName() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get reason => $_getSZ(1);
  @$pb.TagNumber(2)
  set reason($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasReason() => $_has(1);
  @$pb.TagNumber(2)
  void clearReason() => $_clearField(2);
}

/// AuthChallenge is a form a VPN server (OpenConnect, OpenVPN) shows during the login, such as one for
/// a one-time code. Its login stays open until it is answered or the server gives up. When error also
/// says "authentication failed" without "dynamic challenge required", what it refused is the profile's
/// user name and password: those are corrected in the profile instead.
class AuthChallenge extends $pb.GeneratedMessage {
  factory AuthChallenge({
    $core.String? id,
    $core.String? message,
    $core.String? error,
    $core.Iterable<AuthField>? fields,
    AuthBrowser? browser,
  }) {
    final result = create();
    if (id != null) result.id = id;
    if (message != null) result.message = message;
    if (error != null) result.error = error;
    if (fields != null) result.fields.addAll(fields);
    if (browser != null) result.browser = browser;
    return result;
  }

  AuthChallenge._();

  factory AuthChallenge.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory AuthChallenge.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AuthChallenge',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aOS(2, _omitFieldNames ? '' : 'message')
    ..aOS(3, _omitFieldNames ? '' : 'error')
    ..pPM<AuthField>(4, _omitFieldNames ? '' : 'fields',
        subBuilder: AuthField.create)
    ..aOM<AuthBrowser>(5, _omitFieldNames ? '' : 'browser',
        subBuilder: AuthBrowser.create)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AuthChallenge clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AuthChallenge copyWith(void Function(AuthChallenge) updates) =>
      super.copyWith((message) => updates(message as AuthChallenge))
          as AuthChallenge;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static AuthChallenge create() => AuthChallenge._();
  @$core.override
  AuthChallenge createEmptyInstance() => create();
  static $pb.PbList<AuthChallenge> createRepeated() =>
      $pb.PbList<AuthChallenge>();
  @$core.pragma('dart2js:noInline')
  static AuthChallenge getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<AuthChallenge>(create);
  static AuthChallenge? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get message => $_getSZ(1);
  @$pb.TagNumber(2)
  set message($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasMessage() => $_has(1);
  @$pb.TagNumber(2)
  void clearMessage() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get error => $_getSZ(2);
  @$pb.TagNumber(3)
  set error($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasError() => $_has(2);
  @$pb.TagNumber(3)
  void clearError() => $_clearField(3);

  @$pb.TagNumber(4)
  $pb.PbList<AuthField> get fields => $_getList(3);

  @$pb.TagNumber(5)
  AuthBrowser get browser => $_getN(4);
  @$pb.TagNumber(5)
  set browser(AuthBrowser value) => $_setField(5, value);
  @$pb.TagNumber(5)
  $core.bool hasBrowser() => $_has(4);
  @$pb.TagNumber(5)
  void clearBrowser() => $_clearField(5);
  @$pb.TagNumber(5)
  AuthBrowser ensureBrowser() => $_ensure(4);
}

/// AuthBrowser is a web page the user signs in on, for a server with single sign-on (SAML). The app opens it
/// in a browser of its own, through SignInProxy, and answers with an AuthBrowserResult once the page reached
/// what the server waits for: one of callback_prefixes, cookies or headers is set.
class AuthBrowser extends $pb.GeneratedMessage {
  factory AuthBrowser({
    $core.String? url,
    $core.Iterable<$core.String>? callbackPrefixes,
    $core.String? finalUrl,
    $core.Iterable<$core.String>? cookies,
    $core.Iterable<$core.String>? earlyCookies,
    $core.Iterable<$core.String>? headers,
    $core.Iterable<$core.String>? alternativeHeaders,
  }) {
    final result = create();
    if (url != null) result.url = url;
    if (callbackPrefixes != null)
      result.callbackPrefixes.addAll(callbackPrefixes);
    if (finalUrl != null) result.finalUrl = finalUrl;
    if (cookies != null) result.cookies.addAll(cookies);
    if (earlyCookies != null) result.earlyCookies.addAll(earlyCookies);
    if (headers != null) result.headers.addAll(headers);
    if (alternativeHeaders != null)
      result.alternativeHeaders.addAll(alternativeHeaders);
    return result;
  }

  AuthBrowser._();

  factory AuthBrowser.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory AuthBrowser.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AuthBrowser',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'url')
    ..pPS(2, _omitFieldNames ? '' : 'callbackPrefixes')
    ..aOS(3, _omitFieldNames ? '' : 'finalUrl')
    ..pPS(4, _omitFieldNames ? '' : 'cookies')
    ..pPS(5, _omitFieldNames ? '' : 'earlyCookies')
    ..pPS(6, _omitFieldNames ? '' : 'headers')
    ..pPS(7, _omitFieldNames ? '' : 'alternativeHeaders')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AuthBrowser clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AuthBrowser copyWith(void Function(AuthBrowser) updates) =>
      super.copyWith((message) => updates(message as AuthBrowser))
          as AuthBrowser;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static AuthBrowser create() => AuthBrowser._();
  @$core.override
  AuthBrowser createEmptyInstance() => create();
  static $pb.PbList<AuthBrowser> createRepeated() => $pb.PbList<AuthBrowser>();
  @$core.pragma('dart2js:noInline')
  static AuthBrowser getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<AuthBrowser>(create);
  static AuthBrowser? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get url => $_getSZ(0);
  @$pb.TagNumber(1)
  set url($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasUrl() => $_has(0);
  @$pb.TagNumber(1)
  void clearUrl() => $_clearField(1);

  @$pb.TagNumber(2)
  $pb.PbList<$core.String> get callbackPrefixes => $_getList(1);

  @$pb.TagNumber(3)
  $core.String get finalUrl => $_getSZ(2);
  @$pb.TagNumber(3)
  set finalUrl($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasFinalUrl() => $_has(2);
  @$pb.TagNumber(3)
  void clearFinalUrl() => $_clearField(3);

  @$pb.TagNumber(4)
  $pb.PbList<$core.String> get cookies => $_getList(3);

  @$pb.TagNumber(5)
  $pb.PbList<$core.String> get earlyCookies => $_getList(4);

  @$pb.TagNumber(6)
  $pb.PbList<$core.String> get headers => $_getList(5);

  @$pb.TagNumber(7)
  $pb.PbList<$core.String> get alternativeHeaders => $_getList(6);
}

class AuthField extends $pb.GeneratedMessage {
  factory AuthField({
    $core.String? key,
    $core.String? name,
    $core.String? label,
    $core.String? kind,
    $core.String? value,
    $core.Iterable<AuthChoice>? options,
  }) {
    final result = create();
    if (key != null) result.key = key;
    if (name != null) result.name = name;
    if (label != null) result.label = label;
    if (kind != null) result.kind = kind;
    if (value != null) result.value = value;
    if (options != null) result.options.addAll(options);
    return result;
  }

  AuthField._();

  factory AuthField.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory AuthField.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AuthField',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'key')
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..aOS(3, _omitFieldNames ? '' : 'label')
    ..aOS(4, _omitFieldNames ? '' : 'kind')
    ..aOS(5, _omitFieldNames ? '' : 'value')
    ..pPM<AuthChoice>(6, _omitFieldNames ? '' : 'options',
        subBuilder: AuthChoice.create)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AuthField clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AuthField copyWith(void Function(AuthField) updates) =>
      super.copyWith((message) => updates(message as AuthField)) as AuthField;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static AuthField create() => AuthField._();
  @$core.override
  AuthField createEmptyInstance() => create();
  static $pb.PbList<AuthField> createRepeated() => $pb.PbList<AuthField>();
  @$core.pragma('dart2js:noInline')
  static AuthField getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<AuthField>(create);
  static AuthField? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get key => $_getSZ(0);
  @$pb.TagNumber(1)
  set key($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasKey() => $_has(0);
  @$pb.TagNumber(1)
  void clearKey() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get label => $_getSZ(2);
  @$pb.TagNumber(3)
  set label($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasLabel() => $_has(2);
  @$pb.TagNumber(3)
  void clearLabel() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get kind => $_getSZ(3);
  @$pb.TagNumber(4)
  set kind($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasKind() => $_has(3);
  @$pb.TagNumber(4)
  void clearKind() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get value => $_getSZ(4);
  @$pb.TagNumber(5)
  set value($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasValue() => $_has(4);
  @$pb.TagNumber(5)
  void clearValue() => $_clearField(5);

  @$pb.TagNumber(6)
  $pb.PbList<AuthChoice> get options => $_getList(5);
}

class AuthChoice extends $pb.GeneratedMessage {
  factory AuthChoice({
    $core.String? value,
    $core.String? label,
  }) {
    final result = create();
    if (value != null) result.value = value;
    if (label != null) result.label = label;
    return result;
  }

  AuthChoice._();

  factory AuthChoice.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory AuthChoice.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AuthChoice',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'value')
    ..aOS(2, _omitFieldNames ? '' : 'label')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AuthChoice clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AuthChoice copyWith(void Function(AuthChoice) updates) =>
      super.copyWith((message) => updates(message as AuthChoice)) as AuthChoice;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static AuthChoice create() => AuthChoice._();
  @$core.override
  AuthChoice createEmptyInstance() => create();
  static $pb.PbList<AuthChoice> createRepeated() => $pb.PbList<AuthChoice>();
  @$core.pragma('dart2js:noInline')
  static AuthChoice getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<AuthChoice>(create);
  static AuthChoice? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get value => $_getSZ(0);
  @$pb.TagNumber(1)
  set value($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasValue() => $_has(0);
  @$pb.TagNumber(1)
  void clearValue() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get label => $_getSZ(1);
  @$pb.TagNumber(2)
  set label($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasLabel() => $_has(1);
  @$pb.TagNumber(2)
  void clearLabel() => $_clearField(2);
}

class AnswerAuthChallengeRequest extends $pb.GeneratedMessage {
  factory AnswerAuthChallengeRequest({
    $core.String? tag,
    $core.String? id,
    $core.Iterable<$core.MapEntry<$core.String, $core.String>>? values,
    AuthBrowserResult? browser,
  }) {
    final result = create();
    if (tag != null) result.tag = tag;
    if (id != null) result.id = id;
    if (values != null) result.values.addEntries(values);
    if (browser != null) result.browser = browser;
    return result;
  }

  AnswerAuthChallengeRequest._();

  factory AnswerAuthChallengeRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory AnswerAuthChallengeRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AnswerAuthChallengeRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'tag')
    ..aOS(2, _omitFieldNames ? '' : 'id')
    ..m<$core.String, $core.String>(3, _omitFieldNames ? '' : 'values',
        entryClassName: 'AnswerAuthChallengeRequest.ValuesEntry',
        keyFieldType: $pb.PbFieldType.OS,
        valueFieldType: $pb.PbFieldType.OS,
        packageName: const $pb.PackageName('hcore'))
    ..aOM<AuthBrowserResult>(4, _omitFieldNames ? '' : 'browser',
        subBuilder: AuthBrowserResult.create)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AnswerAuthChallengeRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AnswerAuthChallengeRequest copyWith(
          void Function(AnswerAuthChallengeRequest) updates) =>
      super.copyWith(
              (message) => updates(message as AnswerAuthChallengeRequest))
          as AnswerAuthChallengeRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static AnswerAuthChallengeRequest create() => AnswerAuthChallengeRequest._();
  @$core.override
  AnswerAuthChallengeRequest createEmptyInstance() => create();
  static $pb.PbList<AnswerAuthChallengeRequest> createRepeated() =>
      $pb.PbList<AnswerAuthChallengeRequest>();
  @$core.pragma('dart2js:noInline')
  static AnswerAuthChallengeRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<AnswerAuthChallengeRequest>(create);
  static AnswerAuthChallengeRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get tag => $_getSZ(0);
  @$pb.TagNumber(1)
  set tag($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTag() => $_has(0);
  @$pb.TagNumber(1)
  void clearTag() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get id => $_getSZ(1);
  @$pb.TagNumber(2)
  set id($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasId() => $_has(1);
  @$pb.TagNumber(2)
  void clearId() => $_clearField(2);

  @$pb.TagNumber(3)
  $pb.PbMap<$core.String, $core.String> get values => $_getMap(2);

  @$pb.TagNumber(4)
  AuthBrowserResult get browser => $_getN(3);
  @$pb.TagNumber(4)
  set browser(AuthBrowserResult value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasBrowser() => $_has(3);
  @$pb.TagNumber(4)
  void clearBrowser() => $_clearField(4);
  @$pb.TagNumber(4)
  AuthBrowserResult ensureBrowser() => $_ensure(3);
}

class AuthBrowserResult extends $pb.GeneratedMessage {
  factory AuthBrowserResult({
    $core.String? finalUrl,
    $core.Iterable<$core.MapEntry<$core.String, $core.String>>? cookies,
    $core.Iterable<$core.MapEntry<$core.String, $core.String>>? headers,
  }) {
    final result = create();
    if (finalUrl != null) result.finalUrl = finalUrl;
    if (cookies != null) result.cookies.addEntries(cookies);
    if (headers != null) result.headers.addEntries(headers);
    return result;
  }

  AuthBrowserResult._();

  factory AuthBrowserResult.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory AuthBrowserResult.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AuthBrowserResult',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'finalUrl')
    ..m<$core.String, $core.String>(2, _omitFieldNames ? '' : 'cookies',
        entryClassName: 'AuthBrowserResult.CookiesEntry',
        keyFieldType: $pb.PbFieldType.OS,
        valueFieldType: $pb.PbFieldType.OS,
        packageName: const $pb.PackageName('hcore'))
    ..m<$core.String, $core.String>(3, _omitFieldNames ? '' : 'headers',
        entryClassName: 'AuthBrowserResult.HeadersEntry',
        keyFieldType: $pb.PbFieldType.OS,
        valueFieldType: $pb.PbFieldType.OS,
        packageName: const $pb.PackageName('hcore'))
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AuthBrowserResult clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AuthBrowserResult copyWith(void Function(AuthBrowserResult) updates) =>
      super.copyWith((message) => updates(message as AuthBrowserResult))
          as AuthBrowserResult;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static AuthBrowserResult create() => AuthBrowserResult._();
  @$core.override
  AuthBrowserResult createEmptyInstance() => create();
  static $pb.PbList<AuthBrowserResult> createRepeated() =>
      $pb.PbList<AuthBrowserResult>();
  @$core.pragma('dart2js:noInline')
  static AuthBrowserResult getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<AuthBrowserResult>(create);
  static AuthBrowserResult? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get finalUrl => $_getSZ(0);
  @$pb.TagNumber(1)
  set finalUrl($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasFinalUrl() => $_has(0);
  @$pb.TagNumber(1)
  void clearFinalUrl() => $_clearField(1);

  @$pb.TagNumber(2)
  $pb.PbMap<$core.String, $core.String> get cookies => $_getMap(1);

  @$pb.TagNumber(3)
  $pb.PbMap<$core.String, $core.String> get headers => $_getMap(2);
}

class SignInProxyRequest extends $pb.GeneratedMessage {
  factory SignInProxyRequest({
    $core.String? tag,
    $core.String? id,
  }) {
    final result = create();
    if (tag != null) result.tag = tag;
    if (id != null) result.id = id;
    return result;
  }

  SignInProxyRequest._();

  factory SignInProxyRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory SignInProxyRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SignInProxyRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'tag')
    ..aOS(2, _omitFieldNames ? '' : 'id')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SignInProxyRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SignInProxyRequest copyWith(void Function(SignInProxyRequest) updates) =>
      super.copyWith((message) => updates(message as SignInProxyRequest))
          as SignInProxyRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static SignInProxyRequest create() => SignInProxyRequest._();
  @$core.override
  SignInProxyRequest createEmptyInstance() => create();
  static $pb.PbList<SignInProxyRequest> createRepeated() =>
      $pb.PbList<SignInProxyRequest>();
  @$core.pragma('dart2js:noInline')
  static SignInProxyRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<SignInProxyRequest>(create);
  static SignInProxyRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get tag => $_getSZ(0);
  @$pb.TagNumber(1)
  set tag($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTag() => $_has(0);
  @$pb.TagNumber(1)
  void clearTag() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get id => $_getSZ(1);
  @$pb.TagNumber(2)
  set id($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasId() => $_has(1);
  @$pb.TagNumber(2)
  void clearId() => $_clearField(2);
}

class SignInProxyInfo extends $pb.GeneratedMessage {
  factory SignInProxyInfo({
    $core.int? port,
  }) {
    final result = create();
    if (port != null) result.port = port;
    return result;
  }

  SignInProxyInfo._();

  factory SignInProxyInfo.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory SignInProxyInfo.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SignInProxyInfo',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aI(1, _omitFieldNames ? '' : 'port')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SignInProxyInfo clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SignInProxyInfo copyWith(void Function(SignInProxyInfo) updates) =>
      super.copyWith((message) => updates(message as SignInProxyInfo))
          as SignInProxyInfo;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static SignInProxyInfo create() => SignInProxyInfo._();
  @$core.override
  SignInProxyInfo createEmptyInstance() => create();
  static $pb.PbList<SignInProxyInfo> createRepeated() =>
      $pb.PbList<SignInProxyInfo>();
  @$core.pragma('dart2js:noInline')
  static SignInProxyInfo getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<SignInProxyInfo>(create);
  static SignInProxyInfo? _defaultInstance;

  @$pb.TagNumber(1)
  $core.int get port => $_getIZ(0);
  @$pb.TagNumber(1)
  set port($core.int value) => $_setSignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasPort() => $_has(0);
  @$pb.TagNumber(1)
  void clearPort() => $_clearField(1);
}

/// ServerUpgrade is a compatibility path (hiddify-sing-box hiddify/sunset) that a proxy takes because
/// its server has not caught up with a client update. The app warns the user from warn_from, and the
/// path is off from remove_at: the server stops working unless it is upgraded.
class ServerUpgrade extends $pb.GeneratedMessage {
  factory ServerUpgrade({
    $core.String? id,
    $0.Timestamp? warnFrom,
    $0.Timestamp? removeAt,
  }) {
    final result = create();
    if (id != null) result.id = id;
    if (warnFrom != null) result.warnFrom = warnFrom;
    if (removeAt != null) result.removeAt = removeAt;
    return result;
  }

  ServerUpgrade._();

  factory ServerUpgrade.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory ServerUpgrade.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ServerUpgrade',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aOM<$0.Timestamp>(2, _omitFieldNames ? '' : 'warnFrom',
        subBuilder: $0.Timestamp.create)
    ..aOM<$0.Timestamp>(3, _omitFieldNames ? '' : 'removeAt',
        subBuilder: $0.Timestamp.create)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ServerUpgrade clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ServerUpgrade copyWith(void Function(ServerUpgrade) updates) =>
      super.copyWith((message) => updates(message as ServerUpgrade))
          as ServerUpgrade;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static ServerUpgrade create() => ServerUpgrade._();
  @$core.override
  ServerUpgrade createEmptyInstance() => create();
  static $pb.PbList<ServerUpgrade> createRepeated() =>
      $pb.PbList<ServerUpgrade>();
  @$core.pragma('dart2js:noInline')
  static ServerUpgrade getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ServerUpgrade>(create);
  static ServerUpgrade? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $0.Timestamp get warnFrom => $_getN(1);
  @$pb.TagNumber(2)
  set warnFrom($0.Timestamp value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasWarnFrom() => $_has(1);
  @$pb.TagNumber(2)
  void clearWarnFrom() => $_clearField(2);
  @$pb.TagNumber(2)
  $0.Timestamp ensureWarnFrom() => $_ensure(1);

  @$pb.TagNumber(3)
  $0.Timestamp get removeAt => $_getN(2);
  @$pb.TagNumber(3)
  set removeAt($0.Timestamp value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasRemoveAt() => $_has(2);
  @$pb.TagNumber(3)
  void clearRemoveAt() => $_clearField(3);
  @$pb.TagNumber(3)
  $0.Timestamp ensureRemoveAt() => $_ensure(2);
}

class IpInfo extends $pb.GeneratedMessage {
  factory IpInfo({
    $core.String? ip,
    $core.String? countryCode,
    $core.String? region,
    $core.String? city,
    $core.int? asn,
    $core.String? org,
    $core.double? latitude,
    $core.double? longitude,
    $core.String? postalCode,
    $core.bool? fromCache,
  }) {
    final result = create();
    if (ip != null) result.ip = ip;
    if (countryCode != null) result.countryCode = countryCode;
    if (region != null) result.region = region;
    if (city != null) result.city = city;
    if (asn != null) result.asn = asn;
    if (org != null) result.org = org;
    if (latitude != null) result.latitude = latitude;
    if (longitude != null) result.longitude = longitude;
    if (postalCode != null) result.postalCode = postalCode;
    if (fromCache != null) result.fromCache = fromCache;
    return result;
  }

  IpInfo._();

  factory IpInfo.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory IpInfo.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'IpInfo',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'ip')
    ..aOS(2, _omitFieldNames ? '' : 'country_code')
    ..aOS(3, _omitFieldNames ? '' : 'region')
    ..aOS(4, _omitFieldNames ? '' : 'city')
    ..aI(5, _omitFieldNames ? '' : 'asn')
    ..aOS(6, _omitFieldNames ? '' : 'org')
    ..aD(7, _omitFieldNames ? '' : 'latitude')
    ..aD(8, _omitFieldNames ? '' : 'longitude')
    ..aOS(9, _omitFieldNames ? '' : 'postal_code')
    ..aOB(10, _omitFieldNames ? '' : 'from_cache')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  IpInfo clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  IpInfo copyWith(void Function(IpInfo) updates) =>
      super.copyWith((message) => updates(message as IpInfo)) as IpInfo;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static IpInfo create() => IpInfo._();
  @$core.override
  IpInfo createEmptyInstance() => create();
  static $pb.PbList<IpInfo> createRepeated() => $pb.PbList<IpInfo>();
  @$core.pragma('dart2js:noInline')
  static IpInfo getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<IpInfo>(create);
  static IpInfo? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get ip => $_getSZ(0);
  @$pb.TagNumber(1)
  set ip($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasIp() => $_has(0);
  @$pb.TagNumber(1)
  void clearIp() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get countryCode => $_getSZ(1);
  @$pb.TagNumber(2)
  set countryCode($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasCountryCode() => $_has(1);
  @$pb.TagNumber(2)
  void clearCountryCode() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get region => $_getSZ(2);
  @$pb.TagNumber(3)
  set region($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasRegion() => $_has(2);
  @$pb.TagNumber(3)
  void clearRegion() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get city => $_getSZ(3);
  @$pb.TagNumber(4)
  set city($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasCity() => $_has(3);
  @$pb.TagNumber(4)
  void clearCity() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.int get asn => $_getIZ(4);
  @$pb.TagNumber(5)
  set asn($core.int value) => $_setSignedInt32(4, value);
  @$pb.TagNumber(5)
  $core.bool hasAsn() => $_has(4);
  @$pb.TagNumber(5)
  void clearAsn() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get org => $_getSZ(5);
  @$pb.TagNumber(6)
  set org($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasOrg() => $_has(5);
  @$pb.TagNumber(6)
  void clearOrg() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.double get latitude => $_getN(6);
  @$pb.TagNumber(7)
  set latitude($core.double value) => $_setDouble(6, value);
  @$pb.TagNumber(7)
  $core.bool hasLatitude() => $_has(6);
  @$pb.TagNumber(7)
  void clearLatitude() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.double get longitude => $_getN(7);
  @$pb.TagNumber(8)
  set longitude($core.double value) => $_setDouble(7, value);
  @$pb.TagNumber(8)
  $core.bool hasLongitude() => $_has(7);
  @$pb.TagNumber(8)
  void clearLongitude() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.String get postalCode => $_getSZ(8);
  @$pb.TagNumber(9)
  set postalCode($core.String value) => $_setString(8, value);
  @$pb.TagNumber(9)
  $core.bool hasPostalCode() => $_has(8);
  @$pb.TagNumber(9)
  void clearPostalCode() => $_clearField(9);

  @$pb.TagNumber(10)
  $core.bool get fromCache => $_getBF(9);
  @$pb.TagNumber(10)
  set fromCache($core.bool value) => $_setBool(9, value);
  @$pb.TagNumber(10)
  $core.bool hasFromCache() => $_has(9);
  @$pb.TagNumber(10)
  void clearFromCache() => $_clearField(10);
}

class OutboundGroup extends $pb.GeneratedMessage {
  factory OutboundGroup({
    $core.String? tag,
    $core.String? type,
    $core.String? selected,
    $core.bool? selectable,
    $core.bool? isExpand,
    $core.Iterable<OutboundInfo>? items,
    $core.bool? keepTopPicking,
    $core.Iterable<$core.String>? inUse,
  }) {
    final result = create();
    if (tag != null) result.tag = tag;
    if (type != null) result.type = type;
    if (selected != null) result.selected = selected;
    if (selectable != null) result.selectable = selectable;
    if (isExpand != null) result.isExpand = isExpand;
    if (items != null) result.items.addAll(items);
    if (keepTopPicking != null) result.keepTopPicking = keepTopPicking;
    if (inUse != null) result.inUse.addAll(inUse);
    return result;
  }

  OutboundGroup._();

  factory OutboundGroup.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory OutboundGroup.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'OutboundGroup',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'tag')
    ..aOS(2, _omitFieldNames ? '' : 'type')
    ..aOS(3, _omitFieldNames ? '' : 'selected')
    ..aOB(4, _omitFieldNames ? '' : 'selectable')
    ..aOB(5, _omitFieldNames ? '' : 'IsExpand', protoName: 'Is_expand')
    ..pPM<OutboundInfo>(6, _omitFieldNames ? '' : 'items',
        subBuilder: OutboundInfo.create)
    ..aOB(7, _omitFieldNames ? '' : 'keepTopPicking')
    ..pPS(8, _omitFieldNames ? '' : 'inUse')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  OutboundGroup clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  OutboundGroup copyWith(void Function(OutboundGroup) updates) =>
      super.copyWith((message) => updates(message as OutboundGroup))
          as OutboundGroup;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static OutboundGroup create() => OutboundGroup._();
  @$core.override
  OutboundGroup createEmptyInstance() => create();
  static $pb.PbList<OutboundGroup> createRepeated() =>
      $pb.PbList<OutboundGroup>();
  @$core.pragma('dart2js:noInline')
  static OutboundGroup getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<OutboundGroup>(create);
  static OutboundGroup? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get tag => $_getSZ(0);
  @$pb.TagNumber(1)
  set tag($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTag() => $_has(0);
  @$pb.TagNumber(1)
  void clearTag() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get type => $_getSZ(1);
  @$pb.TagNumber(2)
  set type($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasType() => $_has(1);
  @$pb.TagNumber(2)
  void clearType() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get selected => $_getSZ(2);
  @$pb.TagNumber(3)
  set selected($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasSelected() => $_has(2);
  @$pb.TagNumber(3)
  void clearSelected() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.bool get selectable => $_getBF(3);
  @$pb.TagNumber(4)
  set selectable($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasSelectable() => $_has(3);
  @$pb.TagNumber(4)
  void clearSelectable() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.bool get isExpand => $_getBF(4);
  @$pb.TagNumber(5)
  set isExpand($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasIsExpand() => $_has(4);
  @$pb.TagNumber(5)
  void clearIsExpand() => $_clearField(5);

  @$pb.TagNumber(6)
  $pb.PbList<OutboundInfo> get items => $_getList(5);

  @$pb.TagNumber(7)
  $core.bool get keepTopPicking => $_getBF(6);
  @$pb.TagNumber(7)
  set keepTopPicking($core.bool value) => $_setBool(6, value);
  @$pb.TagNumber(7)
  $core.bool hasKeepTopPicking() => $_has(6);
  @$pb.TagNumber(7)
  void clearKeepTopPicking() => $_clearField(7);

  @$pb.TagNumber(8)
  $pb.PbList<$core.String> get inUse => $_getList(7);
}

class OutboundGroupList extends $pb.GeneratedMessage {
  factory OutboundGroupList({
    $core.Iterable<OutboundGroup>? items,
    OutboundInfo? chainHop,
    $core.Iterable<OutboundInfo>? detours,
  }) {
    final result = create();
    if (items != null) result.items.addAll(items);
    if (chainHop != null) result.chainHop = chainHop;
    if (detours != null) result.detours.addAll(detours);
    return result;
  }

  OutboundGroupList._();

  factory OutboundGroupList.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory OutboundGroupList.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'OutboundGroupList',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..pPM<OutboundGroup>(1, _omitFieldNames ? '' : 'items',
        subBuilder: OutboundGroup.create)
    ..aOM<OutboundInfo>(2, _omitFieldNames ? '' : 'chainHop',
        subBuilder: OutboundInfo.create)
    ..pPM<OutboundInfo>(3, _omitFieldNames ? '' : 'detours',
        subBuilder: OutboundInfo.create)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  OutboundGroupList clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  OutboundGroupList copyWith(void Function(OutboundGroupList) updates) =>
      super.copyWith((message) => updates(message as OutboundGroupList))
          as OutboundGroupList;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static OutboundGroupList create() => OutboundGroupList._();
  @$core.override
  OutboundGroupList createEmptyInstance() => create();
  static $pb.PbList<OutboundGroupList> createRepeated() =>
      $pb.PbList<OutboundGroupList>();
  @$core.pragma('dart2js:noInline')
  static OutboundGroupList getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<OutboundGroupList>(create);
  static OutboundGroupList? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<OutboundGroup> get items => $_getList(0);

  @$pb.TagNumber(2)
  OutboundInfo get chainHop => $_getN(1);
  @$pb.TagNumber(2)
  set chainHop(OutboundInfo value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasChainHop() => $_has(1);
  @$pb.TagNumber(2)
  void clearChainHop() => $_clearField(2);
  @$pb.TagNumber(2)
  OutboundInfo ensureChainHop() => $_ensure(1);

  @$pb.TagNumber(3)
  $pb.PbList<OutboundInfo> get detours => $_getList(2);
}

class WarpAccount extends $pb.GeneratedMessage {
  factory WarpAccount({
    $core.String? accountId,
    $core.String? accessToken,
  }) {
    final result = create();
    if (accountId != null) result.accountId = accountId;
    if (accessToken != null) result.accessToken = accessToken;
    return result;
  }

  WarpAccount._();

  factory WarpAccount.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory WarpAccount.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'WarpAccount',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'accountId')
    ..aOS(2, _omitFieldNames ? '' : 'accessToken')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  WarpAccount clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  WarpAccount copyWith(void Function(WarpAccount) updates) =>
      super.copyWith((message) => updates(message as WarpAccount))
          as WarpAccount;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static WarpAccount create() => WarpAccount._();
  @$core.override
  WarpAccount createEmptyInstance() => create();
  static $pb.PbList<WarpAccount> createRepeated() => $pb.PbList<WarpAccount>();
  @$core.pragma('dart2js:noInline')
  static WarpAccount getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<WarpAccount>(create);
  static WarpAccount? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get accountId => $_getSZ(0);
  @$pb.TagNumber(1)
  set accountId($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasAccountId() => $_has(0);
  @$pb.TagNumber(1)
  void clearAccountId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get accessToken => $_getSZ(1);
  @$pb.TagNumber(2)
  set accessToken($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasAccessToken() => $_has(1);
  @$pb.TagNumber(2)
  void clearAccessToken() => $_clearField(2);
}

class WarpWireguardConfig extends $pb.GeneratedMessage {
  factory WarpWireguardConfig({
    $core.String? privateKey,
    $core.String? localAddressIpv4,
    $core.String? localAddressIpv6,
    $core.String? peerPublicKey,
    $core.String? clientId,
  }) {
    final result = create();
    if (privateKey != null) result.privateKey = privateKey;
    if (localAddressIpv4 != null) result.localAddressIpv4 = localAddressIpv4;
    if (localAddressIpv6 != null) result.localAddressIpv6 = localAddressIpv6;
    if (peerPublicKey != null) result.peerPublicKey = peerPublicKey;
    if (clientId != null) result.clientId = clientId;
    return result;
  }

  WarpWireguardConfig._();

  factory WarpWireguardConfig.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory WarpWireguardConfig.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'WarpWireguardConfig',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'private-key', protoName: 'private_key')
    ..aOS(2, _omitFieldNames ? '' : 'local-address-ipv4',
        protoName: 'local_address_ipv4')
    ..aOS(3, _omitFieldNames ? '' : 'local-address-ipv6',
        protoName: 'local_address_ipv6')
    ..aOS(4, _omitFieldNames ? '' : 'peer-public-key',
        protoName: 'peer_public_key')
    ..aOS(5, _omitFieldNames ? '' : 'client-id', protoName: 'client_id')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  WarpWireguardConfig clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  WarpWireguardConfig copyWith(void Function(WarpWireguardConfig) updates) =>
      super.copyWith((message) => updates(message as WarpWireguardConfig))
          as WarpWireguardConfig;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static WarpWireguardConfig create() => WarpWireguardConfig._();
  @$core.override
  WarpWireguardConfig createEmptyInstance() => create();
  static $pb.PbList<WarpWireguardConfig> createRepeated() =>
      $pb.PbList<WarpWireguardConfig>();
  @$core.pragma('dart2js:noInline')
  static WarpWireguardConfig getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<WarpWireguardConfig>(create);
  static WarpWireguardConfig? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get privateKey => $_getSZ(0);
  @$pb.TagNumber(1)
  set privateKey($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasPrivateKey() => $_has(0);
  @$pb.TagNumber(1)
  void clearPrivateKey() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get localAddressIpv4 => $_getSZ(1);
  @$pb.TagNumber(2)
  set localAddressIpv4($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasLocalAddressIpv4() => $_has(1);
  @$pb.TagNumber(2)
  void clearLocalAddressIpv4() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get localAddressIpv6 => $_getSZ(2);
  @$pb.TagNumber(3)
  set localAddressIpv6($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasLocalAddressIpv6() => $_has(2);
  @$pb.TagNumber(3)
  void clearLocalAddressIpv6() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get peerPublicKey => $_getSZ(3);
  @$pb.TagNumber(4)
  set peerPublicKey($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasPeerPublicKey() => $_has(3);
  @$pb.TagNumber(4)
  void clearPeerPublicKey() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get clientId => $_getSZ(4);
  @$pb.TagNumber(5)
  set clientId($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasClientId() => $_has(4);
  @$pb.TagNumber(5)
  void clearClientId() => $_clearField(5);
}

class WarpGenerationResponse extends $pb.GeneratedMessage {
  factory WarpGenerationResponse({
    WarpAccount? account,
    $core.String? log,
    WarpWireguardConfig? config,
  }) {
    final result = create();
    if (account != null) result.account = account;
    if (log != null) result.log = log;
    if (config != null) result.config = config;
    return result;
  }

  WarpGenerationResponse._();

  factory WarpGenerationResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory WarpGenerationResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'WarpGenerationResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOM<WarpAccount>(1, _omitFieldNames ? '' : 'account',
        subBuilder: WarpAccount.create)
    ..aOS(2, _omitFieldNames ? '' : 'log')
    ..aOM<WarpWireguardConfig>(3, _omitFieldNames ? '' : 'config',
        subBuilder: WarpWireguardConfig.create)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  WarpGenerationResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  WarpGenerationResponse copyWith(
          void Function(WarpGenerationResponse) updates) =>
      super.copyWith((message) => updates(message as WarpGenerationResponse))
          as WarpGenerationResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static WarpGenerationResponse create() => WarpGenerationResponse._();
  @$core.override
  WarpGenerationResponse createEmptyInstance() => create();
  static $pb.PbList<WarpGenerationResponse> createRepeated() =>
      $pb.PbList<WarpGenerationResponse>();
  @$core.pragma('dart2js:noInline')
  static WarpGenerationResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<WarpGenerationResponse>(create);
  static WarpGenerationResponse? _defaultInstance;

  @$pb.TagNumber(1)
  WarpAccount get account => $_getN(0);
  @$pb.TagNumber(1)
  set account(WarpAccount value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasAccount() => $_has(0);
  @$pb.TagNumber(1)
  void clearAccount() => $_clearField(1);
  @$pb.TagNumber(1)
  WarpAccount ensureAccount() => $_ensure(0);

  @$pb.TagNumber(2)
  $core.String get log => $_getSZ(1);
  @$pb.TagNumber(2)
  set log($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasLog() => $_has(1);
  @$pb.TagNumber(2)
  void clearLog() => $_clearField(2);

  @$pb.TagNumber(3)
  WarpWireguardConfig get config => $_getN(2);
  @$pb.TagNumber(3)
  set config(WarpWireguardConfig value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasConfig() => $_has(2);
  @$pb.TagNumber(3)
  void clearConfig() => $_clearField(3);
  @$pb.TagNumber(3)
  WarpWireguardConfig ensureConfig() => $_ensure(2);
}

class SystemProxyStatus extends $pb.GeneratedMessage {
  factory SystemProxyStatus({
    $core.bool? available,
    $core.bool? enabled,
  }) {
    final result = create();
    if (available != null) result.available = available;
    if (enabled != null) result.enabled = enabled;
    return result;
  }

  SystemProxyStatus._();

  factory SystemProxyStatus.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory SystemProxyStatus.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SystemProxyStatus',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOB(1, _omitFieldNames ? '' : 'available')
    ..aOB(2, _omitFieldNames ? '' : 'enabled')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SystemProxyStatus clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SystemProxyStatus copyWith(void Function(SystemProxyStatus) updates) =>
      super.copyWith((message) => updates(message as SystemProxyStatus))
          as SystemProxyStatus;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static SystemProxyStatus create() => SystemProxyStatus._();
  @$core.override
  SystemProxyStatus createEmptyInstance() => create();
  static $pb.PbList<SystemProxyStatus> createRepeated() =>
      $pb.PbList<SystemProxyStatus>();
  @$core.pragma('dart2js:noInline')
  static SystemProxyStatus getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<SystemProxyStatus>(create);
  static SystemProxyStatus? _defaultInstance;

  @$pb.TagNumber(1)
  $core.bool get available => $_getBF(0);
  @$pb.TagNumber(1)
  set available($core.bool value) => $_setBool(0, value);
  @$pb.TagNumber(1)
  $core.bool hasAvailable() => $_has(0);
  @$pb.TagNumber(1)
  void clearAvailable() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.bool get enabled => $_getBF(1);
  @$pb.TagNumber(2)
  set enabled($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasEnabled() => $_has(1);
  @$pb.TagNumber(2)
  void clearEnabled() => $_clearField(2);
}

class ParseRequest extends $pb.GeneratedMessage {
  factory ParseRequest({
    $core.String? content,
    $core.String? configPath,
    $core.String? tempPath,
    $core.bool? debug,
    $core.String? hwid,
    $core.String? password,
    $core.bool? unlock,
  }) {
    final result = create();
    if (content != null) result.content = content;
    if (configPath != null) result.configPath = configPath;
    if (tempPath != null) result.tempPath = tempPath;
    if (debug != null) result.debug = debug;
    if (hwid != null) result.hwid = hwid;
    if (password != null) result.password = password;
    if (unlock != null) result.unlock = unlock;
    return result;
  }

  ParseRequest._();

  factory ParseRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory ParseRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ParseRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'content')
    ..aOS(2, _omitFieldNames ? '' : 'configPath')
    ..aOS(3, _omitFieldNames ? '' : 'tempPath')
    ..aOB(4, _omitFieldNames ? '' : 'debug')
    ..aOS(5, _omitFieldNames ? '' : 'hwid')
    ..aOS(6, _omitFieldNames ? '' : 'password')
    ..aOB(7, _omitFieldNames ? '' : 'unlock')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ParseRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ParseRequest copyWith(void Function(ParseRequest) updates) =>
      super.copyWith((message) => updates(message as ParseRequest))
          as ParseRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static ParseRequest create() => ParseRequest._();
  @$core.override
  ParseRequest createEmptyInstance() => create();
  static $pb.PbList<ParseRequest> createRepeated() =>
      $pb.PbList<ParseRequest>();
  @$core.pragma('dart2js:noInline')
  static ParseRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ParseRequest>(create);
  static ParseRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get content => $_getSZ(0);
  @$pb.TagNumber(1)
  set content($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasContent() => $_has(0);
  @$pb.TagNumber(1)
  void clearContent() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get configPath => $_getSZ(1);
  @$pb.TagNumber(2)
  set configPath($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasConfigPath() => $_has(1);
  @$pb.TagNumber(2)
  void clearConfigPath() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get tempPath => $_getSZ(2);
  @$pb.TagNumber(3)
  set tempPath($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasTempPath() => $_has(2);
  @$pb.TagNumber(3)
  void clearTempPath() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.bool get debug => $_getBF(3);
  @$pb.TagNumber(4)
  set debug($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasDebug() => $_has(3);
  @$pb.TagNumber(4)
  void clearDebug() => $_clearField(4);

  /// This device's HWID: an encodify text locked for this device opens with it.
  @$pb.TagNumber(5)
  $core.String get hwid => $_getSZ(4);
  @$pb.TagNumber(5)
  set hwid($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasHwid() => $_has(4);
  @$pb.TagNumber(5)
  void clearHwid() => $_clearField(5);

  /// A password for an encodify text locked with one; with unlock, the decryption password of an
  /// encrypted config.
  @$pb.TagNumber(6)
  $core.String get password => $_getSZ(5);
  @$pb.TagNumber(6)
  set password($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasPassword() => $_has(5);
  @$pb.TagNumber(6)
  void clearPassword() => $_clearField(6);

  /// Turn an encrypted config into a plain one: it opens only with its decryption password.
  @$pb.TagNumber(7)
  $core.bool get unlock => $_getBF(6);
  @$pb.TagNumber(7)
  set unlock($core.bool value) => $_setBool(6, value);
  @$pb.TagNumber(7)
  $core.bool hasUnlock() => $_has(6);
  @$pb.TagNumber(7)
  void clearUnlock() => $_clearField(7);
}

class ParseResponse extends $pb.GeneratedMessage {
  factory ParseResponse({
    $1.ResponseCode? responseCode,
    $core.String? content,
    $core.String? message,
    Protection? protection,
    $core.bool? hasPassword,
    $core.bool? needPassword,
    $core.int? skippedLinks,
    $core.String? skippedReason,
    $core.Iterable<SkippedLink>? skipped,
  }) {
    final result = create();
    if (responseCode != null) result.responseCode = responseCode;
    if (content != null) result.content = content;
    if (message != null) result.message = message;
    if (protection != null) result.protection = protection;
    if (hasPassword != null) result.hasPassword = hasPassword;
    if (needPassword != null) result.needPassword = needPassword;
    if (skippedLinks != null) result.skippedLinks = skippedLinks;
    if (skippedReason != null) result.skippedReason = skippedReason;
    if (skipped != null) result.skipped.addAll(skipped);
    return result;
  }

  ParseResponse._();

  factory ParseResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory ParseResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ParseResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aE<$1.ResponseCode>(1, _omitFieldNames ? '' : 'responseCode',
        enumValues: $1.ResponseCode.values)
    ..aOS(2, _omitFieldNames ? '' : 'content')
    ..aOS(3, _omitFieldNames ? '' : 'message')
    ..aE<Protection>(4, _omitFieldNames ? '' : 'protection',
        enumValues: Protection.values)
    ..aOB(5, _omitFieldNames ? '' : 'hasPassword')
    ..aOB(6, _omitFieldNames ? '' : 'needPassword')
    ..aI(7, _omitFieldNames ? '' : 'skippedLinks')
    ..aOS(8, _omitFieldNames ? '' : 'skippedReason')
    ..pPM<SkippedLink>(9, _omitFieldNames ? '' : 'skipped',
        subBuilder: SkippedLink.create)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ParseResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ParseResponse copyWith(void Function(ParseResponse) updates) =>
      super.copyWith((message) => updates(message as ParseResponse))
          as ParseResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static ParseResponse create() => ParseResponse._();
  @$core.override
  ParseResponse createEmptyInstance() => create();
  static $pb.PbList<ParseResponse> createRepeated() =>
      $pb.PbList<ParseResponse>();
  @$core.pragma('dart2js:noInline')
  static ParseResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ParseResponse>(create);
  static ParseResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $1.ResponseCode get responseCode => $_getN(0);
  @$pb.TagNumber(1)
  set responseCode($1.ResponseCode value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasResponseCode() => $_has(0);
  @$pb.TagNumber(1)
  void clearResponseCode() => $_clearField(1);

  /// the stored config; empty for PROTECTION_FULL
  @$pb.TagNumber(2)
  $core.String get content => $_getSZ(1);
  @$pb.TagNumber(2)
  set content($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasContent() => $_has(1);
  @$pb.TagNumber(2)
  void clearContent() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get message => $_getSZ(2);
  @$pb.TagNumber(3)
  set message($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasMessage() => $_has(2);
  @$pb.TagNumber(3)
  void clearMessage() => $_clearField(3);

  @$pb.TagNumber(4)
  Protection get protection => $_getN(3);
  @$pb.TagNumber(4)
  set protection(Protection value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasProtection() => $_has(3);
  @$pb.TagNumber(4)
  void clearProtection() => $_clearField(4);

  /// the config has a decryption password, so it can be unlocked
  @$pb.TagNumber(5)
  $core.bool get hasPassword => $_getBF(4);
  @$pb.TagNumber(5)
  set hasPassword($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasHasPassword() => $_has(4);
  @$pb.TagNumber(5)
  void clearHasPassword() => $_clearField(5);

  /// the content is locked (an encodify password, or a wrong decryption password for unlock)
  @$pb.TagNumber(6)
  $core.bool get needPassword => $_getBF(5);
  @$pb.TagNumber(6)
  set needPassword($core.bool value) => $_setBool(5, value);
  @$pb.TagNumber(6)
  $core.bool hasNeedPassword() => $_has(5);
  @$pb.TagNumber(6)
  void clearNeedPassword() => $_clearField(6);

  /// how many links of the content could not be read and are not in the config, and why the first of
  /// them; the reason holds no part of the link
  @$pb.TagNumber(7)
  $core.int get skippedLinks => $_getIZ(6);
  @$pb.TagNumber(7)
  set skippedLinks($core.int value) => $_setSignedInt32(6, value);
  @$pb.TagNumber(7)
  $core.bool hasSkippedLinks() => $_has(6);
  @$pb.TagNumber(7)
  void clearSkippedLinks() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.String get skippedReason => $_getSZ(7);
  @$pb.TagNumber(8)
  set skippedReason($core.String value) => $_setString(7, value);
  @$pb.TagNumber(8)
  $core.bool hasSkippedReason() => $_has(7);
  @$pb.TagNumber(8)
  void clearSkippedReason() => $_clearField(8);

  /// each of those links; the first 200 when there are more
  @$pb.TagNumber(9)
  $pb.PbList<SkippedLink> get skipped => $_getList(8);
}

/// A link that could not be read. It holds no part of the link but its name.
class SkippedLink extends $pb.GeneratedMessage {
  factory SkippedLink({
    $core.int? number,
    $core.String? reason,
    $core.String? name,
  }) {
    final result = create();
    if (number != null) result.number = number;
    if (reason != null) result.reason = reason;
    if (name != null) result.name = name;
    return result;
  }

  SkippedLink._();

  factory SkippedLink.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory SkippedLink.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SkippedLink',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aI(1, _omitFieldNames ? '' : 'number')
    ..aOS(2, _omitFieldNames ? '' : 'reason')
    ..aOS(3, _omitFieldNames ? '' : 'name')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SkippedLink clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SkippedLink copyWith(void Function(SkippedLink) updates) =>
      super.copyWith((message) => updates(message as SkippedLink))
          as SkippedLink;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static SkippedLink create() => SkippedLink._();
  @$core.override
  SkippedLink createEmptyInstance() => create();
  static $pb.PbList<SkippedLink> createRepeated() => $pb.PbList<SkippedLink>();
  @$core.pragma('dart2js:noInline')
  static SkippedLink getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<SkippedLink>(create);
  static SkippedLink? _defaultInstance;

  /// its place among the configs of the content, from 1; comments and blank lines are not counted;
  /// 0 when it is not known (an Xray outbound, a Clash relay group)
  @$pb.TagNumber(1)
  $core.int get number => $_getIZ(0);
  @$pb.TagNumber(1)
  set number($core.int value) => $_setSignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasNumber() => $_has(0);
  @$pb.TagNumber(1)
  void clearNumber() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get reason => $_getSZ(1);
  @$pb.TagNumber(2)
  set reason($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasReason() => $_has(1);
  @$pb.TagNumber(2)
  void clearReason() => $_clearField(2);

  /// the name the link has, for the user and not for a log; empty when it has none
  @$pb.TagNumber(3)
  $core.String get name => $_getSZ(2);
  @$pb.TagNumber(3)
  set name($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasName() => $_has(2);
  @$pb.TagNumber(3)
  void clearName() => $_clearField(3);
}

class EncodifyEncodeRequest extends $pb.GeneratedMessage {
  factory EncodifyEncodeRequest({
    $core.List<$core.int>? content,
    $core.String? method,
    $core.String? lang,
    $core.String? secret,
    $core.String? carrier,
  }) {
    final result = create();
    if (content != null) result.content = content;
    if (method != null) result.method = method;
    if (lang != null) result.lang = lang;
    if (secret != null) result.secret = secret;
    if (carrier != null) result.carrier = carrier;
    return result;
  }

  EncodifyEncodeRequest._();

  factory EncodifyEncodeRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory EncodifyEncodeRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'EncodifyEncodeRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'content', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'method')
    ..aOS(3, _omitFieldNames ? '' : 'lang')
    ..aOS(4, _omitFieldNames ? '' : 'secret')
    ..aOS(5, _omitFieldNames ? '' : 'carrier')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  EncodifyEncodeRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  EncodifyEncodeRequest copyWith(
          void Function(EncodifyEncodeRequest) updates) =>
      super.copyWith((message) => updates(message as EncodifyEncodeRequest))
          as EncodifyEncodeRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static EncodifyEncodeRequest create() => EncodifyEncodeRequest._();
  @$core.override
  EncodifyEncodeRequest createEmptyInstance() => create();
  static $pb.PbList<EncodifyEncodeRequest> createRepeated() =>
      $pb.PbList<EncodifyEncodeRequest>();
  @$core.pragma('dart2js:noInline')
  static EncodifyEncodeRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<EncodifyEncodeRequest>(create);
  static EncodifyEncodeRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get content => $_getN(0);
  @$pb.TagNumber(1)
  set content($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasContent() => $_has(0);
  @$pb.TagNumber(1)
  void clearContent() => $_clearField(1);

  /// letters, mini, compact, sentence, stealth or zwc; empty = letters
  @$pb.TagNumber(2)
  $core.String get method => $_getSZ(1);
  @$pb.TagNumber(2)
  set method($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasMethod() => $_has(1);
  @$pb.TagNumber(2)
  void clearMethod() => $_clearField(2);

  /// fa or en; empty = fa
  @$pb.TagNumber(3)
  $core.String get lang => $_getSZ(2);
  @$pb.TagNumber(3)
  set lang($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasLang() => $_has(2);
  @$pb.TagNumber(3)
  void clearLang() => $_clearField(3);

  /// a light password, or the recipient's HWID; empty = no lock
  @$pb.TagNumber(4)
  $core.String get secret => $_getSZ(3);
  @$pb.TagNumber(4)
  set secret($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasSecret() => $_has(3);
  @$pb.TagNumber(4)
  void clearSecret() => $_clearField(4);

  /// cover text for stealth and zwc
  @$pb.TagNumber(5)
  $core.String get carrier => $_getSZ(4);
  @$pb.TagNumber(5)
  set carrier($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasCarrier() => $_has(4);
  @$pb.TagNumber(5)
  void clearCarrier() => $_clearField(5);
}

class EncodifyEncodeResponse extends $pb.GeneratedMessage {
  factory EncodifyEncodeResponse({
    $core.String? text,
    $core.String? error,
  }) {
    final result = create();
    if (text != null) result.text = text;
    if (error != null) result.error = error;
    return result;
  }

  EncodifyEncodeResponse._();

  factory EncodifyEncodeResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory EncodifyEncodeResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'EncodifyEncodeResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'text')
    ..aOS(2, _omitFieldNames ? '' : 'error')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  EncodifyEncodeResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  EncodifyEncodeResponse copyWith(
          void Function(EncodifyEncodeResponse) updates) =>
      super.copyWith((message) => updates(message as EncodifyEncodeResponse))
          as EncodifyEncodeResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static EncodifyEncodeResponse create() => EncodifyEncodeResponse._();
  @$core.override
  EncodifyEncodeResponse createEmptyInstance() => create();
  static $pb.PbList<EncodifyEncodeResponse> createRepeated() =>
      $pb.PbList<EncodifyEncodeResponse>();
  @$core.pragma('dart2js:noInline')
  static EncodifyEncodeResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<EncodifyEncodeResponse>(create);
  static EncodifyEncodeResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get text => $_getSZ(0);
  @$pb.TagNumber(1)
  set text($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasText() => $_has(0);
  @$pb.TagNumber(1)
  void clearText() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get error => $_getSZ(1);
  @$pb.TagNumber(2)
  set error($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasError() => $_has(1);
  @$pb.TagNumber(2)
  void clearError() => $_clearField(2);
}

class EncodifyDecodeRequest extends $pb.GeneratedMessage {
  factory EncodifyDecodeRequest({
    $core.String? text,
    $core.Iterable<$core.String>? secrets,
  }) {
    final result = create();
    if (text != null) result.text = text;
    if (secrets != null) result.secrets.addAll(secrets);
    return result;
  }

  EncodifyDecodeRequest._();

  factory EncodifyDecodeRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory EncodifyDecodeRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'EncodifyDecodeRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'text')
    ..pPS(2, _omitFieldNames ? '' : 'secrets')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  EncodifyDecodeRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  EncodifyDecodeRequest copyWith(
          void Function(EncodifyDecodeRequest) updates) =>
      super.copyWith((message) => updates(message as EncodifyDecodeRequest))
          as EncodifyDecodeRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static EncodifyDecodeRequest create() => EncodifyDecodeRequest._();
  @$core.override
  EncodifyDecodeRequest createEmptyInstance() => create();
  static $pb.PbList<EncodifyDecodeRequest> createRepeated() =>
      $pb.PbList<EncodifyDecodeRequest>();
  @$core.pragma('dart2js:noInline')
  static EncodifyDecodeRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<EncodifyDecodeRequest>(create);
  static EncodifyDecodeRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get text => $_getSZ(0);
  @$pb.TagNumber(1)
  set text($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasText() => $_has(0);
  @$pb.TagNumber(1)
  void clearText() => $_clearField(1);

  /// tried in order on a locked text, for example the HWID, then a password
  @$pb.TagNumber(2)
  $pb.PbList<$core.String> get secrets => $_getList(1);
}

class EncodifyDecodeResponse extends $pb.GeneratedMessage {
  factory EncodifyDecodeResponse({
    EncodifyStatus? status,
    $core.List<$core.int>? content,
    $core.String? method,
    $core.String? lang,
    $core.bool? locked,
  }) {
    final result = create();
    if (status != null) result.status = status;
    if (content != null) result.content = content;
    if (method != null) result.method = method;
    if (lang != null) result.lang = lang;
    if (locked != null) result.locked = locked;
    return result;
  }

  EncodifyDecodeResponse._();

  factory EncodifyDecodeResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory EncodifyDecodeResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'EncodifyDecodeResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aE<EncodifyStatus>(1, _omitFieldNames ? '' : 'status',
        enumValues: EncodifyStatus.values)
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'content', $pb.PbFieldType.OY)
    ..aOS(3, _omitFieldNames ? '' : 'method')
    ..aOS(4, _omitFieldNames ? '' : 'lang')
    ..aOB(5, _omitFieldNames ? '' : 'locked')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  EncodifyDecodeResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  EncodifyDecodeResponse copyWith(
          void Function(EncodifyDecodeResponse) updates) =>
      super.copyWith((message) => updates(message as EncodifyDecodeResponse))
          as EncodifyDecodeResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static EncodifyDecodeResponse create() => EncodifyDecodeResponse._();
  @$core.override
  EncodifyDecodeResponse createEmptyInstance() => create();
  static $pb.PbList<EncodifyDecodeResponse> createRepeated() =>
      $pb.PbList<EncodifyDecodeResponse>();
  @$core.pragma('dart2js:noInline')
  static EncodifyDecodeResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<EncodifyDecodeResponse>(create);
  static EncodifyDecodeResponse? _defaultInstance;

  @$pb.TagNumber(1)
  EncodifyStatus get status => $_getN(0);
  @$pb.TagNumber(1)
  set status(EncodifyStatus value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasStatus() => $_has(0);
  @$pb.TagNumber(1)
  void clearStatus() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get content => $_getN(1);
  @$pb.TagNumber(2)
  set content($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasContent() => $_has(1);
  @$pb.TagNumber(2)
  void clearContent() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get method => $_getSZ(2);
  @$pb.TagNumber(3)
  set method($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasMethod() => $_has(2);
  @$pb.TagNumber(3)
  void clearMethod() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get lang => $_getSZ(3);
  @$pb.TagNumber(4)
  set lang($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasLang() => $_has(3);
  @$pb.TagNumber(4)
  void clearLang() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.bool get locked => $_getBF(4);
  @$pb.TagNumber(5)
  set locked($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasLocked() => $_has(4);
  @$pb.TagNumber(5)
  void clearLocked() => $_clearField(5);
}

class ConfigEncryptRequest extends $pb.GeneratedMessage {
  factory ConfigEncryptRequest({
    $core.List<$core.int>? content,
    $core.String? mode,
    $core.String? password,
    $core.String? publicKey,
  }) {
    final result = create();
    if (content != null) result.content = content;
    if (mode != null) result.mode = mode;
    if (password != null) result.password = password;
    if (publicKey != null) result.publicKey = publicKey;
    return result;
  }

  ConfigEncryptRequest._();

  factory ConfigEncryptRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory ConfigEncryptRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ConfigEncryptRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'content', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'mode')
    ..aOS(3, _omitFieldNames ? '' : 'password')
    ..aOS(4, _omitFieldNames ? '' : 'publicKey')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ConfigEncryptRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ConfigEncryptRequest copyWith(void Function(ConfigEncryptRequest) updates) =>
      super.copyWith((message) => updates(message as ConfigEncryptRequest))
          as ConfigEncryptRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static ConfigEncryptRequest create() => ConfigEncryptRequest._();
  @$core.override
  ConfigEncryptRequest createEmptyInstance() => create();
  static $pb.PbList<ConfigEncryptRequest> createRepeated() =>
      $pb.PbList<ConfigEncryptRequest>();
  @$core.pragma('dart2js:noInline')
  static ConfigEncryptRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ConfigEncryptRequest>(create);
  static ConfigEncryptRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get content => $_getN(0);
  @$pb.TagNumber(1)
  set content($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasContent() => $_has(0);
  @$pb.TagNumber(1)
  void clearContent() => $_clearField(1);

  /// fields (sensitive values of a sing-box JSON config) or full
  @$pb.TagNumber(2)
  $core.String get mode => $_getSZ(1);
  @$pb.TagNumber(2)
  set mode($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasMode() => $_has(1);
  @$pb.TagNumber(2)
  void clearMode() => $_clearField(2);

  /// optional decryption password
  @$pb.TagNumber(3)
  $core.String get password => $_getSZ(2);
  @$pb.TagNumber(3)
  set password($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasPassword() => $_has(2);
  @$pb.TagNumber(3)
  void clearPassword() => $_clearField(3);

  /// empty = this app's public key
  @$pb.TagNumber(4)
  $core.String get publicKey => $_getSZ(3);
  @$pb.TagNumber(4)
  set publicKey($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasPublicKey() => $_has(3);
  @$pb.TagNumber(4)
  void clearPublicKey() => $_clearField(4);
}

class ConfigEncryptResponse extends $pb.GeneratedMessage {
  factory ConfigEncryptResponse({
    $core.String? content,
    $core.String? error,
  }) {
    final result = create();
    if (content != null) result.content = content;
    if (error != null) result.error = error;
    return result;
  }

  ConfigEncryptResponse._();

  factory ConfigEncryptResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory ConfigEncryptResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ConfigEncryptResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'content')
    ..aOS(2, _omitFieldNames ? '' : 'error')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ConfigEncryptResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ConfigEncryptResponse copyWith(
          void Function(ConfigEncryptResponse) updates) =>
      super.copyWith((message) => updates(message as ConfigEncryptResponse))
          as ConfigEncryptResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static ConfigEncryptResponse create() => ConfigEncryptResponse._();
  @$core.override
  ConfigEncryptResponse createEmptyInstance() => create();
  static $pb.PbList<ConfigEncryptResponse> createRepeated() =>
      $pb.PbList<ConfigEncryptResponse>();
  @$core.pragma('dart2js:noInline')
  static ConfigEncryptResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ConfigEncryptResponse>(create);
  static ConfigEncryptResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get content => $_getSZ(0);
  @$pb.TagNumber(1)
  set content($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasContent() => $_has(0);
  @$pb.TagNumber(1)
  void clearContent() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get error => $_getSZ(1);
  @$pb.TagNumber(2)
  set error($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasError() => $_has(1);
  @$pb.TagNumber(2)
  void clearError() => $_clearField(2);
}

class ConfigInspectRequest extends $pb.GeneratedMessage {
  factory ConfigInspectRequest({
    $core.List<$core.int>? content,
  }) {
    final result = create();
    if (content != null) result.content = content;
    return result;
  }

  ConfigInspectRequest._();

  factory ConfigInspectRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory ConfigInspectRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ConfigInspectRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'content', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ConfigInspectRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ConfigInspectRequest copyWith(void Function(ConfigInspectRequest) updates) =>
      super.copyWith((message) => updates(message as ConfigInspectRequest))
          as ConfigInspectRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static ConfigInspectRequest create() => ConfigInspectRequest._();
  @$core.override
  ConfigInspectRequest createEmptyInstance() => create();
  static $pb.PbList<ConfigInspectRequest> createRepeated() =>
      $pb.PbList<ConfigInspectRequest>();
  @$core.pragma('dart2js:noInline')
  static ConfigInspectRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ConfigInspectRequest>(create);
  static ConfigInspectRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get content => $_getN(0);
  @$pb.TagNumber(1)
  set content($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasContent() => $_has(0);
  @$pb.TagNumber(1)
  void clearContent() => $_clearField(1);
}

class ConfigInspectResponse extends $pb.GeneratedMessage {
  factory ConfigInspectResponse({
    Protection? protection,
    $core.bool? hasPassword,
    $core.bool? canOpen,
    $core.bool? isLink,
    $core.String? publicKey,
    $core.String? error,
  }) {
    final result = create();
    if (protection != null) result.protection = protection;
    if (hasPassword != null) result.hasPassword = hasPassword;
    if (canOpen != null) result.canOpen = canOpen;
    if (isLink != null) result.isLink = isLink;
    if (publicKey != null) result.publicKey = publicKey;
    if (error != null) result.error = error;
    return result;
  }

  ConfigInspectResponse._();

  factory ConfigInspectResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory ConfigInspectResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ConfigInspectResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aE<Protection>(1, _omitFieldNames ? '' : 'protection',
        enumValues: Protection.values)
    ..aOB(2, _omitFieldNames ? '' : 'hasPassword')
    ..aOB(3, _omitFieldNames ? '' : 'canOpen')
    ..aOB(4, _omitFieldNames ? '' : 'isLink')
    ..aOS(5, _omitFieldNames ? '' : 'publicKey')
    ..aOS(6, _omitFieldNames ? '' : 'error')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ConfigInspectResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ConfigInspectResponse copyWith(
          void Function(ConfigInspectResponse) updates) =>
      super.copyWith((message) => updates(message as ConfigInspectResponse))
          as ConfigInspectResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static ConfigInspectResponse create() => ConfigInspectResponse._();
  @$core.override
  ConfigInspectResponse createEmptyInstance() => create();
  static $pb.PbList<ConfigInspectResponse> createRepeated() =>
      $pb.PbList<ConfigInspectResponse>();
  @$core.pragma('dart2js:noInline')
  static ConfigInspectResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ConfigInspectResponse>(create);
  static ConfigInspectResponse? _defaultInstance;

  @$pb.TagNumber(1)
  Protection get protection => $_getN(0);
  @$pb.TagNumber(1)
  set protection(Protection value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasProtection() => $_has(0);
  @$pb.TagNumber(1)
  void clearProtection() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.bool get hasPassword => $_getBF(1);
  @$pb.TagNumber(2)
  set hasPassword($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasHasPassword() => $_has(1);
  @$pb.TagNumber(2)
  void clearHasPassword() => $_clearField(2);

  /// this build can run configs encrypted for the app
  @$pb.TagNumber(3)
  $core.bool get canOpen => $_getBF(2);
  @$pb.TagNumber(3)
  set canOpen($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasCanOpen() => $_has(2);
  @$pb.TagNumber(3)
  void clearCanOpen() => $_clearField(3);

  /// a fully encrypted content that holds a subscription link
  @$pb.TagNumber(4)
  $core.bool get isLink => $_getBF(3);
  @$pb.TagNumber(4)
  set isLink($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasIsLink() => $_has(3);
  @$pb.TagNumber(4)
  void clearIsLink() => $_clearField(4);

  /// the app public key to encrypt configs with
  @$pb.TagNumber(5)
  $core.String get publicKey => $_getSZ(4);
  @$pb.TagNumber(5)
  set publicKey($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasPublicKey() => $_has(4);
  @$pb.TagNumber(5)
  void clearPublicKey() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get error => $_getSZ(5);
  @$pb.TagNumber(6)
  set error($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasError() => $_has(5);
  @$pb.TagNumber(6)
  void clearError() => $_clearField(6);
}

class ExportLinksRequest extends $pb.GeneratedMessage {
  factory ExportLinksRequest({
    $core.List<$core.int>? content,
  }) {
    final result = create();
    if (content != null) result.content = content;
    return result;
  }

  ExportLinksRequest._();

  factory ExportLinksRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory ExportLinksRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ExportLinksRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..a<$core.List<$core.int>>(
        1, _omitFieldNames ? '' : 'content', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExportLinksRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExportLinksRequest copyWith(void Function(ExportLinksRequest) updates) =>
      super.copyWith((message) => updates(message as ExportLinksRequest))
          as ExportLinksRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static ExportLinksRequest create() => ExportLinksRequest._();
  @$core.override
  ExportLinksRequest createEmptyInstance() => create();
  static $pb.PbList<ExportLinksRequest> createRepeated() =>
      $pb.PbList<ExportLinksRequest>();
  @$core.pragma('dart2js:noInline')
  static ExportLinksRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ExportLinksRequest>(create);
  static ExportLinksRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get content => $_getN(0);
  @$pb.TagNumber(1)
  set content($core.List<$core.int> value) => $_setBytes(0, value);
  @$pb.TagNumber(1)
  $core.bool hasContent() => $_has(0);
  @$pb.TagNumber(1)
  void clearContent() => $_clearField(1);
}

class ExportLinksResponse extends $pb.GeneratedMessage {
  factory ExportLinksResponse({
    $core.Iterable<ExportedLink>? links,
    $core.Iterable<SkippedLink>? skipped,
    $core.int? skippedLinks,
    $core.String? error,
  }) {
    final result = create();
    if (links != null) result.links.addAll(links);
    if (skipped != null) result.skipped.addAll(skipped);
    if (skippedLinks != null) result.skippedLinks = skippedLinks;
    if (error != null) result.error = error;
    return result;
  }

  ExportLinksResponse._();

  factory ExportLinksResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory ExportLinksResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ExportLinksResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..pPM<ExportedLink>(1, _omitFieldNames ? '' : 'links',
        subBuilder: ExportedLink.create)
    ..pPM<SkippedLink>(2, _omitFieldNames ? '' : 'skipped',
        subBuilder: SkippedLink.create)
    ..aI(3, _omitFieldNames ? '' : 'skippedLinks')
    ..aOS(4, _omitFieldNames ? '' : 'error')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExportLinksResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExportLinksResponse copyWith(void Function(ExportLinksResponse) updates) =>
      super.copyWith((message) => updates(message as ExportLinksResponse))
          as ExportLinksResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static ExportLinksResponse create() => ExportLinksResponse._();
  @$core.override
  ExportLinksResponse createEmptyInstance() => create();
  static $pb.PbList<ExportLinksResponse> createRepeated() =>
      $pb.PbList<ExportLinksResponse>();
  @$core.pragma('dart2js:noInline')
  static ExportLinksResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ExportLinksResponse>(create);
  static ExportLinksResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<ExportedLink> get links => $_getList(0);

  /// the proxies that have no link; the first 200 when there are more
  @$pb.TagNumber(2)
  $pb.PbList<SkippedLink> get skipped => $_getList(1);

  /// how many they are
  @$pb.TagNumber(3)
  $core.int get skippedLinks => $_getIZ(2);
  @$pb.TagNumber(3)
  set skippedLinks($core.int value) => $_setSignedInt32(2, value);
  @$pb.TagNumber(3)
  $core.bool hasSkippedLinks() => $_has(2);
  @$pb.TagNumber(3)
  void clearSkippedLinks() => $_clearField(3);

  /// why the config could not be read; empty when it was
  @$pb.TagNumber(4)
  $core.String get error => $_getSZ(3);
  @$pb.TagNumber(4)
  set error($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasError() => $_has(3);
  @$pb.TagNumber(4)
  void clearError() => $_clearField(4);
}

/// A proxy as a share link, or as a chain of them ("link -> hop").
class ExportedLink extends $pb.GeneratedMessage {
  factory ExportedLink({
    $core.String? name,
    $core.String? link,
    $core.Iterable<$core.String>? lost,
  }) {
    final result = create();
    if (name != null) result.name = name;
    if (link != null) result.link = link;
    if (lost != null) result.lost.addAll(lost);
    return result;
  }

  ExportedLink._();

  factory ExportedLink.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory ExportedLink.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ExportedLink',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'name')
    ..aOS(2, _omitFieldNames ? '' : 'link')
    ..pPS(3, _omitFieldNames ? '' : 'lost')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExportedLink clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExportedLink copyWith(void Function(ExportedLink) updates) =>
      super.copyWith((message) => updates(message as ExportedLink))
          as ExportedLink;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static ExportedLink create() => ExportedLink._();
  @$core.override
  ExportedLink createEmptyInstance() => create();
  static $pb.PbList<ExportedLink> createRepeated() =>
      $pb.PbList<ExportedLink>();
  @$core.pragma('dart2js:noInline')
  static ExportedLink getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ExportedLink>(create);
  static ExportedLink? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get name => $_getSZ(0);
  @$pb.TagNumber(1)
  set name($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasName() => $_has(0);
  @$pb.TagNumber(1)
  void clearName() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get link => $_getSZ(1);
  @$pb.TagNumber(2)
  set link($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasLink() => $_has(1);
  @$pb.TagNumber(2)
  void clearLink() => $_clearField(2);

  /// the options that are not the same when the link is read again, such as "tls.min_version"
  @$pb.TagNumber(3)
  $pb.PbList<$core.String> get lost => $_getList(2);
}

class ChangeHiddifySettingsRequest extends $pb.GeneratedMessage {
  factory ChangeHiddifySettingsRequest({
    $core.String? hiddifySettingsJson,
  }) {
    final result = create();
    if (hiddifySettingsJson != null)
      result.hiddifySettingsJson = hiddifySettingsJson;
    return result;
  }

  ChangeHiddifySettingsRequest._();

  factory ChangeHiddifySettingsRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory ChangeHiddifySettingsRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ChangeHiddifySettingsRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'hiddifySettingsJson')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ChangeHiddifySettingsRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ChangeHiddifySettingsRequest copyWith(
          void Function(ChangeHiddifySettingsRequest) updates) =>
      super.copyWith(
              (message) => updates(message as ChangeHiddifySettingsRequest))
          as ChangeHiddifySettingsRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static ChangeHiddifySettingsRequest create() =>
      ChangeHiddifySettingsRequest._();
  @$core.override
  ChangeHiddifySettingsRequest createEmptyInstance() => create();
  static $pb.PbList<ChangeHiddifySettingsRequest> createRepeated() =>
      $pb.PbList<ChangeHiddifySettingsRequest>();
  @$core.pragma('dart2js:noInline')
  static ChangeHiddifySettingsRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ChangeHiddifySettingsRequest>(create);
  static ChangeHiddifySettingsRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get hiddifySettingsJson => $_getSZ(0);
  @$pb.TagNumber(1)
  set hiddifySettingsJson($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasHiddifySettingsJson() => $_has(0);
  @$pb.TagNumber(1)
  void clearHiddifySettingsJson() => $_clearField(1);
}

class GenerateConfigRequest extends $pb.GeneratedMessage {
  factory GenerateConfigRequest({
    $core.String? path,
    $core.String? tempPath,
    $core.bool? debug,
  }) {
    final result = create();
    if (path != null) result.path = path;
    if (tempPath != null) result.tempPath = tempPath;
    if (debug != null) result.debug = debug;
    return result;
  }

  GenerateConfigRequest._();

  factory GenerateConfigRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory GenerateConfigRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GenerateConfigRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'path')
    ..aOS(2, _omitFieldNames ? '' : 'tempPath')
    ..aOB(3, _omitFieldNames ? '' : 'debug')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GenerateConfigRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GenerateConfigRequest copyWith(
          void Function(GenerateConfigRequest) updates) =>
      super.copyWith((message) => updates(message as GenerateConfigRequest))
          as GenerateConfigRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static GenerateConfigRequest create() => GenerateConfigRequest._();
  @$core.override
  GenerateConfigRequest createEmptyInstance() => create();
  static $pb.PbList<GenerateConfigRequest> createRepeated() =>
      $pb.PbList<GenerateConfigRequest>();
  @$core.pragma('dart2js:noInline')
  static GenerateConfigRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<GenerateConfigRequest>(create);
  static GenerateConfigRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get path => $_getSZ(0);
  @$pb.TagNumber(1)
  set path($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasPath() => $_has(0);
  @$pb.TagNumber(1)
  void clearPath() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get tempPath => $_getSZ(1);
  @$pb.TagNumber(2)
  set tempPath($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasTempPath() => $_has(1);
  @$pb.TagNumber(2)
  void clearTempPath() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.bool get debug => $_getBF(2);
  @$pb.TagNumber(3)
  set debug($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDebug() => $_has(2);
  @$pb.TagNumber(3)
  void clearDebug() => $_clearField(3);
}

class GenerateConfigResponse extends $pb.GeneratedMessage {
  factory GenerateConfigResponse({
    $core.String? configContent,
  }) {
    final result = create();
    if (configContent != null) result.configContent = configContent;
    return result;
  }

  GenerateConfigResponse._();

  factory GenerateConfigResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory GenerateConfigResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GenerateConfigResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'configContent')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GenerateConfigResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GenerateConfigResponse copyWith(
          void Function(GenerateConfigResponse) updates) =>
      super.copyWith((message) => updates(message as GenerateConfigResponse))
          as GenerateConfigResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static GenerateConfigResponse create() => GenerateConfigResponse._();
  @$core.override
  GenerateConfigResponse createEmptyInstance() => create();
  static $pb.PbList<GenerateConfigResponse> createRepeated() =>
      $pb.PbList<GenerateConfigResponse>();
  @$core.pragma('dart2js:noInline')
  static GenerateConfigResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<GenerateConfigResponse>(create);
  static GenerateConfigResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get configContent => $_getSZ(0);
  @$pb.TagNumber(1)
  set configContent($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasConfigContent() => $_has(0);
  @$pb.TagNumber(1)
  void clearConfigContent() => $_clearField(1);
}

class SelectOutboundRequest extends $pb.GeneratedMessage {
  factory SelectOutboundRequest({
    $core.String? groupTag,
    $core.String? outboundTag,
  }) {
    final result = create();
    if (groupTag != null) result.groupTag = groupTag;
    if (outboundTag != null) result.outboundTag = outboundTag;
    return result;
  }

  SelectOutboundRequest._();

  factory SelectOutboundRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory SelectOutboundRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SelectOutboundRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'groupTag')
    ..aOS(2, _omitFieldNames ? '' : 'outboundTag')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SelectOutboundRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SelectOutboundRequest copyWith(
          void Function(SelectOutboundRequest) updates) =>
      super.copyWith((message) => updates(message as SelectOutboundRequest))
          as SelectOutboundRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static SelectOutboundRequest create() => SelectOutboundRequest._();
  @$core.override
  SelectOutboundRequest createEmptyInstance() => create();
  static $pb.PbList<SelectOutboundRequest> createRepeated() =>
      $pb.PbList<SelectOutboundRequest>();
  @$core.pragma('dart2js:noInline')
  static SelectOutboundRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<SelectOutboundRequest>(create);
  static SelectOutboundRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get groupTag => $_getSZ(0);
  @$pb.TagNumber(1)
  set groupTag($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasGroupTag() => $_has(0);
  @$pb.TagNumber(1)
  void clearGroupTag() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get outboundTag => $_getSZ(1);
  @$pb.TagNumber(2)
  set outboundTag($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasOutboundTag() => $_has(1);
  @$pb.TagNumber(2)
  void clearOutboundTag() => $_clearField(2);
}

class DeepSearchRequest extends $pb.GeneratedMessage {
  factory DeepSearchRequest({
    $core.String? tag,
  }) {
    final result = create();
    if (tag != null) result.tag = tag;
    return result;
  }

  DeepSearchRequest._();

  factory DeepSearchRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory DeepSearchRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DeepSearchRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'tag')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeepSearchRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DeepSearchRequest copyWith(void Function(DeepSearchRequest) updates) =>
      super.copyWith((message) => updates(message as DeepSearchRequest))
          as DeepSearchRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static DeepSearchRequest create() => DeepSearchRequest._();
  @$core.override
  DeepSearchRequest createEmptyInstance() => create();
  static $pb.PbList<DeepSearchRequest> createRepeated() =>
      $pb.PbList<DeepSearchRequest>();
  @$core.pragma('dart2js:noInline')
  static DeepSearchRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<DeepSearchRequest>(create);
  static DeepSearchRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get tag => $_getSZ(0);
  @$pb.TagNumber(1)
  set tag($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTag() => $_has(0);
  @$pb.TagNumber(1)
  void clearTag() => $_clearField(1);
}

class UrlTestRequest extends $pb.GeneratedMessage {
  factory UrlTestRequest({
    $core.String? tag,
    $core.Iterable<$core.String>? tags,
  }) {
    final result = create();
    if (tag != null) result.tag = tag;
    if (tags != null) result.tags.addAll(tags);
    return result;
  }

  UrlTestRequest._();

  factory UrlTestRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory UrlTestRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'UrlTestRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'tag')
    ..pPS(2, _omitFieldNames ? '' : 'tags')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UrlTestRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  UrlTestRequest copyWith(void Function(UrlTestRequest) updates) =>
      super.copyWith((message) => updates(message as UrlTestRequest))
          as UrlTestRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static UrlTestRequest create() => UrlTestRequest._();
  @$core.override
  UrlTestRequest createEmptyInstance() => create();
  static $pb.PbList<UrlTestRequest> createRepeated() =>
      $pb.PbList<UrlTestRequest>();
  @$core.pragma('dart2js:noInline')
  static UrlTestRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<UrlTestRequest>(create);
  static UrlTestRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get tag => $_getSZ(0);
  @$pb.TagNumber(1)
  set tag($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTag() => $_has(0);
  @$pb.TagNumber(1)
  void clearTag() => $_clearField(1);

  @$pb.TagNumber(2)
  $pb.PbList<$core.String> get tags => $_getList(1);
}

class SpeedTestRequest extends $pb.GeneratedMessage {
  factory SpeedTestRequest({
    $core.String? tag,
    $fixnum.Int64? size,
    $core.int? parallel,
  }) {
    final result = create();
    if (tag != null) result.tag = tag;
    if (size != null) result.size = size;
    if (parallel != null) result.parallel = parallel;
    return result;
  }

  SpeedTestRequest._();

  factory SpeedTestRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory SpeedTestRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SpeedTestRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'tag')
    ..aInt64(2, _omitFieldNames ? '' : 'size')
    ..aI(3, _omitFieldNames ? '' : 'parallel')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SpeedTestRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SpeedTestRequest copyWith(void Function(SpeedTestRequest) updates) =>
      super.copyWith((message) => updates(message as SpeedTestRequest))
          as SpeedTestRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static SpeedTestRequest create() => SpeedTestRequest._();
  @$core.override
  SpeedTestRequest createEmptyInstance() => create();
  static $pb.PbList<SpeedTestRequest> createRepeated() =>
      $pb.PbList<SpeedTestRequest>();
  @$core.pragma('dart2js:noInline')
  static SpeedTestRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<SpeedTestRequest>(create);
  static SpeedTestRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get tag => $_getSZ(0);
  @$pb.TagNumber(1)
  set tag($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTag() => $_has(0);
  @$pb.TagNumber(1)
  void clearTag() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get size => $_getI64(1);
  @$pb.TagNumber(2)
  set size($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSize() => $_has(1);
  @$pb.TagNumber(2)
  void clearSize() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.int get parallel => $_getIZ(2);
  @$pb.TagNumber(3)
  set parallel($core.int value) => $_setSignedInt32(2, value);
  @$pb.TagNumber(3)
  $core.bool hasParallel() => $_has(2);
  @$pb.TagNumber(3)
  void clearParallel() => $_clearField(3);
}

class GenerateWarpConfigRequest extends $pb.GeneratedMessage {
  factory GenerateWarpConfigRequest({
    $core.String? licenseKey,
    $core.String? accountId,
    $core.String? accessToken,
  }) {
    final result = create();
    if (licenseKey != null) result.licenseKey = licenseKey;
    if (accountId != null) result.accountId = accountId;
    if (accessToken != null) result.accessToken = accessToken;
    return result;
  }

  GenerateWarpConfigRequest._();

  factory GenerateWarpConfigRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory GenerateWarpConfigRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'GenerateWarpConfigRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'licenseKey')
    ..aOS(2, _omitFieldNames ? '' : 'accountId')
    ..aOS(3, _omitFieldNames ? '' : 'accessToken')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GenerateWarpConfigRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  GenerateWarpConfigRequest copyWith(
          void Function(GenerateWarpConfigRequest) updates) =>
      super.copyWith((message) => updates(message as GenerateWarpConfigRequest))
          as GenerateWarpConfigRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static GenerateWarpConfigRequest create() => GenerateWarpConfigRequest._();
  @$core.override
  GenerateWarpConfigRequest createEmptyInstance() => create();
  static $pb.PbList<GenerateWarpConfigRequest> createRepeated() =>
      $pb.PbList<GenerateWarpConfigRequest>();
  @$core.pragma('dart2js:noInline')
  static GenerateWarpConfigRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<GenerateWarpConfigRequest>(create);
  static GenerateWarpConfigRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get licenseKey => $_getSZ(0);
  @$pb.TagNumber(1)
  set licenseKey($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasLicenseKey() => $_has(0);
  @$pb.TagNumber(1)
  void clearLicenseKey() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get accountId => $_getSZ(1);
  @$pb.TagNumber(2)
  set accountId($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasAccountId() => $_has(1);
  @$pb.TagNumber(2)
  void clearAccountId() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get accessToken => $_getSZ(2);
  @$pb.TagNumber(3)
  set accessToken($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasAccessToken() => $_has(2);
  @$pb.TagNumber(3)
  void clearAccessToken() => $_clearField(3);
}

class SetSystemProxyEnabledRequest extends $pb.GeneratedMessage {
  factory SetSystemProxyEnabledRequest({
    $core.bool? isEnabled,
    $core.String? address,
    $core.bool? supportSocks,
  }) {
    final result = create();
    if (isEnabled != null) result.isEnabled = isEnabled;
    if (address != null) result.address = address;
    if (supportSocks != null) result.supportSocks = supportSocks;
    return result;
  }

  SetSystemProxyEnabledRequest._();

  factory SetSystemProxyEnabledRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory SetSystemProxyEnabledRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SetSystemProxyEnabledRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOB(1, _omitFieldNames ? '' : 'isEnabled')
    ..aOS(2, _omitFieldNames ? '' : 'address')
    ..aOB(3, _omitFieldNames ? '' : 'supportSocks')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetSystemProxyEnabledRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetSystemProxyEnabledRequest copyWith(
          void Function(SetSystemProxyEnabledRequest) updates) =>
      super.copyWith(
              (message) => updates(message as SetSystemProxyEnabledRequest))
          as SetSystemProxyEnabledRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static SetSystemProxyEnabledRequest create() =>
      SetSystemProxyEnabledRequest._();
  @$core.override
  SetSystemProxyEnabledRequest createEmptyInstance() => create();
  static $pb.PbList<SetSystemProxyEnabledRequest> createRepeated() =>
      $pb.PbList<SetSystemProxyEnabledRequest>();
  @$core.pragma('dart2js:noInline')
  static SetSystemProxyEnabledRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<SetSystemProxyEnabledRequest>(create);
  static SetSystemProxyEnabledRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.bool get isEnabled => $_getBF(0);
  @$pb.TagNumber(1)
  set isEnabled($core.bool value) => $_setBool(0, value);
  @$pb.TagNumber(1)
  $core.bool hasIsEnabled() => $_has(0);
  @$pb.TagNumber(1)
  void clearIsEnabled() => $_clearField(1);

  /// Where the system proxy points (host:port), when enabling: the local proxy of a core that runs
  /// as root and cannot set the user's system proxy itself.
  @$pb.TagNumber(2)
  $core.String get address => $_getSZ(1);
  @$pb.TagNumber(2)
  set address($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasAddress() => $_has(1);
  @$pb.TagNumber(2)
  void clearAddress() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.bool get supportSocks => $_getBF(2);
  @$pb.TagNumber(3)
  set supportSocks($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasSupportSocks() => $_has(2);
  @$pb.TagNumber(3)
  void clearSupportSocks() => $_clearField(3);
}

class LogMessage extends $pb.GeneratedMessage {
  factory LogMessage({
    LogLevel? level,
    LogType? type,
    $core.String? message,
    $0.Timestamp? time,
  }) {
    final result = create();
    if (level != null) result.level = level;
    if (type != null) result.type = type;
    if (message != null) result.message = message;
    if (time != null) result.time = time;
    return result;
  }

  LogMessage._();

  factory LogMessage.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory LogMessage.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'LogMessage',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aE<LogLevel>(1, _omitFieldNames ? '' : 'level',
        enumValues: LogLevel.values)
    ..aE<LogType>(2, _omitFieldNames ? '' : 'type', enumValues: LogType.values)
    ..aOS(3, _omitFieldNames ? '' : 'message')
    ..aOM<$0.Timestamp>(4, _omitFieldNames ? '' : 'time',
        subBuilder: $0.Timestamp.create)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LogMessage clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LogMessage copyWith(void Function(LogMessage) updates) =>
      super.copyWith((message) => updates(message as LogMessage)) as LogMessage;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static LogMessage create() => LogMessage._();
  @$core.override
  LogMessage createEmptyInstance() => create();
  static $pb.PbList<LogMessage> createRepeated() => $pb.PbList<LogMessage>();
  @$core.pragma('dart2js:noInline')
  static LogMessage getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<LogMessage>(create);
  static LogMessage? _defaultInstance;

  @$pb.TagNumber(1)
  LogLevel get level => $_getN(0);
  @$pb.TagNumber(1)
  set level(LogLevel value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasLevel() => $_has(0);
  @$pb.TagNumber(1)
  void clearLevel() => $_clearField(1);

  @$pb.TagNumber(2)
  LogType get type => $_getN(1);
  @$pb.TagNumber(2)
  set type(LogType value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasType() => $_has(1);
  @$pb.TagNumber(2)
  void clearType() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get message => $_getSZ(2);
  @$pb.TagNumber(3)
  set message($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasMessage() => $_has(2);
  @$pb.TagNumber(3)
  void clearMessage() => $_clearField(3);

  @$pb.TagNumber(4)
  $0.Timestamp get time => $_getN(3);
  @$pb.TagNumber(4)
  set time($0.Timestamp value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasTime() => $_has(3);
  @$pb.TagNumber(4)
  void clearTime() => $_clearField(4);
  @$pb.TagNumber(4)
  $0.Timestamp ensureTime() => $_ensure(3);
}

class LogRequest extends $pb.GeneratedMessage {
  factory LogRequest({
    LogLevel? level,
  }) {
    final result = create();
    if (level != null) result.level = level;
    return result;
  }

  LogRequest._();

  factory LogRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory LogRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'LogRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aE<LogLevel>(1, _omitFieldNames ? '' : 'level',
        enumValues: LogLevel.values)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LogRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LogRequest copyWith(void Function(LogRequest) updates) =>
      super.copyWith((message) => updates(message as LogRequest)) as LogRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static LogRequest create() => LogRequest._();
  @$core.override
  LogRequest createEmptyInstance() => create();
  static $pb.PbList<LogRequest> createRepeated() => $pb.PbList<LogRequest>();
  @$core.pragma('dart2js:noInline')
  static LogRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<LogRequest>(create);
  static LogRequest? _defaultInstance;

  @$pb.TagNumber(1)
  LogLevel get level => $_getN(0);
  @$pb.TagNumber(1)
  set level(LogLevel value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasLevel() => $_has(0);
  @$pb.TagNumber(1)
  void clearLevel() => $_clearField(1);
}

class StopRequest extends $pb.GeneratedMessage {
  factory StopRequest() => create();

  StopRequest._();

  factory StopRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory StopRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'StopRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StopRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  StopRequest copyWith(void Function(StopRequest) updates) =>
      super.copyWith((message) => updates(message as StopRequest))
          as StopRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static StopRequest create() => StopRequest._();
  @$core.override
  StopRequest createEmptyInstance() => create();
  static $pb.PbList<StopRequest> createRepeated() => $pb.PbList<StopRequest>();
  @$core.pragma('dart2js:noInline')
  static StopRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<StopRequest>(create);
  static StopRequest? _defaultInstance;
}

class CrashReport extends $pb.GeneratedMessage {
  factory CrashReport({
    $core.String? name,
    $core.String? crashedAt,
    $core.String? source,
    $core.bool? isCrash,
  }) {
    final result = create();
    if (name != null) result.name = name;
    if (crashedAt != null) result.crashedAt = crashedAt;
    if (source != null) result.source = source;
    if (isCrash != null) result.isCrash = isCrash;
    return result;
  }

  CrashReport._();

  factory CrashReport.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory CrashReport.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CrashReport',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'name')
    ..aOS(2, _omitFieldNames ? '' : 'crashedAt')
    ..aOS(3, _omitFieldNames ? '' : 'source')
    ..aOB(4, _omitFieldNames ? '' : 'isCrash')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CrashReport clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CrashReport copyWith(void Function(CrashReport) updates) =>
      super.copyWith((message) => updates(message as CrashReport))
          as CrashReport;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static CrashReport create() => CrashReport._();
  @$core.override
  CrashReport createEmptyInstance() => create();
  static $pb.PbList<CrashReport> createRepeated() => $pb.PbList<CrashReport>();
  @$core.pragma('dart2js:noInline')
  static CrashReport getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<CrashReport>(create);
  static CrashReport? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get name => $_getSZ(0);
  @$pb.TagNumber(1)
  set name($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasName() => $_has(0);
  @$pb.TagNumber(1)
  void clearName() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get crashedAt => $_getSZ(1);
  @$pb.TagNumber(2)
  set crashedAt($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasCrashedAt() => $_has(1);
  @$pb.TagNumber(2)
  void clearCrashedAt() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get source => $_getSZ(2);
  @$pb.TagNumber(3)
  set source($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasSource() => $_has(2);
  @$pb.TagNumber(3)
  void clearSource() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.bool get isCrash => $_getBF(3);
  @$pb.TagNumber(4)
  set isCrash($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasIsCrash() => $_has(3);
  @$pb.TagNumber(4)
  void clearIsCrash() => $_clearField(4);
}

class CrashReportList extends $pb.GeneratedMessage {
  factory CrashReportList({
    $core.Iterable<CrashReport>? reports,
  }) {
    final result = create();
    if (reports != null) result.reports.addAll(reports);
    return result;
  }

  CrashReportList._();

  factory CrashReportList.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory CrashReportList.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CrashReportList',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..pPM<CrashReport>(1, _omitFieldNames ? '' : 'reports',
        subBuilder: CrashReport.create)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CrashReportList clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CrashReportList copyWith(void Function(CrashReportList) updates) =>
      super.copyWith((message) => updates(message as CrashReportList))
          as CrashReportList;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static CrashReportList create() => CrashReportList._();
  @$core.override
  CrashReportList createEmptyInstance() => create();
  static $pb.PbList<CrashReportList> createRepeated() =>
      $pb.PbList<CrashReportList>();
  @$core.pragma('dart2js:noInline')
  static CrashReportList getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<CrashReportList>(create);
  static CrashReportList? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<CrashReport> get reports => $_getList(0);
}

class ExportDiagnosticsRequest extends $pb.GeneratedMessage {
  factory ExportDiagnosticsRequest({
    $core.String? destinationPath,
    $core.Iterable<$core.MapEntry<$core.String, $core.List<$core.int>>>?
        extraFiles,
    $core.bool? inline,
    $core.bool? unencrypted,
    $core.Iterable<$core.MapEntry<$core.String, $core.List<$core.int>>>?
        genericFiles,
  }) {
    final result = create();
    if (destinationPath != null) result.destinationPath = destinationPath;
    if (extraFiles != null) result.extraFiles.addEntries(extraFiles);
    if (inline != null) result.inline = inline;
    if (unencrypted != null) result.unencrypted = unencrypted;
    if (genericFiles != null) result.genericFiles.addEntries(genericFiles);
    return result;
  }

  ExportDiagnosticsRequest._();

  factory ExportDiagnosticsRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory ExportDiagnosticsRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ExportDiagnosticsRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'destinationPath')
    ..m<$core.String, $core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'extraFiles',
        entryClassName: 'ExportDiagnosticsRequest.ExtraFilesEntry',
        keyFieldType: $pb.PbFieldType.OS,
        valueFieldType: $pb.PbFieldType.OY,
        packageName: const $pb.PackageName('hcore'))
    ..aOB(3, _omitFieldNames ? '' : 'inline')
    ..aOB(4, _omitFieldNames ? '' : 'unencrypted')
    ..m<$core.String, $core.List<$core.int>>(
        5, _omitFieldNames ? '' : 'genericFiles',
        entryClassName: 'ExportDiagnosticsRequest.GenericFilesEntry',
        keyFieldType: $pb.PbFieldType.OS,
        valueFieldType: $pb.PbFieldType.OY,
        packageName: const $pb.PackageName('hcore'))
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExportDiagnosticsRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExportDiagnosticsRequest copyWith(
          void Function(ExportDiagnosticsRequest) updates) =>
      super.copyWith((message) => updates(message as ExportDiagnosticsRequest))
          as ExportDiagnosticsRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static ExportDiagnosticsRequest create() => ExportDiagnosticsRequest._();
  @$core.override
  ExportDiagnosticsRequest createEmptyInstance() => create();
  static $pb.PbList<ExportDiagnosticsRequest> createRepeated() =>
      $pb.PbList<ExportDiagnosticsRequest>();
  @$core.pragma('dart2js:noInline')
  static ExportDiagnosticsRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ExportDiagnosticsRequest>(create);
  static ExportDiagnosticsRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get destinationPath => $_getSZ(0);
  @$pb.TagNumber(1)
  set destinationPath($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasDestinationPath() => $_has(0);
  @$pb.TagNumber(1)
  void clearDestinationPath() => $_clearField(1);

  @$pb.TagNumber(2)
  $pb.PbMap<$core.String, $core.List<$core.int>> get extraFiles => $_getMap(1);

  @$pb.TagNumber(3)
  $core.bool get inline => $_getBF(2);
  @$pb.TagNumber(3)
  set inline($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasInline() => $_has(2);
  @$pb.TagNumber(3)
  void clearInline() => $_clearField(3);

  /// leave the sensitive part (config, logs, crashes, extra files) in the clear: for the user to
  /// look at, or for a zip that goes inside another core's report, which encrypts it
  @$pb.TagNumber(4)
  $core.bool get unencrypted => $_getBF(3);
  @$pb.TagNumber(4)
  set unencrypted($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasUnencrypted() => $_has(3);
  @$pb.TagNumber(4)
  void clearUnencrypted() => $_clearField(4);

  /// more files for the zip that are not sensitive, kept readable outside the encrypted part (the
  /// app's own exceptions with their stack traces)
  @$pb.TagNumber(5)
  $pb.PbMap<$core.String, $core.List<$core.int>> get genericFiles =>
      $_getMap(4);
}

class ExportDiagnosticsResponse extends $pb.GeneratedMessage {
  factory ExportDiagnosticsResponse({
    $core.String? path,
    $core.List<$core.int>? content,
    $core.bool? encrypted,
  }) {
    final result = create();
    if (path != null) result.path = path;
    if (content != null) result.content = content;
    if (encrypted != null) result.encrypted = encrypted;
    return result;
  }

  ExportDiagnosticsResponse._();

  factory ExportDiagnosticsResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory ExportDiagnosticsResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ExportDiagnosticsResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'path')
    ..a<$core.List<$core.int>>(
        2, _omitFieldNames ? '' : 'content', $pb.PbFieldType.OY)
    ..aOB(3, _omitFieldNames ? '' : 'encrypted')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExportDiagnosticsResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ExportDiagnosticsResponse copyWith(
          void Function(ExportDiagnosticsResponse) updates) =>
      super.copyWith((message) => updates(message as ExportDiagnosticsResponse))
          as ExportDiagnosticsResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static ExportDiagnosticsResponse create() => ExportDiagnosticsResponse._();
  @$core.override
  ExportDiagnosticsResponse createEmptyInstance() => create();
  static $pb.PbList<ExportDiagnosticsResponse> createRepeated() =>
      $pb.PbList<ExportDiagnosticsResponse>();
  @$core.pragma('dart2js:noInline')
  static ExportDiagnosticsResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ExportDiagnosticsResponse>(create);
  static ExportDiagnosticsResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get path => $_getSZ(0);
  @$pb.TagNumber(1)
  set path($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasPath() => $_has(0);
  @$pb.TagNumber(1)
  void clearPath() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get content => $_getN(1);
  @$pb.TagNumber(2)
  set content($core.List<$core.int> value) => $_setBytes(1, value);
  @$pb.TagNumber(2)
  $core.bool hasContent() => $_has(1);
  @$pb.TagNumber(2)
  void clearContent() => $_clearField(2);

  /// the sensitive part is sensitive.encrypted.age, encrypted to the build's diagnostics key; false
  /// when it was asked unencrypted or the build has no key
  @$pb.TagNumber(3)
  $core.bool get encrypted => $_getBF(2);
  @$pb.TagNumber(3)
  set encrypted($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasEncrypted() => $_has(2);
  @$pb.TagNumber(3)
  void clearEncrypted() => $_clearField(3);
}

class LANIPResponse extends $pb.GeneratedMessage {
  factory LANIPResponse({
    $core.String? ip,
  }) {
    final result = create();
    if (ip != null) result.ip = ip;
    return result;
  }

  LANIPResponse._();

  factory LANIPResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory LANIPResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'LANIPResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'ip')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LANIPResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  LANIPResponse copyWith(void Function(LANIPResponse) updates) =>
      super.copyWith((message) => updates(message as LANIPResponse))
          as LANIPResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static LANIPResponse create() => LANIPResponse._();
  @$core.override
  LANIPResponse createEmptyInstance() => create();
  static $pb.PbList<LANIPResponse> createRepeated() =>
      $pb.PbList<LANIPResponse>();
  @$core.pragma('dart2js:noInline')
  static LANIPResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<LANIPResponse>(create);
  static LANIPResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get ip => $_getSZ(0);
  @$pb.TagNumber(1)
  set ip($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasIp() => $_has(0);
  @$pb.TagNumber(1)
  void clearIp() => $_clearField(1);
}

class IsAdminResponse extends $pb.GeneratedMessage {
  factory IsAdminResponse({
    $core.bool? isAdmin,
  }) {
    final result = create();
    if (isAdmin != null) result.isAdmin = isAdmin;
    return result;
  }

  IsAdminResponse._();

  factory IsAdminResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory IsAdminResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'IsAdminResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOB(1, _omitFieldNames ? '' : 'isAdmin')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  IsAdminResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  IsAdminResponse copyWith(void Function(IsAdminResponse) updates) =>
      super.copyWith((message) => updates(message as IsAdminResponse))
          as IsAdminResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static IsAdminResponse create() => IsAdminResponse._();
  @$core.override
  IsAdminResponse createEmptyInstance() => create();
  static $pb.PbList<IsAdminResponse> createRepeated() =>
      $pb.PbList<IsAdminResponse>();
  @$core.pragma('dart2js:noInline')
  static IsAdminResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<IsAdminResponse>(create);
  static IsAdminResponse? _defaultInstance;

  /// True when the core process runs as Administrator (Windows) or root (Unix).
  @$pb.TagNumber(1)
  $core.bool get isAdmin => $_getBF(0);
  @$pb.TagNumber(1)
  set isAdmin($core.bool value) => $_setBool(0, value);
  @$pb.TagNumber(1)
  $core.bool hasIsAdmin() => $_has(0);
  @$pb.TagNumber(1)
  void clearIsAdmin() => $_clearField(1);
}

class CoreVersionResponse extends $pb.GeneratedMessage {
  factory CoreVersionResponse({
    $core.String? version,
    $core.String? commit,
  }) {
    final result = create();
    if (version != null) result.version = version;
    if (commit != null) result.commit = commit;
    return result;
  }

  CoreVersionResponse._();

  factory CoreVersionResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory CoreVersionResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CoreVersionResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'version')
    ..aOS(2, _omitFieldNames ? '' : 'commit')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CoreVersionResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CoreVersionResponse copyWith(void Function(CoreVersionResponse) updates) =>
      super.copyWith((message) => updates(message as CoreVersionResponse))
          as CoreVersionResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static CoreVersionResponse create() => CoreVersionResponse._();
  @$core.override
  CoreVersionResponse createEmptyInstance() => create();
  static $pb.PbList<CoreVersionResponse> createRepeated() =>
      $pb.PbList<CoreVersionResponse>();
  @$core.pragma('dart2js:noInline')
  static CoreVersionResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<CoreVersionResponse>(create);
  static CoreVersionResponse? _defaultInstance;

  /// The release version set at build time (CODE_VERSION), "unknown" when not set.
  @$pb.TagNumber(1)
  $core.String get version => $_getSZ(0);
  @$pb.TagNumber(1)
  set version($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasVersion() => $_has(0);
  @$pb.TagNumber(1)
  void clearVersion() => $_clearField(1);

  /// The hiddify-core commit, 7 characters; "-dirty" when the tree had uncommitted changes.
  @$pb.TagNumber(2)
  $core.String get commit => $_getSZ(1);
  @$pb.TagNumber(2)
  set commit($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasCommit() => $_has(1);
  @$pb.TagNumber(2)
  void clearCommit() => $_clearField(2);
}

class AdminNeededProxy extends $pb.GeneratedMessage {
  factory AdminNeededProxy({
    $core.String? tag,
    $core.String? summary,
    $core.String? detail,
  }) {
    final result = create();
    if (tag != null) result.tag = tag;
    if (summary != null) result.summary = summary;
    if (detail != null) result.detail = detail;
    return result;
  }

  AdminNeededProxy._();

  factory AdminNeededProxy.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory AdminNeededProxy.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AdminNeededProxy',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'tag')
    ..aOS(2, _omitFieldNames ? '' : 'summary')
    ..aOS(3, _omitFieldNames ? '' : 'detail')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AdminNeededProxy clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AdminNeededProxy copyWith(void Function(AdminNeededProxy) updates) =>
      super.copyWith((message) => updates(message as AdminNeededProxy))
          as AdminNeededProxy;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static AdminNeededProxy create() => AdminNeededProxy._();
  @$core.override
  AdminNeededProxy createEmptyInstance() => create();
  static $pb.PbList<AdminNeededProxy> createRepeated() =>
      $pb.PbList<AdminNeededProxy>();
  @$core.pragma('dart2js:noInline')
  static AdminNeededProxy getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<AdminNeededProxy>(create);
  static AdminNeededProxy? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get tag => $_getSZ(0);
  @$pb.TagNumber(1)
  set tag($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTag() => $_has(0);
  @$pb.TagNumber(1)
  void clearTag() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get summary => $_getSZ(1);
  @$pb.TagNumber(2)
  set summary($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSummary() => $_has(1);
  @$pb.TagNumber(2)
  void clearSummary() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get detail => $_getSZ(2);
  @$pb.TagNumber(3)
  set detail($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDetail() => $_has(2);
  @$pb.TagNumber(3)
  void clearDetail() => $_clearField(3);
}

class NeedAdminBgServiceRequest extends $pb.GeneratedMessage {
  factory NeedAdminBgServiceRequest({
    $core.String? serviceMode,
    $core.String? hiddifySettingsJson,
    AdminPreference? adminPreference,
    $core.bool? privilegeErrorRemembered,
  }) {
    final result = create();
    if (serviceMode != null) result.serviceMode = serviceMode;
    if (hiddifySettingsJson != null)
      result.hiddifySettingsJson = hiddifySettingsJson;
    if (adminPreference != null) result.adminPreference = adminPreference;
    if (privilegeErrorRemembered != null)
      result.privilegeErrorRemembered = privilegeErrorRemembered;
    return result;
  }

  NeedAdminBgServiceRequest._();

  factory NeedAdminBgServiceRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory NeedAdminBgServiceRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'NeedAdminBgServiceRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'serviceMode')
    ..aOS(2, _omitFieldNames ? '' : 'hiddifySettingsJson')
    ..aE<AdminPreference>(3, _omitFieldNames ? '' : 'adminPreference',
        enumValues: AdminPreference.values)
    ..aOB(4, _omitFieldNames ? '' : 'privilegeErrorRemembered')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NeedAdminBgServiceRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NeedAdminBgServiceRequest copyWith(
          void Function(NeedAdminBgServiceRequest) updates) =>
      super.copyWith((message) => updates(message as NeedAdminBgServiceRequest))
          as NeedAdminBgServiceRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static NeedAdminBgServiceRequest create() => NeedAdminBgServiceRequest._();
  @$core.override
  NeedAdminBgServiceRequest createEmptyInstance() => create();
  static $pb.PbList<NeedAdminBgServiceRequest> createRepeated() =>
      $pb.PbList<NeedAdminBgServiceRequest>();
  @$core.pragma('dart2js:noInline')
  static NeedAdminBgServiceRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<NeedAdminBgServiceRequest>(create);
  static NeedAdminBgServiceRequest? _defaultInstance;

  /// proxy | system-proxy | vpn
  @$pb.TagNumber(1)
  $core.String get serviceMode => $_getSZ(0);
  @$pb.TagNumber(1)
  set serviceMode($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasServiceMode() => $_has(0);
  @$pb.TagNumber(1)
  void clearServiceMode() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get hiddifySettingsJson => $_getSZ(1);
  @$pb.TagNumber(2)
  set hiddifySettingsJson($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasHiddifySettingsJson() => $_has(1);
  @$pb.TagNumber(2)
  void clearHiddifySettingsJson() => $_clearField(2);

  @$pb.TagNumber(3)
  AdminPreference get adminPreference => $_getN(2);
  @$pb.TagNumber(3)
  set adminPreference(AdminPreference value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasAdminPreference() => $_has(2);
  @$pb.TagNumber(3)
  void clearAdminPreference() => $_clearField(3);

  /// True after an in-process start failed with a privilege error.
  @$pb.TagNumber(4)
  $core.bool get privilegeErrorRemembered => $_getBF(3);
  @$pb.TagNumber(4)
  set privilegeErrorRemembered($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasPrivilegeErrorRemembered() => $_has(3);
  @$pb.TagNumber(4)
  void clearPrivilegeErrorRemembered() => $_clearField(4);
}

class NeedAdminBgServiceResponse extends $pb.GeneratedMessage {
  factory NeedAdminBgServiceResponse({
    AdminBgServiceDecision? decision,
    $core.Iterable<AdminNeededProxy>? adminNeededProxies,
  }) {
    final result = create();
    if (decision != null) result.decision = decision;
    if (adminNeededProxies != null)
      result.adminNeededProxies.addAll(adminNeededProxies);
    return result;
  }

  NeedAdminBgServiceResponse._();

  factory NeedAdminBgServiceResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory NeedAdminBgServiceResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'NeedAdminBgServiceResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aE<AdminBgServiceDecision>(1, _omitFieldNames ? '' : 'decision',
        enumValues: AdminBgServiceDecision.values)
    ..pPM<AdminNeededProxy>(2, _omitFieldNames ? '' : 'adminNeededProxies',
        subBuilder: AdminNeededProxy.create)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NeedAdminBgServiceResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NeedAdminBgServiceResponse copyWith(
          void Function(NeedAdminBgServiceResponse) updates) =>
      super.copyWith(
              (message) => updates(message as NeedAdminBgServiceResponse))
          as NeedAdminBgServiceResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static NeedAdminBgServiceResponse create() => NeedAdminBgServiceResponse._();
  @$core.override
  NeedAdminBgServiceResponse createEmptyInstance() => create();
  static $pb.PbList<NeedAdminBgServiceResponse> createRepeated() =>
      $pb.PbList<NeedAdminBgServiceResponse>();
  @$core.pragma('dart2js:noInline')
  static NeedAdminBgServiceResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<NeedAdminBgServiceResponse>(create);
  static NeedAdminBgServiceResponse? _defaultInstance;

  @$pb.TagNumber(1)
  AdminBgServiceDecision get decision => $_getN(0);
  @$pb.TagNumber(1)
  set decision(AdminBgServiceDecision value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasDecision() => $_has(0);
  @$pb.TagNumber(1)
  void clearDecision() => $_clearField(1);

  @$pb.TagNumber(2)
  $pb.PbList<AdminNeededProxy> get adminNeededProxies => $_getList(1);
}

class EnsureAdminBgServiceRequest extends $pb.GeneratedMessage {
  factory EnsureAdminBgServiceRequest({
    $core.String? configContent,
    $core.String? configName,
    $core.String? settingsJson,
    $core.Iterable<$core.MapEntry<$core.String, $core.List<$core.int>>>?
        resources,
    $core.bool? disableMemoryLimit,
    $core.int? ownerPid,
    $core.String? cliPath,
    $core.String? ownerUser,
    $core.bool? proxyOnly,
  }) {
    final result = create();
    if (configContent != null) result.configContent = configContent;
    if (configName != null) result.configName = configName;
    if (settingsJson != null) result.settingsJson = settingsJson;
    if (resources != null) result.resources.addEntries(resources);
    if (disableMemoryLimit != null)
      result.disableMemoryLimit = disableMemoryLimit;
    if (ownerPid != null) result.ownerPid = ownerPid;
    if (cliPath != null) result.cliPath = cliPath;
    if (ownerUser != null) result.ownerUser = ownerUser;
    if (proxyOnly != null) result.proxyOnly = proxyOnly;
    return result;
  }

  EnsureAdminBgServiceRequest._();

  factory EnsureAdminBgServiceRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory EnsureAdminBgServiceRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'EnsureAdminBgServiceRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'configContent')
    ..aOS(2, _omitFieldNames ? '' : 'configName')
    ..aOS(3, _omitFieldNames ? '' : 'settingsJson')
    ..m<$core.String, $core.List<$core.int>>(
        4, _omitFieldNames ? '' : 'resources',
        entryClassName: 'EnsureAdminBgServiceRequest.ResourcesEntry',
        keyFieldType: $pb.PbFieldType.OS,
        valueFieldType: $pb.PbFieldType.OY,
        packageName: const $pb.PackageName('hcore'))
    ..aOB(5, _omitFieldNames ? '' : 'disableMemoryLimit')
    ..aI(6, _omitFieldNames ? '' : 'ownerPid')
    ..aOS(7, _omitFieldNames ? '' : 'cliPath')
    ..aOS(8, _omitFieldNames ? '' : 'ownerUser')
    ..aOB(9, _omitFieldNames ? '' : 'proxyOnly')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  EnsureAdminBgServiceRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  EnsureAdminBgServiceRequest copyWith(
          void Function(EnsureAdminBgServiceRequest) updates) =>
      super.copyWith(
              (message) => updates(message as EnsureAdminBgServiceRequest))
          as EnsureAdminBgServiceRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static EnsureAdminBgServiceRequest create() =>
      EnsureAdminBgServiceRequest._();
  @$core.override
  EnsureAdminBgServiceRequest createEmptyInstance() => create();
  static $pb.PbList<EnsureAdminBgServiceRequest> createRepeated() =>
      $pb.PbList<EnsureAdminBgServiceRequest>();
  @$core.pragma('dart2js:noInline')
  static EnsureAdminBgServiceRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<EnsureAdminBgServiceRequest>(create);
  static EnsureAdminBgServiceRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get configContent => $_getSZ(0);
  @$pb.TagNumber(1)
  set configContent($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasConfigContent() => $_has(0);
  @$pb.TagNumber(1)
  void clearConfigContent() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get configName => $_getSZ(1);
  @$pb.TagNumber(2)
  set configName($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasConfigName() => $_has(1);
  @$pb.TagNumber(2)
  void clearConfigName() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get settingsJson => $_getSZ(2);
  @$pb.TagNumber(3)
  set settingsJson($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasSettingsJson() => $_has(2);
  @$pb.TagNumber(3)
  void clearSettingsJson() => $_clearField(3);

  @$pb.TagNumber(4)
  $pb.PbMap<$core.String, $core.List<$core.int>> get resources => $_getMap(3);

  @$pb.TagNumber(5)
  $core.bool get disableMemoryLimit => $_getBF(4);
  @$pb.TagNumber(5)
  set disableMemoryLimit($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasDisableMemoryLimit() => $_has(4);
  @$pb.TagNumber(5)
  void clearDisableMemoryLimit() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.int get ownerPid => $_getIZ(5);
  @$pb.TagNumber(6)
  set ownerPid($core.int value) => $_setSignedInt32(5, value);
  @$pb.TagNumber(6)
  $core.bool hasOwnerPid() => $_has(5);
  @$pb.TagNumber(6)
  void clearOwnerPid() => $_clearField(6);

  /// Absolute path to this app's HiddifyCli / HiddifyCli.exe (used for elevate install).
  @$pb.TagNumber(7)
  $core.String get cliPath => $_getSZ(6);
  @$pb.TagNumber(7)
  set cliPath($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasCliPath() => $_has(6);
  @$pb.TagNumber(7)
  void clearCliPath() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.String get ownerUser => $_getSZ(7);
  @$pb.TagNumber(8)
  set ownerUser($core.String value) => $_setString(7, value);
  @$pb.TagNumber(8)
  $core.bool hasOwnerUser() => $_has(7);
  @$pb.TagNumber(8)
  void clearOwnerUser() => $_clearField(8);

  /// Runs the engine without its TUN: a proxy mode whose profile needs administrator rights.
  @$pb.TagNumber(9)
  $core.bool get proxyOnly => $_getBF(8);
  @$pb.TagNumber(9)
  set proxyOnly($core.bool value) => $_setBool(8, value);
  @$pb.TagNumber(9)
  $core.bool hasProxyOnly() => $_has(8);
  @$pb.TagNumber(9)
  void clearProxyOnly() => $_clearField(9);
}

class EnsureAdminBgServiceEvent extends $pb.GeneratedMessage {
  factory EnsureAdminBgServiceEvent({
    EnsureAdminBgServiceProgress? progress,
    $core.String? message,
    $core.int? servicePort,
  }) {
    final result = create();
    if (progress != null) result.progress = progress;
    if (message != null) result.message = message;
    if (servicePort != null) result.servicePort = servicePort;
    return result;
  }

  EnsureAdminBgServiceEvent._();

  factory EnsureAdminBgServiceEvent.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory EnsureAdminBgServiceEvent.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'EnsureAdminBgServiceEvent',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aE<EnsureAdminBgServiceProgress>(1, _omitFieldNames ? '' : 'progress',
        enumValues: EnsureAdminBgServiceProgress.values)
    ..aOS(2, _omitFieldNames ? '' : 'message')
    ..aI(3, _omitFieldNames ? '' : 'servicePort',
        fieldType: $pb.PbFieldType.OU3)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  EnsureAdminBgServiceEvent clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  EnsureAdminBgServiceEvent copyWith(
          void Function(EnsureAdminBgServiceEvent) updates) =>
      super.copyWith((message) => updates(message as EnsureAdminBgServiceEvent))
          as EnsureAdminBgServiceEvent;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static EnsureAdminBgServiceEvent create() => EnsureAdminBgServiceEvent._();
  @$core.override
  EnsureAdminBgServiceEvent createEmptyInstance() => create();
  static $pb.PbList<EnsureAdminBgServiceEvent> createRepeated() =>
      $pb.PbList<EnsureAdminBgServiceEvent>();
  @$core.pragma('dart2js:noInline')
  static EnsureAdminBgServiceEvent getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<EnsureAdminBgServiceEvent>(create);
  static EnsureAdminBgServiceEvent? _defaultInstance;

  @$pb.TagNumber(1)
  EnsureAdminBgServiceProgress get progress => $_getN(0);
  @$pb.TagNumber(1)
  set progress(EnsureAdminBgServiceProgress value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasProgress() => $_has(0);
  @$pb.TagNumber(1)
  void clearProgress() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get message => $_getSZ(1);
  @$pb.TagNumber(2)
  set message($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasMessage() => $_has(1);
  @$pb.TagNumber(2)
  void clearMessage() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.int get servicePort => $_getIZ(2);
  @$pb.TagNumber(3)
  set servicePort($core.int value) => $_setUnsignedInt32(2, value);
  @$pb.TagNumber(3)
  $core.bool hasServicePort() => $_has(2);
  @$pb.TagNumber(3)
  void clearServicePort() => $_clearField(3);
}

class FetchUrlRequest extends $pb.GeneratedMessage {
  factory FetchUrlRequest({
    $core.String? url,
    $core.String? userAgent,
    $core.int? timeoutMs,
    $core.Iterable<HttpHeader>? headers,
    $core.String? githubProxy,
    $core.String? proxy,
    $core.bool? vpn,
    $core.Iterable<$core.String>? otherUserAgents,
    $core.String? trustedKey,
  }) {
    final result = create();
    if (url != null) result.url = url;
    if (userAgent != null) result.userAgent = userAgent;
    if (timeoutMs != null) result.timeoutMs = timeoutMs;
    if (headers != null) result.headers.addAll(headers);
    if (githubProxy != null) result.githubProxy = githubProxy;
    if (proxy != null) result.proxy = proxy;
    if (vpn != null) result.vpn = vpn;
    if (otherUserAgents != null) result.otherUserAgents.addAll(otherUserAgents);
    if (trustedKey != null) result.trustedKey = trustedKey;
    return result;
  }

  FetchUrlRequest._();

  factory FetchUrlRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory FetchUrlRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'FetchUrlRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'url')
    ..aOS(2, _omitFieldNames ? '' : 'userAgent')
    ..aI(3, _omitFieldNames ? '' : 'timeoutMs')
    ..pPM<HttpHeader>(4, _omitFieldNames ? '' : 'headers',
        subBuilder: HttpHeader.create)
    ..aOS(5, _omitFieldNames ? '' : 'githubProxy')
    ..aOS(6, _omitFieldNames ? '' : 'proxy')
    ..aOB(7, _omitFieldNames ? '' : 'vpn')
    ..pPS(8, _omitFieldNames ? '' : 'otherUserAgents')
    ..aOS(9, _omitFieldNames ? '' : 'trustedKey')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  FetchUrlRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  FetchUrlRequest copyWith(void Function(FetchUrlRequest) updates) =>
      super.copyWith((message) => updates(message as FetchUrlRequest))
          as FetchUrlRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static FetchUrlRequest create() => FetchUrlRequest._();
  @$core.override
  FetchUrlRequest createEmptyInstance() => create();
  static $pb.PbList<FetchUrlRequest> createRepeated() =>
      $pb.PbList<FetchUrlRequest>();
  @$core.pragma('dart2js:noInline')
  static FetchUrlRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<FetchUrlRequest>(create);
  static FetchUrlRequest? _defaultInstance;

  /// http or https
  @$pb.TagNumber(1)
  $core.String get url => $_getSZ(0);
  @$pb.TagNumber(1)
  set url($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasUrl() => $_has(0);
  @$pb.TagNumber(1)
  void clearUrl() => $_clearField(1);

  /// Sent as is: servers pick the format of a subscription by it.
  @$pb.TagNumber(2)
  $core.String get userAgent => $_getSZ(1);
  @$pb.TagNumber(2)
  set userAgent($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasUserAgent() => $_has(1);
  @$pb.TagNumber(2)
  void clearUserAgent() => $_clearField(2);

  /// For the whole download, redirects included; 0 for the default (30 s).
  @$pb.TagNumber(3)
  $core.int get timeoutMs => $_getIZ(2);
  @$pb.TagNumber(3)
  set timeoutMs($core.int value) => $_setSignedInt32(2, value);
  @$pb.TagNumber(3)
  $core.bool hasTimeoutMs() => $_has(2);
  @$pb.TagNumber(3)
  void clearTimeoutMs() => $_clearField(3);

  /// Sent with the request as they are, such as the device id (x-hwid) a panel limits devices by.
  @$pb.TagNumber(4)
  $pb.PbList<HttpHeader> get headers => $_getList(3);

  /// A GitHub proxy (a mirror that takes the whole GitHub URL after its own address,
  /// https://mirror.example/https://raw.githubusercontent.com/...); empty for none. The last way for
  /// a URL on GitHub, see FetchUrl.
  @$pb.TagNumber(5)
  $core.String get githubProxy => $_getSZ(4);
  @$pb.TagNumber(5)
  set githubProxy($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasGithubProxy() => $_has(4);
  @$pb.TagNumber(5)
  void clearGithubProxy() => $_clearField(5);

  /// The running connection's local SOCKS5 port, socks5://user:password@127.0.0.1:port (the user
  /// info only when the port asks for it); empty when not connected. The first way when given: the
  /// download goes where the user's other apps go, and the name is looked up by the connection, not
  /// by this device. Proxy and system proxy mode; in VPN mode, vpn instead.
  @$pb.TagNumber(6)
  $core.String get proxy => $_getSZ(5);
  @$pb.TagNumber(6)
  set proxy($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasProxy() => $_has(5);
  @$pb.TagNumber(6)
  void clearProxy() => $_clearField(6);

  /// The running connection is a VPN of this device; false when not connected. The first way then
  /// goes through it without a local port: through its engine when that runs in this process
  /// (Android, which leaves the app out of its own VPN), else directly, the VPN carrying the
  /// connection, with the name looked up by a DNS query sent into the VPN (the connection's DNS,
  /// not the device's).
  @$pb.TagNumber(7)
  $core.bool get vpn => $_getBF(6);
  @$pb.TagNumber(7)
  set vpn($core.bool value) => $_setBool(6, value);
  @$pb.TagNumber(7)
  $core.bool hasVpn() => $_has(6);
  @$pb.TagNumber(7)
  void clearVpn() => $_clearField(7);

  /// For a subscription: other clients to ask as when the answer to user_agent has fewer than 3
  /// usable proxies, none, or is refused (4xx, but 401, 407 and 429). The answer with the most usable
  /// proxies is returned, that of user_agent on a tie. Empty to ask as user_agent only.
  @$pb.TagNumber(8)
  $pb.PbList<$core.String> get otherUserAgents => $_getList(7);

  /// SHA-256 (hex) of the public key the user trusts for this URL: a server with that key is taken
  /// whatever its certificate says, and no other. Empty: the certificate must be valid.
  @$pb.TagNumber(9)
  $core.String get trustedKey => $_getSZ(8);
  @$pb.TagNumber(9)
  set trustedKey($core.String value) => $_setString(8, value);
  @$pb.TagNumber(9)
  $core.bool hasTrustedKey() => $_has(8);
  @$pb.TagNumber(9)
  void clearTrustedKey() => $_clearField(9);
}

class HttpHeader extends $pb.GeneratedMessage {
  factory HttpHeader({
    $core.String? name,
    $core.String? value,
  }) {
    final result = create();
    if (name != null) result.name = name;
    if (value != null) result.value = value;
    return result;
  }

  HttpHeader._();

  factory HttpHeader.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory HttpHeader.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'HttpHeader',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'name')
    ..aOS(2, _omitFieldNames ? '' : 'value')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  HttpHeader clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  HttpHeader copyWith(void Function(HttpHeader) updates) =>
      super.copyWith((message) => updates(message as HttpHeader)) as HttpHeader;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static HttpHeader create() => HttpHeader._();
  @$core.override
  HttpHeader createEmptyInstance() => create();
  static $pb.PbList<HttpHeader> createRepeated() => $pb.PbList<HttpHeader>();
  @$core.pragma('dart2js:noInline')
  static HttpHeader getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<HttpHeader>(create);
  static HttpHeader? _defaultInstance;

  /// lower case
  @$pb.TagNumber(1)
  $core.String get name => $_getSZ(0);
  @$pb.TagNumber(1)
  set name($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasName() => $_has(0);
  @$pb.TagNumber(1)
  void clearName() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get value => $_getSZ(1);
  @$pb.TagNumber(2)
  set value($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasValue() => $_has(1);
  @$pb.TagNumber(2)
  void clearValue() => $_clearField(2);
}

class FetchUrlResponse extends $pb.GeneratedMessage {
  factory FetchUrlResponse({
    $core.int? statusCode,
    $core.Iterable<HttpHeader>? headers,
    $core.List<$core.int>? body,
    FetchUrlError? error,
    $core.String? errorDetail,
    $core.String? via,
    $core.String? certificateKey,
  }) {
    final result = create();
    if (statusCode != null) result.statusCode = statusCode;
    if (headers != null) result.headers.addAll(headers);
    if (body != null) result.body = body;
    if (error != null) result.error = error;
    if (errorDetail != null) result.errorDetail = errorDetail;
    if (via != null) result.via = via;
    if (certificateKey != null) result.certificateKey = certificateKey;
    return result;
  }

  FetchUrlResponse._();

  factory FetchUrlResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory FetchUrlResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'FetchUrlResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aI(1, _omitFieldNames ? '' : 'statusCode')
    ..pPM<HttpHeader>(2, _omitFieldNames ? '' : 'headers',
        subBuilder: HttpHeader.create)
    ..a<$core.List<$core.int>>(
        3, _omitFieldNames ? '' : 'body', $pb.PbFieldType.OY)
    ..aE<FetchUrlError>(4, _omitFieldNames ? '' : 'error',
        enumValues: FetchUrlError.values)
    ..aOS(5, _omitFieldNames ? '' : 'errorDetail')
    ..aOS(6, _omitFieldNames ? '' : 'via')
    ..aOS(7, _omitFieldNames ? '' : 'certificateKey')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  FetchUrlResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  FetchUrlResponse copyWith(void Function(FetchUrlResponse) updates) =>
      super.copyWith((message) => updates(message as FetchUrlResponse))
          as FetchUrlResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static FetchUrlResponse create() => FetchUrlResponse._();
  @$core.override
  FetchUrlResponse createEmptyInstance() => create();
  static $pb.PbList<FetchUrlResponse> createRepeated() =>
      $pb.PbList<FetchUrlResponse>();
  @$core.pragma('dart2js:noInline')
  static FetchUrlResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<FetchUrlResponse>(create);
  static FetchUrlResponse? _defaultInstance;

  /// 0 when there is an error
  @$pb.TagNumber(1)
  $core.int get statusCode => $_getIZ(0);
  @$pb.TagNumber(1)
  set statusCode($core.int value) => $_setSignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasStatusCode() => $_has(0);
  @$pb.TagNumber(1)
  void clearStatusCode() => $_clearField(1);

  /// One entry per value: a header sent twice comes twice.
  @$pb.TagNumber(2)
  $pb.PbList<HttpHeader> get headers => $_getList(1);

  @$pb.TagNumber(3)
  $core.List<$core.int> get body => $_getN(2);
  @$pb.TagNumber(3)
  set body($core.List<$core.int> value) => $_setBytes(2, value);
  @$pb.TagNumber(3)
  $core.bool hasBody() => $_has(2);
  @$pb.TagNumber(3)
  void clearBody() => $_clearField(3);

  @$pb.TagNumber(4)
  FetchUrlError get error => $_getN(3);
  @$pb.TagNumber(4)
  set error(FetchUrlError value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasError() => $_has(3);
  @$pb.TagNumber(4)
  void clearError() => $_clearField(4);

  /// the error in technical words, without the URL (it carries the user's token)
  @$pb.TagNumber(5)
  $core.String get errorDetail => $_getSZ(4);
  @$pb.TagNumber(5)
  set errorDetail($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasErrorDetail() => $_has(4);
  @$pb.TagNumber(5)
  void clearErrorDetail() => $_clearField(5);

  /// How the body came: "direct", "fragment" (directly, with the TLS ClientHello fragmented),
  /// "jsdelivr" or "github-proxy"; empty on an error. After more than one way, the error is that of
  /// the direct download and error_detail tells every way tried.
  @$pb.TagNumber(6)
  $core.String get via => $_getSZ(5);
  @$pb.TagNumber(6)
  set via($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasVia() => $_has(5);
  @$pb.TagNumber(6)
  void clearVia() => $_clearField(6);

  /// With FETCH_URL_ERROR_CERTIFICATE, the SHA-256 (hex) of the public key of a server whose
  /// certificate is self-signed: what trusted_key takes once the user trusts it. Empty for a
  /// certificate that is wrong in another way.
  @$pb.TagNumber(7)
  $core.String get certificateKey => $_getSZ(6);
  @$pb.TagNumber(7)
  set certificateKey($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasCertificateKey() => $_has(6);
  @$pb.TagNumber(7)
  void clearCertificateKey() => $_clearField(7);
}

class ServiceCheckRequest extends $pb.GeneratedMessage {
  factory ServiceCheckRequest({
    $core.String? tag,
  }) {
    final result = create();
    if (tag != null) result.tag = tag;
    return result;
  }

  ServiceCheckRequest._();

  factory ServiceCheckRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory ServiceCheckRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ServiceCheckRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'tag')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ServiceCheckRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ServiceCheckRequest copyWith(void Function(ServiceCheckRequest) updates) =>
      super.copyWith((message) => updates(message as ServiceCheckRequest))
          as ServiceCheckRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static ServiceCheckRequest create() => ServiceCheckRequest._();
  @$core.override
  ServiceCheckRequest createEmptyInstance() => create();
  static $pb.PbList<ServiceCheckRequest> createRepeated() =>
      $pb.PbList<ServiceCheckRequest>();
  @$core.pragma('dart2js:noInline')
  static ServiceCheckRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ServiceCheckRequest>(create);
  static ServiceCheckRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get tag => $_getSZ(0);
  @$pb.TagNumber(1)
  set tag($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTag() => $_has(0);
  @$pb.TagNumber(1)
  void clearTag() => $_clearField(1);
}

class ServiceCheckResult extends $pb.GeneratedMessage {
  factory ServiceCheckResult({
    $core.String? id,
    ServiceCategory? category,
    ServiceStatus? status,
    $core.String? region,
    $core.String? detail,
    $core.String? about,
    $core.Iterable<ServiceCheckStep>? steps,
  }) {
    final result = create();
    if (id != null) result.id = id;
    if (category != null) result.category = category;
    if (status != null) result.status = status;
    if (region != null) result.region = region;
    if (detail != null) result.detail = detail;
    if (about != null) result.about = about;
    if (steps != null) result.steps.addAll(steps);
    return result;
  }

  ServiceCheckResult._();

  factory ServiceCheckResult.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory ServiceCheckResult.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ServiceCheckResult',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aE<ServiceCategory>(2, _omitFieldNames ? '' : 'category',
        enumValues: ServiceCategory.values)
    ..aE<ServiceStatus>(3, _omitFieldNames ? '' : 'status',
        enumValues: ServiceStatus.values)
    ..aOS(4, _omitFieldNames ? '' : 'region')
    ..aOS(5, _omitFieldNames ? '' : 'detail')
    ..aOS(6, _omitFieldNames ? '' : 'about')
    ..pPM<ServiceCheckStep>(7, _omitFieldNames ? '' : 'steps',
        subBuilder: ServiceCheckStep.create)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ServiceCheckResult clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ServiceCheckResult copyWith(void Function(ServiceCheckResult) updates) =>
      super.copyWith((message) => updates(message as ServiceCheckResult))
          as ServiceCheckResult;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static ServiceCheckResult create() => ServiceCheckResult._();
  @$core.override
  ServiceCheckResult createEmptyInstance() => create();
  static $pb.PbList<ServiceCheckResult> createRepeated() =>
      $pb.PbList<ServiceCheckResult>();
  @$core.pragma('dart2js:noInline')
  static ServiceCheckResult getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ServiceCheckResult>(create);
  static ServiceCheckResult? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  ServiceCategory get category => $_getN(1);
  @$pb.TagNumber(2)
  set category(ServiceCategory value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasCategory() => $_has(1);
  @$pb.TagNumber(2)
  void clearCategory() => $_clearField(2);

  @$pb.TagNumber(3)
  ServiceStatus get status => $_getN(2);
  @$pb.TagNumber(3)
  set status(ServiceStatus value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasStatus() => $_has(2);
  @$pb.TagNumber(3)
  void clearStatus() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get region => $_getSZ(3);
  @$pb.TagNumber(4)
  set region($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasRegion() => $_has(3);
  @$pb.TagNumber(4)
  void clearRegion() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get detail => $_getSZ(4);
  @$pb.TagNumber(5)
  set detail($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasDetail() => $_has(4);
  @$pb.TagNumber(5)
  void clearDetail() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get about => $_getSZ(5);
  @$pb.TagNumber(6)
  set about($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasAbout() => $_has(5);
  @$pb.TagNumber(6)
  void clearAbout() => $_clearField(6);

  @$pb.TagNumber(7)
  $pb.PbList<ServiceCheckStep> get steps => $_getList(6);
}

/// One request a service check made through the proxy, and what came back.
class ServiceCheckStep extends $pb.GeneratedMessage {
  factory ServiceCheckStep({
    $core.String? url,
    $core.int? code,
    $core.String? location,
    $core.Iterable<$core.String>? redirects,
    $fixnum.Int64? durationMs,
    $core.String? error,
    $fixnum.Int64? size,
    $core.String? contentType,
    $core.String? server,
    $core.Iterable<$core.String>? found,
    $core.String? excerpt,
    $core.String? method,
  }) {
    final result = create();
    if (url != null) result.url = url;
    if (code != null) result.code = code;
    if (location != null) result.location = location;
    if (redirects != null) result.redirects.addAll(redirects);
    if (durationMs != null) result.durationMs = durationMs;
    if (error != null) result.error = error;
    if (size != null) result.size = size;
    if (contentType != null) result.contentType = contentType;
    if (server != null) result.server = server;
    if (found != null) result.found.addAll(found);
    if (excerpt != null) result.excerpt = excerpt;
    if (method != null) result.method = method;
    return result;
  }

  ServiceCheckStep._();

  factory ServiceCheckStep.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory ServiceCheckStep.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ServiceCheckStep',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'url')
    ..aI(2, _omitFieldNames ? '' : 'code')
    ..aOS(3, _omitFieldNames ? '' : 'location')
    ..pPS(4, _omitFieldNames ? '' : 'redirects')
    ..aInt64(5, _omitFieldNames ? '' : 'durationMs')
    ..aOS(6, _omitFieldNames ? '' : 'error')
    ..aInt64(7, _omitFieldNames ? '' : 'size')
    ..aOS(8, _omitFieldNames ? '' : 'contentType')
    ..aOS(9, _omitFieldNames ? '' : 'server')
    ..pPS(10, _omitFieldNames ? '' : 'found')
    ..aOS(11, _omitFieldNames ? '' : 'excerpt')
    ..aOS(12, _omitFieldNames ? '' : 'method')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ServiceCheckStep clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ServiceCheckStep copyWith(void Function(ServiceCheckStep) updates) =>
      super.copyWith((message) => updates(message as ServiceCheckStep))
          as ServiceCheckStep;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static ServiceCheckStep create() => ServiceCheckStep._();
  @$core.override
  ServiceCheckStep createEmptyInstance() => create();
  static $pb.PbList<ServiceCheckStep> createRepeated() =>
      $pb.PbList<ServiceCheckStep>();
  @$core.pragma('dart2js:noInline')
  static ServiceCheckStep getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ServiceCheckStep>(create);
  static ServiceCheckStep? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get url => $_getSZ(0);
  @$pb.TagNumber(1)
  set url($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasUrl() => $_has(0);
  @$pb.TagNumber(1)
  void clearUrl() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.int get code => $_getIZ(1);
  @$pb.TagNumber(2)
  set code($core.int value) => $_setSignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasCode() => $_has(1);
  @$pb.TagNumber(2)
  void clearCode() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get location => $_getSZ(2);
  @$pb.TagNumber(3)
  set location($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasLocation() => $_has(2);
  @$pb.TagNumber(3)
  void clearLocation() => $_clearField(3);

  @$pb.TagNumber(4)
  $pb.PbList<$core.String> get redirects => $_getList(3);

  @$pb.TagNumber(5)
  $fixnum.Int64 get durationMs => $_getI64(4);
  @$pb.TagNumber(5)
  set durationMs($fixnum.Int64 value) => $_setInt64(4, value);
  @$pb.TagNumber(5)
  $core.bool hasDurationMs() => $_has(4);
  @$pb.TagNumber(5)
  void clearDurationMs() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get error => $_getSZ(5);
  @$pb.TagNumber(6)
  set error($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasError() => $_has(5);
  @$pb.TagNumber(6)
  void clearError() => $_clearField(6);

  @$pb.TagNumber(7)
  $fixnum.Int64 get size => $_getI64(6);
  @$pb.TagNumber(7)
  set size($fixnum.Int64 value) => $_setInt64(6, value);
  @$pb.TagNumber(7)
  $core.bool hasSize() => $_has(6);
  @$pb.TagNumber(7)
  void clearSize() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.String get contentType => $_getSZ(7);
  @$pb.TagNumber(8)
  set contentType($core.String value) => $_setString(7, value);
  @$pb.TagNumber(8)
  $core.bool hasContentType() => $_has(7);
  @$pb.TagNumber(8)
  void clearContentType() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.String get server => $_getSZ(8);
  @$pb.TagNumber(9)
  set server($core.String value) => $_setString(8, value);
  @$pb.TagNumber(9)
  $core.bool hasServer() => $_has(8);
  @$pb.TagNumber(9)
  void clearServer() => $_clearField(9);

  @$pb.TagNumber(10)
  $pb.PbList<$core.String> get found => $_getList(9);

  @$pb.TagNumber(11)
  $core.String get excerpt => $_getSZ(10);
  @$pb.TagNumber(11)
  set excerpt($core.String value) => $_setString(10, value);
  @$pb.TagNumber(11)
  $core.bool hasExcerpt() => $_has(10);
  @$pb.TagNumber(11)
  void clearExcerpt() => $_clearField(11);

  @$pb.TagNumber(12)
  $core.String get method => $_getSZ(11);
  @$pb.TagNumber(12)
  set method($core.String value) => $_setString(11, value);
  @$pb.TagNumber(12)
  $core.bool hasMethod() => $_has(11);
  @$pb.TagNumber(12)
  void clearMethod() => $_clearField(12);
}

class ServiceCheckReport extends $pb.GeneratedMessage {
  factory ServiceCheckReport({
    $core.String? tag,
    $core.Iterable<ServiceCheckResult>? results,
    $core.bool? done,
    $core.String? ip,
    ServiceCheckAddress? address,
  }) {
    final result = create();
    if (tag != null) result.tag = tag;
    if (results != null) result.results.addAll(results);
    if (done != null) result.done = done;
    if (ip != null) result.ip = ip;
    if (address != null) result.address = address;
    return result;
  }

  ServiceCheckReport._();

  factory ServiceCheckReport.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory ServiceCheckReport.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ServiceCheckReport',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'tag')
    ..pPM<ServiceCheckResult>(2, _omitFieldNames ? '' : 'results',
        subBuilder: ServiceCheckResult.create)
    ..aOB(3, _omitFieldNames ? '' : 'done')
    ..aOS(4, _omitFieldNames ? '' : 'ip')
    ..aOM<ServiceCheckAddress>(5, _omitFieldNames ? '' : 'address',
        subBuilder: ServiceCheckAddress.create)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ServiceCheckReport clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ServiceCheckReport copyWith(void Function(ServiceCheckReport) updates) =>
      super.copyWith((message) => updates(message as ServiceCheckReport))
          as ServiceCheckReport;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static ServiceCheckReport create() => ServiceCheckReport._();
  @$core.override
  ServiceCheckReport createEmptyInstance() => create();
  static $pb.PbList<ServiceCheckReport> createRepeated() =>
      $pb.PbList<ServiceCheckReport>();
  @$core.pragma('dart2js:noInline')
  static ServiceCheckReport getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ServiceCheckReport>(create);
  static ServiceCheckReport? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get tag => $_getSZ(0);
  @$pb.TagNumber(1)
  set tag($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTag() => $_has(0);
  @$pb.TagNumber(1)
  void clearTag() => $_clearField(1);

  @$pb.TagNumber(2)
  $pb.PbList<ServiceCheckResult> get results => $_getList(1);

  @$pb.TagNumber(3)
  $core.bool get done => $_getBF(2);
  @$pb.TagNumber(3)
  set done($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDone() => $_has(2);
  @$pb.TagNumber(3)
  void clearDone() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get ip => $_getSZ(3);
  @$pb.TagNumber(4)
  set ip($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasIp() => $_has(3);
  @$pb.TagNumber(4)
  void clearIp() => $_clearField(4);

  @$pb.TagNumber(5)
  ServiceCheckAddress get address => $_getN(4);
  @$pb.TagNumber(5)
  set address(ServiceCheckAddress value) => $_setField(5, value);
  @$pb.TagNumber(5)
  $core.bool hasAddress() => $_has(4);
  @$pb.TagNumber(5)
  void clearAddress() => $_clearField(5);
  @$pb.TagNumber(5)
  ServiceCheckAddress ensureAddress() => $_ensure(4);
}

/// The address the services see: the proxy's exit, as a geolocation service knows it. The services
/// that go by the address's country (Gemini, Antigravity) take it from here.
class ServiceCheckAddress extends $pb.GeneratedMessage {
  factory ServiceCheckAddress({
    $core.String? ip,
    $core.String? countryCode,
    $core.String? country,
    $core.String? region,
    $core.String? city,
    $core.String? asn,
    $core.String? org,
    $core.String? isp,
    $core.String? timezone,
    $core.double? latitude,
    $core.double? longitude,
    $core.bool? datacenter,
    $core.bool? vpn,
    $core.bool? proxy,
    $core.bool? tor,
    $core.bool? mobile,
    $core.int? riskScore,
    $core.String? source,
  }) {
    final result = create();
    if (ip != null) result.ip = ip;
    if (countryCode != null) result.countryCode = countryCode;
    if (country != null) result.country = country;
    if (region != null) result.region = region;
    if (city != null) result.city = city;
    if (asn != null) result.asn = asn;
    if (org != null) result.org = org;
    if (isp != null) result.isp = isp;
    if (timezone != null) result.timezone = timezone;
    if (latitude != null) result.latitude = latitude;
    if (longitude != null) result.longitude = longitude;
    if (datacenter != null) result.datacenter = datacenter;
    if (vpn != null) result.vpn = vpn;
    if (proxy != null) result.proxy = proxy;
    if (tor != null) result.tor = tor;
    if (mobile != null) result.mobile = mobile;
    if (riskScore != null) result.riskScore = riskScore;
    if (source != null) result.source = source;
    return result;
  }

  ServiceCheckAddress._();

  factory ServiceCheckAddress.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory ServiceCheckAddress.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ServiceCheckAddress',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'ip')
    ..aOS(2, _omitFieldNames ? '' : 'countryCode')
    ..aOS(3, _omitFieldNames ? '' : 'country')
    ..aOS(4, _omitFieldNames ? '' : 'region')
    ..aOS(5, _omitFieldNames ? '' : 'city')
    ..aOS(6, _omitFieldNames ? '' : 'asn')
    ..aOS(7, _omitFieldNames ? '' : 'org')
    ..aOS(8, _omitFieldNames ? '' : 'isp')
    ..aOS(9, _omitFieldNames ? '' : 'timezone')
    ..aD(10, _omitFieldNames ? '' : 'latitude')
    ..aD(11, _omitFieldNames ? '' : 'longitude')
    ..aOB(12, _omitFieldNames ? '' : 'datacenter')
    ..aOB(13, _omitFieldNames ? '' : 'vpn')
    ..aOB(14, _omitFieldNames ? '' : 'proxy')
    ..aOB(15, _omitFieldNames ? '' : 'tor')
    ..aOB(16, _omitFieldNames ? '' : 'mobile')
    ..aI(17, _omitFieldNames ? '' : 'riskScore')
    ..aOS(18, _omitFieldNames ? '' : 'source')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ServiceCheckAddress clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ServiceCheckAddress copyWith(void Function(ServiceCheckAddress) updates) =>
      super.copyWith((message) => updates(message as ServiceCheckAddress))
          as ServiceCheckAddress;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static ServiceCheckAddress create() => ServiceCheckAddress._();
  @$core.override
  ServiceCheckAddress createEmptyInstance() => create();
  static $pb.PbList<ServiceCheckAddress> createRepeated() =>
      $pb.PbList<ServiceCheckAddress>();
  @$core.pragma('dart2js:noInline')
  static ServiceCheckAddress getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ServiceCheckAddress>(create);
  static ServiceCheckAddress? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get ip => $_getSZ(0);
  @$pb.TagNumber(1)
  set ip($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasIp() => $_has(0);
  @$pb.TagNumber(1)
  void clearIp() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get countryCode => $_getSZ(1);
  @$pb.TagNumber(2)
  set countryCode($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasCountryCode() => $_has(1);
  @$pb.TagNumber(2)
  void clearCountryCode() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get country => $_getSZ(2);
  @$pb.TagNumber(3)
  set country($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasCountry() => $_has(2);
  @$pb.TagNumber(3)
  void clearCountry() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get region => $_getSZ(3);
  @$pb.TagNumber(4)
  set region($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasRegion() => $_has(3);
  @$pb.TagNumber(4)
  void clearRegion() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get city => $_getSZ(4);
  @$pb.TagNumber(5)
  set city($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasCity() => $_has(4);
  @$pb.TagNumber(5)
  void clearCity() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get asn => $_getSZ(5);
  @$pb.TagNumber(6)
  set asn($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasAsn() => $_has(5);
  @$pb.TagNumber(6)
  void clearAsn() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get org => $_getSZ(6);
  @$pb.TagNumber(7)
  set org($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasOrg() => $_has(6);
  @$pb.TagNumber(7)
  void clearOrg() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.String get isp => $_getSZ(7);
  @$pb.TagNumber(8)
  set isp($core.String value) => $_setString(7, value);
  @$pb.TagNumber(8)
  $core.bool hasIsp() => $_has(7);
  @$pb.TagNumber(8)
  void clearIsp() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.String get timezone => $_getSZ(8);
  @$pb.TagNumber(9)
  set timezone($core.String value) => $_setString(8, value);
  @$pb.TagNumber(9)
  $core.bool hasTimezone() => $_has(8);
  @$pb.TagNumber(9)
  void clearTimezone() => $_clearField(9);

  @$pb.TagNumber(10)
  $core.double get latitude => $_getN(9);
  @$pb.TagNumber(10)
  set latitude($core.double value) => $_setDouble(9, value);
  @$pb.TagNumber(10)
  $core.bool hasLatitude() => $_has(9);
  @$pb.TagNumber(10)
  void clearLatitude() => $_clearField(10);

  @$pb.TagNumber(11)
  $core.double get longitude => $_getN(10);
  @$pb.TagNumber(11)
  set longitude($core.double value) => $_setDouble(10, value);
  @$pb.TagNumber(11)
  $core.bool hasLongitude() => $_has(10);
  @$pb.TagNumber(11)
  void clearLongitude() => $_clearField(11);

  @$pb.TagNumber(12)
  $core.bool get datacenter => $_getBF(11);
  @$pb.TagNumber(12)
  set datacenter($core.bool value) => $_setBool(11, value);
  @$pb.TagNumber(12)
  $core.bool hasDatacenter() => $_has(11);
  @$pb.TagNumber(12)
  void clearDatacenter() => $_clearField(12);

  @$pb.TagNumber(13)
  $core.bool get vpn => $_getBF(12);
  @$pb.TagNumber(13)
  set vpn($core.bool value) => $_setBool(12, value);
  @$pb.TagNumber(13)
  $core.bool hasVpn() => $_has(12);
  @$pb.TagNumber(13)
  void clearVpn() => $_clearField(13);

  @$pb.TagNumber(14)
  $core.bool get proxy => $_getBF(13);
  @$pb.TagNumber(14)
  set proxy($core.bool value) => $_setBool(13, value);
  @$pb.TagNumber(14)
  $core.bool hasProxy() => $_has(13);
  @$pb.TagNumber(14)
  void clearProxy() => $_clearField(14);

  @$pb.TagNumber(15)
  $core.bool get tor => $_getBF(14);
  @$pb.TagNumber(15)
  set tor($core.bool value) => $_setBool(14, value);
  @$pb.TagNumber(15)
  $core.bool hasTor() => $_has(14);
  @$pb.TagNumber(15)
  void clearTor() => $_clearField(15);

  @$pb.TagNumber(16)
  $core.bool get mobile => $_getBF(15);
  @$pb.TagNumber(16)
  set mobile($core.bool value) => $_setBool(15, value);
  @$pb.TagNumber(16)
  $core.bool hasMobile() => $_has(15);
  @$pb.TagNumber(16)
  void clearMobile() => $_clearField(16);

  @$pb.TagNumber(17)
  $core.int get riskScore => $_getIZ(16);
  @$pb.TagNumber(17)
  set riskScore($core.int value) => $_setSignedInt32(16, value);
  @$pb.TagNumber(17)
  $core.bool hasRiskScore() => $_has(16);
  @$pb.TagNumber(17)
  void clearRiskScore() => $_clearField(17);

  @$pb.TagNumber(18)
  $core.String get source => $_getSZ(17);
  @$pb.TagNumber(18)
  set source($core.String value) => $_setString(17, value);
  @$pb.TagNumber(18)
  $core.bool hasSource() => $_has(17);
  @$pb.TagNumber(18)
  void clearSource() => $_clearField(18);
}

/// One server a check tried.
class NetworkCheckTarget extends $pb.GeneratedMessage {
  factory NetworkCheckTarget({
    $core.String? name,
    NetworkCheckStatus? status,
    $fixnum.Int64? durationMs,
    $core.String? detail,
  }) {
    final result = create();
    if (name != null) result.name = name;
    if (status != null) result.status = status;
    if (durationMs != null) result.durationMs = durationMs;
    if (detail != null) result.detail = detail;
    return result;
  }

  NetworkCheckTarget._();

  factory NetworkCheckTarget.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory NetworkCheckTarget.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'NetworkCheckTarget',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'name')
    ..aE<NetworkCheckStatus>(2, _omitFieldNames ? '' : 'status',
        enumValues: NetworkCheckStatus.values)
    ..aInt64(3, _omitFieldNames ? '' : 'durationMs')
    ..aOS(4, _omitFieldNames ? '' : 'detail')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NetworkCheckTarget clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NetworkCheckTarget copyWith(void Function(NetworkCheckTarget) updates) =>
      super.copyWith((message) => updates(message as NetworkCheckTarget))
          as NetworkCheckTarget;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static NetworkCheckTarget create() => NetworkCheckTarget._();
  @$core.override
  NetworkCheckTarget createEmptyInstance() => create();
  static $pb.PbList<NetworkCheckTarget> createRepeated() =>
      $pb.PbList<NetworkCheckTarget>();
  @$core.pragma('dart2js:noInline')
  static NetworkCheckTarget getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<NetworkCheckTarget>(create);
  static NetworkCheckTarget? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get name => $_getSZ(0);
  @$pb.TagNumber(1)
  set name($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasName() => $_has(0);
  @$pb.TagNumber(1)
  void clearName() => $_clearField(1);

  /// OK, PARTIAL (it answered in a wrong way) or FAILED; CHECKING until it answers
  @$pb.TagNumber(2)
  NetworkCheckStatus get status => $_getN(1);
  @$pb.TagNumber(2)
  set status(NetworkCheckStatus value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasStatus() => $_has(1);
  @$pb.TagNumber(2)
  void clearStatus() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get durationMs => $_getI64(2);
  @$pb.TagNumber(3)
  set durationMs($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDurationMs() => $_has(2);
  @$pb.TagNumber(3)
  void clearDurationMs() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get detail => $_getSZ(3);
  @$pb.TagNumber(4)
  set detail($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasDetail() => $_has(3);
  @$pb.TagNumber(4)
  void clearDetail() => $_clearField(4);
}

class NetworkCheckResult extends $pb.GeneratedMessage {
  factory NetworkCheckResult({
    NetworkCheckId? id,
    NetworkCheckStatus? status,
    $core.Iterable<NetworkCheckTarget>? targets,
  }) {
    final result = create();
    if (id != null) result.id = id;
    if (status != null) result.status = status;
    if (targets != null) result.targets.addAll(targets);
    return result;
  }

  NetworkCheckResult._();

  factory NetworkCheckResult.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory NetworkCheckResult.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'NetworkCheckResult',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aE<NetworkCheckId>(1, _omitFieldNames ? '' : 'id',
        enumValues: NetworkCheckId.values)
    ..aE<NetworkCheckStatus>(2, _omitFieldNames ? '' : 'status',
        enumValues: NetworkCheckStatus.values)
    ..pPM<NetworkCheckTarget>(3, _omitFieldNames ? '' : 'targets',
        subBuilder: NetworkCheckTarget.create)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NetworkCheckResult clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NetworkCheckResult copyWith(void Function(NetworkCheckResult) updates) =>
      super.copyWith((message) => updates(message as NetworkCheckResult))
          as NetworkCheckResult;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static NetworkCheckResult create() => NetworkCheckResult._();
  @$core.override
  NetworkCheckResult createEmptyInstance() => create();
  static $pb.PbList<NetworkCheckResult> createRepeated() =>
      $pb.PbList<NetworkCheckResult>();
  @$core.pragma('dart2js:noInline')
  static NetworkCheckResult getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<NetworkCheckResult>(create);
  static NetworkCheckResult? _defaultInstance;

  @$pb.TagNumber(1)
  NetworkCheckId get id => $_getN(0);
  @$pb.TagNumber(1)
  set id(NetworkCheckId value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  NetworkCheckStatus get status => $_getN(1);
  @$pb.TagNumber(2)
  set status(NetworkCheckStatus value) => $_setField(2, value);
  @$pb.TagNumber(2)
  $core.bool hasStatus() => $_has(1);
  @$pb.TagNumber(2)
  void clearStatus() => $_clearField(2);

  @$pb.TagNumber(3)
  $pb.PbList<NetworkCheckTarget> get targets => $_getList(2);
}

class NetworkCheckReport extends $pb.GeneratedMessage {
  factory NetworkCheckReport({
    $core.Iterable<NetworkCheckResult>? results,
    $core.bool? done,
    NetworkSuggestion? suggestion,
  }) {
    final result = create();
    if (results != null) result.results.addAll(results);
    if (done != null) result.done = done;
    if (suggestion != null) result.suggestion = suggestion;
    return result;
  }

  NetworkCheckReport._();

  factory NetworkCheckReport.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory NetworkCheckReport.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'NetworkCheckReport',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..pPM<NetworkCheckResult>(1, _omitFieldNames ? '' : 'results',
        subBuilder: NetworkCheckResult.create)
    ..aOB(2, _omitFieldNames ? '' : 'done')
    ..aE<NetworkSuggestion>(3, _omitFieldNames ? '' : 'suggestion',
        enumValues: NetworkSuggestion.values)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NetworkCheckReport clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  NetworkCheckReport copyWith(void Function(NetworkCheckReport) updates) =>
      super.copyWith((message) => updates(message as NetworkCheckReport))
          as NetworkCheckReport;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static NetworkCheckReport create() => NetworkCheckReport._();
  @$core.override
  NetworkCheckReport createEmptyInstance() => create();
  static $pb.PbList<NetworkCheckReport> createRepeated() =>
      $pb.PbList<NetworkCheckReport>();
  @$core.pragma('dart2js:noInline')
  static NetworkCheckReport getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<NetworkCheckReport>(create);
  static NetworkCheckReport? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<NetworkCheckResult> get results => $_getList(0);

  @$pb.TagNumber(2)
  $core.bool get done => $_getBF(1);
  @$pb.TagNumber(2)
  set done($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasDone() => $_has(1);
  @$pb.TagNumber(2)
  void clearDone() => $_clearField(2);

  @$pb.TagNumber(3)
  NetworkSuggestion get suggestion => $_getN(2);
  @$pb.TagNumber(3)
  set suggestion(NetworkSuggestion value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasSuggestion() => $_has(2);
  @$pb.TagNumber(3)
  void clearSuggestion() => $_clearField(3);
}

/// What FilternetReport measures and how it writes the report.
class FilternetReportRequest extends $pb.GeneratedMessage {
  factory FilternetReportRequest({
    $core.String? lang,
    $core.String? region,
    $core.bool? quick,
  }) {
    final result = create();
    if (lang != null) result.lang = lang;
    if (region != null) result.region = region;
    if (quick != null) result.quick = quick;
    return result;
  }

  FilternetReportRequest._();

  factory FilternetReportRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory FilternetReportRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'FilternetReportRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'lang')
    ..aOS(2, _omitFieldNames ? '' : 'region')
    ..aOB(3, _omitFieldNames ? '' : 'quick')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  FilternetReportRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  FilternetReportRequest copyWith(
          void Function(FilternetReportRequest) updates) =>
      super.copyWith((message) => updates(message as FilternetReportRequest))
          as FilternetReportRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static FilternetReportRequest create() => FilternetReportRequest._();
  @$core.override
  FilternetReportRequest createEmptyInstance() => create();
  static $pb.PbList<FilternetReportRequest> createRepeated() =>
      $pb.PbList<FilternetReportRequest>();
  @$core.pragma('dart2js:noInline')
  static FilternetReportRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<FilternetReportRequest>(create);
  static FilternetReportRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get lang => $_getSZ(0);
  @$pb.TagNumber(1)
  set lang($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasLang() => $_has(0);
  @$pb.TagNumber(1)
  void clearLang() => $_clearField(1);

  /// the probes and speed test servers of a region: ir, cn, ru or global; another is global
  @$pb.TagNumber(2)
  $core.String get region => $_getSZ(1);
  @$pb.TagNumber(2)
  set region($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasRegion() => $_has(1);
  @$pb.TagNumber(2)
  void clearRegion() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.bool get quick => $_getBF(2);
  @$pb.TagNumber(3)
  set quick($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasQuick() => $_has(2);
  @$pb.TagNumber(3)
  void clearQuick() => $_clearField(3);
}

/// The progress of FilternetReport; the last one has done and the report.
class FilternetReportEvent extends $pb.GeneratedMessage {
  factory FilternetReportEvent({
    $core.String? stage,
    $core.int? percent,
    $core.String? detail,
    $core.bool? done,
    $core.List<$core.int>? html,
  }) {
    final result = create();
    if (stage != null) result.stage = stage;
    if (percent != null) result.percent = percent;
    if (detail != null) result.detail = detail;
    if (done != null) result.done = done;
    if (html != null) result.html = html;
    return result;
  }

  FilternetReportEvent._();

  factory FilternetReportEvent.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory FilternetReportEvent.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'FilternetReportEvent',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'stage')
    ..aI(2, _omitFieldNames ? '' : 'percent')
    ..aOS(3, _omitFieldNames ? '' : 'detail')
    ..aOB(4, _omitFieldNames ? '' : 'done')
    ..a<$core.List<$core.int>>(
        5, _omitFieldNames ? '' : 'html', $pb.PbFieldType.OY)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  FilternetReportEvent clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  FilternetReportEvent copyWith(void Function(FilternetReportEvent) updates) =>
      super.copyWith((message) => updates(message as FilternetReportEvent))
          as FilternetReportEvent;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static FilternetReportEvent create() => FilternetReportEvent._();
  @$core.override
  FilternetReportEvent createEmptyInstance() => create();
  static $pb.PbList<FilternetReportEvent> createRepeated() =>
      $pb.PbList<FilternetReportEvent>();
  @$core.pragma('dart2js:noInline')
  static FilternetReportEvent getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<FilternetReportEvent>(create);
  static FilternetReportEvent? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get stage => $_getSZ(0);
  @$pb.TagNumber(1)
  set stage($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasStage() => $_has(0);
  @$pb.TagNumber(1)
  void clearStage() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.int get percent => $_getIZ(1);
  @$pb.TagNumber(2)
  set percent($core.int value) => $_setSignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPercent() => $_has(1);
  @$pb.TagNumber(2)
  void clearPercent() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get detail => $_getSZ(2);
  @$pb.TagNumber(3)
  set detail($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDetail() => $_has(2);
  @$pb.TagNumber(3)
  void clearDetail() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.bool get done => $_getBF(3);
  @$pb.TagNumber(4)
  set done($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasDone() => $_has(3);
  @$pb.TagNumber(4)
  void clearDone() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.List<$core.int> get html => $_getN(4);
  @$pb.TagNumber(5)
  set html($core.List<$core.int> value) => $_setBytes(4, value);
  @$pb.TagNumber(5)
  $core.bool hasHtml() => $_has(4);
  @$pb.TagNumber(5)
  void clearHtml() => $_clearField(5);
}

/// A connection the core carries, as the route sees it. Sizes are in bytes.
class Connection extends $pb.GeneratedMessage {
  factory Connection({
    $core.String? id,
    $core.String? network,
    $core.String? inbound,
    $core.String? inboundType,
    $core.String? source,
    $core.String? destination,
    $core.String? host,
    $core.String? protocol,
    $core.String? process,
    $core.String? rule,
    $core.Iterable<$core.String>? chain,
    $fixnum.Int64? upload,
    $fixnum.Int64? download,
    $fixnum.Int64? uploadSpeed,
    $fixnum.Int64? downloadSpeed,
    $fixnum.Int64? startedAt,
  }) {
    final result = create();
    if (id != null) result.id = id;
    if (network != null) result.network = network;
    if (inbound != null) result.inbound = inbound;
    if (inboundType != null) result.inboundType = inboundType;
    if (source != null) result.source = source;
    if (destination != null) result.destination = destination;
    if (host != null) result.host = host;
    if (protocol != null) result.protocol = protocol;
    if (process != null) result.process = process;
    if (rule != null) result.rule = rule;
    if (chain != null) result.chain.addAll(chain);
    if (upload != null) result.upload = upload;
    if (download != null) result.download = download;
    if (uploadSpeed != null) result.uploadSpeed = uploadSpeed;
    if (downloadSpeed != null) result.downloadSpeed = downloadSpeed;
    if (startedAt != null) result.startedAt = startedAt;
    return result;
  }

  Connection._();

  factory Connection.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory Connection.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Connection',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aOS(2, _omitFieldNames ? '' : 'network')
    ..aOS(3, _omitFieldNames ? '' : 'inbound')
    ..aOS(4, _omitFieldNames ? '' : 'inboundType')
    ..aOS(5, _omitFieldNames ? '' : 'source')
    ..aOS(6, _omitFieldNames ? '' : 'destination')
    ..aOS(7, _omitFieldNames ? '' : 'host')
    ..aOS(8, _omitFieldNames ? '' : 'protocol')
    ..aOS(9, _omitFieldNames ? '' : 'process')
    ..aOS(10, _omitFieldNames ? '' : 'rule')
    ..pPS(11, _omitFieldNames ? '' : 'chain')
    ..aInt64(12, _omitFieldNames ? '' : 'upload')
    ..aInt64(13, _omitFieldNames ? '' : 'download')
    ..aInt64(14, _omitFieldNames ? '' : 'uploadSpeed')
    ..aInt64(15, _omitFieldNames ? '' : 'downloadSpeed')
    ..aInt64(16, _omitFieldNames ? '' : 'startedAt')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Connection clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Connection copyWith(void Function(Connection) updates) =>
      super.copyWith((message) => updates(message as Connection)) as Connection;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static Connection create() => Connection._();
  @$core.override
  Connection createEmptyInstance() => create();
  static $pb.PbList<Connection> createRepeated() => $pb.PbList<Connection>();
  @$core.pragma('dart2js:noInline')
  static Connection getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Connection>(create);
  static Connection? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get network => $_getSZ(1);
  @$pb.TagNumber(2)
  set network($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasNetwork() => $_has(1);
  @$pb.TagNumber(2)
  void clearNetwork() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get inbound => $_getSZ(2);
  @$pb.TagNumber(3)
  set inbound($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasInbound() => $_has(2);
  @$pb.TagNumber(3)
  void clearInbound() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get inboundType => $_getSZ(3);
  @$pb.TagNumber(4)
  set inboundType($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasInboundType() => $_has(3);
  @$pb.TagNumber(4)
  void clearInboundType() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get source => $_getSZ(4);
  @$pb.TagNumber(5)
  set source($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasSource() => $_has(4);
  @$pb.TagNumber(5)
  void clearSource() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get destination => $_getSZ(5);
  @$pb.TagNumber(6)
  set destination($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasDestination() => $_has(5);
  @$pb.TagNumber(6)
  void clearDestination() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get host => $_getSZ(6);
  @$pb.TagNumber(7)
  set host($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasHost() => $_has(6);
  @$pb.TagNumber(7)
  void clearHost() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.String get protocol => $_getSZ(7);
  @$pb.TagNumber(8)
  set protocol($core.String value) => $_setString(7, value);
  @$pb.TagNumber(8)
  $core.bool hasProtocol() => $_has(7);
  @$pb.TagNumber(8)
  void clearProtocol() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.String get process => $_getSZ(8);
  @$pb.TagNumber(9)
  set process($core.String value) => $_setString(8, value);
  @$pb.TagNumber(9)
  $core.bool hasProcess() => $_has(8);
  @$pb.TagNumber(9)
  void clearProcess() => $_clearField(9);

  @$pb.TagNumber(10)
  $core.String get rule => $_getSZ(9);
  @$pb.TagNumber(10)
  set rule($core.String value) => $_setString(9, value);
  @$pb.TagNumber(10)
  $core.bool hasRule() => $_has(9);
  @$pb.TagNumber(10)
  void clearRule() => $_clearField(10);

  @$pb.TagNumber(11)
  $pb.PbList<$core.String> get chain => $_getList(10);

  @$pb.TagNumber(12)
  $fixnum.Int64 get upload => $_getI64(11);
  @$pb.TagNumber(12)
  set upload($fixnum.Int64 value) => $_setInt64(11, value);
  @$pb.TagNumber(12)
  $core.bool hasUpload() => $_has(11);
  @$pb.TagNumber(12)
  void clearUpload() => $_clearField(12);

  @$pb.TagNumber(13)
  $fixnum.Int64 get download => $_getI64(12);
  @$pb.TagNumber(13)
  set download($fixnum.Int64 value) => $_setInt64(12, value);
  @$pb.TagNumber(13)
  $core.bool hasDownload() => $_has(12);
  @$pb.TagNumber(13)
  void clearDownload() => $_clearField(13);

  @$pb.TagNumber(14)
  $fixnum.Int64 get uploadSpeed => $_getI64(13);
  @$pb.TagNumber(14)
  set uploadSpeed($fixnum.Int64 value) => $_setInt64(13, value);
  @$pb.TagNumber(14)
  $core.bool hasUploadSpeed() => $_has(13);
  @$pb.TagNumber(14)
  void clearUploadSpeed() => $_clearField(14);

  @$pb.TagNumber(15)
  $fixnum.Int64 get downloadSpeed => $_getI64(14);
  @$pb.TagNumber(15)
  set downloadSpeed($fixnum.Int64 value) => $_setInt64(14, value);
  @$pb.TagNumber(15)
  $core.bool hasDownloadSpeed() => $_has(14);
  @$pb.TagNumber(15)
  void clearDownloadSpeed() => $_clearField(15);

  @$pb.TagNumber(16)
  $fixnum.Int64 get startedAt => $_getI64(15);
  @$pb.TagNumber(16)
  set startedAt($fixnum.Int64 value) => $_setInt64(15, value);
  @$pb.TagNumber(16)
  $core.bool hasStartedAt() => $_has(15);
  @$pb.TagNumber(16)
  void clearStartedAt() => $_clearField(16);
}

class ConnectionsRequest extends $pb.GeneratedMessage {
  factory ConnectionsRequest({
    $core.int? intervalMs,
  }) {
    final result = create();
    if (intervalMs != null) result.intervalMs = intervalMs;
    return result;
  }

  ConnectionsRequest._();

  factory ConnectionsRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory ConnectionsRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ConnectionsRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aI(1, _omitFieldNames ? '' : 'intervalMs')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ConnectionsRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ConnectionsRequest copyWith(void Function(ConnectionsRequest) updates) =>
      super.copyWith((message) => updates(message as ConnectionsRequest))
          as ConnectionsRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static ConnectionsRequest create() => ConnectionsRequest._();
  @$core.override
  ConnectionsRequest createEmptyInstance() => create();
  static $pb.PbList<ConnectionsRequest> createRepeated() =>
      $pb.PbList<ConnectionsRequest>();
  @$core.pragma('dart2js:noInline')
  static ConnectionsRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ConnectionsRequest>(create);
  static ConnectionsRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.int get intervalMs => $_getIZ(0);
  @$pb.TagNumber(1)
  set intervalMs($core.int value) => $_setSignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasIntervalMs() => $_has(0);
  @$pb.TagNumber(1)
  void clearIntervalMs() => $_clearField(1);
}

/// Every connection the core carries now, sent again at each interval.
class ConnectionList extends $pb.GeneratedMessage {
  factory ConnectionList({
    $core.Iterable<Connection>? connections,
    $fixnum.Int64? uploadTotal,
    $fixnum.Int64? downloadTotal,
    $core.bool? findProcess,
  }) {
    final result = create();
    if (connections != null) result.connections.addAll(connections);
    if (uploadTotal != null) result.uploadTotal = uploadTotal;
    if (downloadTotal != null) result.downloadTotal = downloadTotal;
    if (findProcess != null) result.findProcess = findProcess;
    return result;
  }

  ConnectionList._();

  factory ConnectionList.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory ConnectionList.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ConnectionList',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..pPM<Connection>(1, _omitFieldNames ? '' : 'connections',
        subBuilder: Connection.create)
    ..aInt64(2, _omitFieldNames ? '' : 'uploadTotal')
    ..aInt64(3, _omitFieldNames ? '' : 'downloadTotal')
    ..aOB(4, _omitFieldNames ? '' : 'findProcess')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ConnectionList clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ConnectionList copyWith(void Function(ConnectionList) updates) =>
      super.copyWith((message) => updates(message as ConnectionList))
          as ConnectionList;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static ConnectionList create() => ConnectionList._();
  @$core.override
  ConnectionList createEmptyInstance() => create();
  static $pb.PbList<ConnectionList> createRepeated() =>
      $pb.PbList<ConnectionList>();
  @$core.pragma('dart2js:noInline')
  static ConnectionList getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ConnectionList>(create);
  static ConnectionList? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<Connection> get connections => $_getList(0);

  @$pb.TagNumber(2)
  $fixnum.Int64 get uploadTotal => $_getI64(1);
  @$pb.TagNumber(2)
  set uploadTotal($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasUploadTotal() => $_has(1);
  @$pb.TagNumber(2)
  void clearUploadTotal() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get downloadTotal => $_getI64(2);
  @$pb.TagNumber(3)
  set downloadTotal($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDownloadTotal() => $_has(2);
  @$pb.TagNumber(3)
  void clearDownloadTotal() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.bool get findProcess => $_getBF(3);
  @$pb.TagNumber(4)
  set findProcess($core.bool value) => $_setBool(3, value);
  @$pb.TagNumber(4)
  $core.bool hasFindProcess() => $_has(3);
  @$pb.TagNumber(4)
  void clearFindProcess() => $_clearField(4);
}

class CloseConnectionRequest extends $pb.GeneratedMessage {
  factory CloseConnectionRequest({
    $core.String? id,
    $core.bool? all,
  }) {
    final result = create();
    if (id != null) result.id = id;
    if (all != null) result.all = all;
    return result;
  }

  CloseConnectionRequest._();

  factory CloseConnectionRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory CloseConnectionRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CloseConnectionRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aOB(2, _omitFieldNames ? '' : 'all')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CloseConnectionRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CloseConnectionRequest copyWith(
          void Function(CloseConnectionRequest) updates) =>
      super.copyWith((message) => updates(message as CloseConnectionRequest))
          as CloseConnectionRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static CloseConnectionRequest create() => CloseConnectionRequest._();
  @$core.override
  CloseConnectionRequest createEmptyInstance() => create();
  static $pb.PbList<CloseConnectionRequest> createRepeated() =>
      $pb.PbList<CloseConnectionRequest>();
  @$core.pragma('dart2js:noInline')
  static CloseConnectionRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<CloseConnectionRequest>(create);
  static CloseConnectionRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.bool get all => $_getBF(1);
  @$pb.TagNumber(2)
  set all($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasAll() => $_has(1);
  @$pb.TagNumber(2)
  void clearAll() => $_clearField(2);
}

class TagInProfileRequest extends $pb.GeneratedMessage {
  factory TagInProfileRequest({
    $core.String? tag,
    $core.String? configContent,
  }) {
    final result = create();
    if (tag != null) result.tag = tag;
    if (configContent != null) result.configContent = configContent;
    return result;
  }

  TagInProfileRequest._();

  factory TagInProfileRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory TagInProfileRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'TagInProfileRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'tag')
    ..aOS(2, _omitFieldNames ? '' : 'configContent')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TagInProfileRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TagInProfileRequest copyWith(void Function(TagInProfileRequest) updates) =>
      super.copyWith((message) => updates(message as TagInProfileRequest))
          as TagInProfileRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static TagInProfileRequest create() => TagInProfileRequest._();
  @$core.override
  TagInProfileRequest createEmptyInstance() => create();
  static $pb.PbList<TagInProfileRequest> createRepeated() =>
      $pb.PbList<TagInProfileRequest>();
  @$core.pragma('dart2js:noInline')
  static TagInProfileRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<TagInProfileRequest>(create);
  static TagInProfileRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get tag => $_getSZ(0);
  @$pb.TagNumber(1)
  set tag($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTag() => $_has(0);
  @$pb.TagNumber(1)
  void clearTag() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get configContent => $_getSZ(1);
  @$pb.TagNumber(2)
  set configContent($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasConfigContent() => $_has(1);
  @$pb.TagNumber(2)
  void clearConfigContent() => $_clearField(2);
}

class TagInProfileResponse extends $pb.GeneratedMessage {
  factory TagInProfileResponse({
    $core.String? tag,
    $core.String? error,
  }) {
    final result = create();
    if (tag != null) result.tag = tag;
    if (error != null) result.error = error;
    return result;
  }

  TagInProfileResponse._();

  factory TagInProfileResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory TagInProfileResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'TagInProfileResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'tag')
    ..aOS(2, _omitFieldNames ? '' : 'error')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TagInProfileResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TagInProfileResponse copyWith(void Function(TagInProfileResponse) updates) =>
      super.copyWith((message) => updates(message as TagInProfileResponse))
          as TagInProfileResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static TagInProfileResponse create() => TagInProfileResponse._();
  @$core.override
  TagInProfileResponse createEmptyInstance() => create();
  static $pb.PbList<TagInProfileResponse> createRepeated() =>
      $pb.PbList<TagInProfileResponse>();
  @$core.pragma('dart2js:noInline')
  static TagInProfileResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<TagInProfileResponse>(create);
  static TagInProfileResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get tag => $_getSZ(0);
  @$pb.TagNumber(1)
  set tag($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTag() => $_has(0);
  @$pb.TagNumber(1)
  void clearTag() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get error => $_getSZ(1);
  @$pb.TagNumber(2)
  set error($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasError() => $_has(1);
  @$pb.TagNumber(2)
  void clearError() => $_clearField(2);
}

/// Where a connection to a domain or an address would go, without opening it.
class RouteTestRequest extends $pb.GeneratedMessage {
  factory RouteTestRequest({
    $core.String? target,
    $core.int? port,
    $core.String? network,
    $core.String? process,
    $core.String? address,
    $core.String? configPath,
    $core.String? hiddifySettingsJson,
  }) {
    final result = create();
    if (target != null) result.target = target;
    if (port != null) result.port = port;
    if (network != null) result.network = network;
    if (process != null) result.process = process;
    if (address != null) result.address = address;
    if (configPath != null) result.configPath = configPath;
    if (hiddifySettingsJson != null)
      result.hiddifySettingsJson = hiddifySettingsJson;
    return result;
  }

  RouteTestRequest._();

  factory RouteTestRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory RouteTestRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RouteTestRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'target')
    ..aI(2, _omitFieldNames ? '' : 'port', fieldType: $pb.PbFieldType.OU3)
    ..aOS(3, _omitFieldNames ? '' : 'network')
    ..aOS(4, _omitFieldNames ? '' : 'process')
    ..aOS(5, _omitFieldNames ? '' : 'address')
    ..aOS(6, _omitFieldNames ? '' : 'configPath')
    ..aOS(7, _omitFieldNames ? '' : 'hiddifySettingsJson')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RouteTestRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RouteTestRequest copyWith(void Function(RouteTestRequest) updates) =>
      super.copyWith((message) => updates(message as RouteTestRequest))
          as RouteTestRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static RouteTestRequest create() => RouteTestRequest._();
  @$core.override
  RouteTestRequest createEmptyInstance() => create();
  static $pb.PbList<RouteTestRequest> createRepeated() =>
      $pb.PbList<RouteTestRequest>();
  @$core.pragma('dart2js:noInline')
  static RouteTestRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<RouteTestRequest>(create);
  static RouteTestRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get target => $_getSZ(0);
  @$pb.TagNumber(1)
  set target($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTarget() => $_has(0);
  @$pb.TagNumber(1)
  void clearTarget() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.int get port => $_getIZ(1);
  @$pb.TagNumber(2)
  set port($core.int value) => $_setUnsignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPort() => $_has(1);
  @$pb.TagNumber(2)
  void clearPort() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get network => $_getSZ(2);
  @$pb.TagNumber(3)
  set network($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasNetwork() => $_has(2);
  @$pb.TagNumber(3)
  void clearNetwork() => $_clearField(3);

  /// the program the connection comes from, for the rules by app: a process name or path (chrome,
  /// chrome.exe, /usr/bin/firefox) or an Android package name (com.android.chrome); none when empty
  @$pb.TagNumber(4)
  $core.String get process => $_getSZ(3);
  @$pb.TagNumber(4)
  set process($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasProcess() => $_has(3);
  @$pb.TagNumber(4)
  void clearProcess() => $_clearField(4);

  /// the IP address the program connects to: with a domain target it is used instead of asking DNS,
  /// with an empty target it is what is tested; none when empty
  @$pb.TagNumber(5)
  $core.String get address => $_getSZ(4);
  @$pb.TagNumber(5)
  set address($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasAddress() => $_has(4);
  @$pb.TagNumber(5)
  void clearAddress() => $_clearField(5);

  /// while the core is not running, the route is tested on the config of this profile, as a start would
  /// build it, with nothing opened and no DNS asked; without it, such a test fails
  @$pb.TagNumber(6)
  $core.String get configPath => $_getSZ(5);
  @$pb.TagNumber(6)
  set configPath($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasConfigPath() => $_has(5);
  @$pb.TagNumber(6)
  void clearConfigPath() => $_clearField(6);

  /// with config_path: the settings to build it with, as ChangeHiddifySettings takes them; they are not
  /// kept. The current ones when empty
  @$pb.TagNumber(7)
  $core.String get hiddifySettingsJson => $_getSZ(6);
  @$pb.TagNumber(7)
  set hiddifySettingsJson($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasHiddifySettingsJson() => $_has(6);
  @$pb.TagNumber(7)
  void clearHiddifySettingsJson() => $_clearField(7);
}

class RouteTestDnsRule extends $pb.GeneratedMessage {
  factory RouteTestDnsRule({
    $core.int? index,
    $core.String? rule,
    $core.String? action,
  }) {
    final result = create();
    if (index != null) result.index = index;
    if (rule != null) result.rule = rule;
    if (action != null) result.action = action;
    return result;
  }

  RouteTestDnsRule._();

  factory RouteTestDnsRule.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory RouteTestDnsRule.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RouteTestDnsRule',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aI(1, _omitFieldNames ? '' : 'index')
    ..aOS(2, _omitFieldNames ? '' : 'rule')
    ..aOS(3, _omitFieldNames ? '' : 'action')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RouteTestDnsRule clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RouteTestDnsRule copyWith(void Function(RouteTestDnsRule) updates) =>
      super.copyWith((message) => updates(message as RouteTestDnsRule))
          as RouteTestDnsRule;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static RouteTestDnsRule create() => RouteTestDnsRule._();
  @$core.override
  RouteTestDnsRule createEmptyInstance() => create();
  static $pb.PbList<RouteTestDnsRule> createRepeated() =>
      $pb.PbList<RouteTestDnsRule>();
  @$core.pragma('dart2js:noInline')
  static RouteTestDnsRule getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<RouteTestDnsRule>(create);
  static RouteTestDnsRule? _defaultInstance;

  @$pb.TagNumber(1)
  $core.int get index => $_getIZ(0);
  @$pb.TagNumber(1)
  set index($core.int value) => $_setSignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasIndex() => $_has(0);
  @$pb.TagNumber(1)
  void clearIndex() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get rule => $_getSZ(1);
  @$pb.TagNumber(2)
  set rule($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasRule() => $_has(1);
  @$pb.TagNumber(2)
  void clearRule() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get action => $_getSZ(2);
  @$pb.TagNumber(3)
  set action($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasAction() => $_has(2);
  @$pb.TagNumber(3)
  void clearAction() => $_clearField(3);
}

class RouteTestDnsServer extends $pb.GeneratedMessage {
  factory RouteTestDnsServer({
    $core.String? tag,
    $core.String? type,
  }) {
    final result = create();
    if (tag != null) result.tag = tag;
    if (type != null) result.type = type;
    return result;
  }

  RouteTestDnsServer._();

  factory RouteTestDnsServer.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory RouteTestDnsServer.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RouteTestDnsServer',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'tag')
    ..aOS(2, _omitFieldNames ? '' : 'type')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RouteTestDnsServer clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RouteTestDnsServer copyWith(void Function(RouteTestDnsServer) updates) =>
      super.copyWith((message) => updates(message as RouteTestDnsServer))
          as RouteTestDnsServer;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static RouteTestDnsServer create() => RouteTestDnsServer._();
  @$core.override
  RouteTestDnsServer createEmptyInstance() => create();
  static $pb.PbList<RouteTestDnsServer> createRepeated() =>
      $pb.PbList<RouteTestDnsServer>();
  @$core.pragma('dart2js:noInline')
  static RouteTestDnsServer getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<RouteTestDnsServer>(create);
  static RouteTestDnsServer? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get tag => $_getSZ(0);
  @$pb.TagNumber(1)
  set tag($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasTag() => $_has(0);
  @$pb.TagNumber(1)
  void clearTag() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get type => $_getSZ(1);
  @$pb.TagNumber(2)
  set type($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasType() => $_has(1);
  @$pb.TagNumber(2)
  void clearType() => $_clearField(2);
}

class RouteTestResponse extends $pb.GeneratedMessage {
  factory RouteTestResponse({
    $core.String? domain,
    $core.String? destination,
    $core.String? inbound,
    $core.Iterable<$core.String>? addresses,
    $core.String? dnsError,
    $core.Iterable<RouteTestDnsRule>? dnsRules,
    $core.Iterable<RouteTestDnsServer>? dnsServers,
    $core.int? ruleIndex,
    $core.String? rule,
    $core.String? action,
    $core.String? outbound,
    $core.Iterable<$core.String>? chain,
    $core.String? error,
    $core.bool? offline,
    $core.Iterable<$core.String>? missingRuleSets,
  }) {
    final result = create();
    if (domain != null) result.domain = domain;
    if (destination != null) result.destination = destination;
    if (inbound != null) result.inbound = inbound;
    if (addresses != null) result.addresses.addAll(addresses);
    if (dnsError != null) result.dnsError = dnsError;
    if (dnsRules != null) result.dnsRules.addAll(dnsRules);
    if (dnsServers != null) result.dnsServers.addAll(dnsServers);
    if (ruleIndex != null) result.ruleIndex = ruleIndex;
    if (rule != null) result.rule = rule;
    if (action != null) result.action = action;
    if (outbound != null) result.outbound = outbound;
    if (chain != null) result.chain.addAll(chain);
    if (error != null) result.error = error;
    if (offline != null) result.offline = offline;
    if (missingRuleSets != null) result.missingRuleSets.addAll(missingRuleSets);
    return result;
  }

  RouteTestResponse._();

  factory RouteTestResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory RouteTestResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'RouteTestResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'domain')
    ..aOS(2, _omitFieldNames ? '' : 'destination')
    ..aOS(3, _omitFieldNames ? '' : 'inbound')
    ..pPS(4, _omitFieldNames ? '' : 'addresses')
    ..aOS(5, _omitFieldNames ? '' : 'dnsError')
    ..pPM<RouteTestDnsRule>(6, _omitFieldNames ? '' : 'dnsRules',
        subBuilder: RouteTestDnsRule.create)
    ..pPM<RouteTestDnsServer>(7, _omitFieldNames ? '' : 'dnsServers',
        subBuilder: RouteTestDnsServer.create)
    ..aI(8, _omitFieldNames ? '' : 'ruleIndex')
    ..aOS(9, _omitFieldNames ? '' : 'rule')
    ..aOS(10, _omitFieldNames ? '' : 'action')
    ..aOS(11, _omitFieldNames ? '' : 'outbound')
    ..pPS(12, _omitFieldNames ? '' : 'chain')
    ..aOS(13, _omitFieldNames ? '' : 'error')
    ..aOB(14, _omitFieldNames ? '' : 'offline')
    ..pPS(15, _omitFieldNames ? '' : 'missingRuleSets')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RouteTestResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  RouteTestResponse copyWith(void Function(RouteTestResponse) updates) =>
      super.copyWith((message) => updates(message as RouteTestResponse))
          as RouteTestResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static RouteTestResponse create() => RouteTestResponse._();
  @$core.override
  RouteTestResponse createEmptyInstance() => create();
  static $pb.PbList<RouteTestResponse> createRepeated() =>
      $pb.PbList<RouteTestResponse>();
  @$core.pragma('dart2js:noInline')
  static RouteTestResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<RouteTestResponse>(create);
  static RouteTestResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get domain => $_getSZ(0);
  @$pb.TagNumber(1)
  set domain($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasDomain() => $_has(0);
  @$pb.TagNumber(1)
  void clearDomain() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get destination => $_getSZ(1);
  @$pb.TagNumber(2)
  set destination($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasDestination() => $_has(1);
  @$pb.TagNumber(2)
  void clearDestination() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get inbound => $_getSZ(2);
  @$pb.TagNumber(3)
  set inbound($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasInbound() => $_has(2);
  @$pb.TagNumber(3)
  void clearInbound() => $_clearField(3);

  @$pb.TagNumber(4)
  $pb.PbList<$core.String> get addresses => $_getList(3);

  @$pb.TagNumber(5)
  $core.String get dnsError => $_getSZ(4);
  @$pb.TagNumber(5)
  set dnsError($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasDnsError() => $_has(4);
  @$pb.TagNumber(5)
  void clearDnsError() => $_clearField(5);

  @$pb.TagNumber(6)
  $pb.PbList<RouteTestDnsRule> get dnsRules => $_getList(5);

  @$pb.TagNumber(7)
  $pb.PbList<RouteTestDnsServer> get dnsServers => $_getList(6);

  @$pb.TagNumber(8)
  $core.int get ruleIndex => $_getIZ(7);
  @$pb.TagNumber(8)
  set ruleIndex($core.int value) => $_setSignedInt32(7, value);
  @$pb.TagNumber(8)
  $core.bool hasRuleIndex() => $_has(7);
  @$pb.TagNumber(8)
  void clearRuleIndex() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.String get rule => $_getSZ(8);
  @$pb.TagNumber(9)
  set rule($core.String value) => $_setString(8, value);
  @$pb.TagNumber(9)
  $core.bool hasRule() => $_has(8);
  @$pb.TagNumber(9)
  void clearRule() => $_clearField(9);

  @$pb.TagNumber(10)
  $core.String get action => $_getSZ(9);
  @$pb.TagNumber(10)
  set action($core.String value) => $_setString(9, value);
  @$pb.TagNumber(10)
  $core.bool hasAction() => $_has(9);
  @$pb.TagNumber(10)
  void clearAction() => $_clearField(10);

  @$pb.TagNumber(11)
  $core.String get outbound => $_getSZ(10);
  @$pb.TagNumber(11)
  set outbound($core.String value) => $_setString(10, value);
  @$pb.TagNumber(11)
  $core.bool hasOutbound() => $_has(10);
  @$pb.TagNumber(11)
  void clearOutbound() => $_clearField(11);

  @$pb.TagNumber(12)
  $pb.PbList<$core.String> get chain => $_getList(11);

  @$pb.TagNumber(13)
  $core.String get error => $_getSZ(12);
  @$pb.TagNumber(13)
  set error($core.String value) => $_setString(12, value);
  @$pb.TagNumber(13)
  $core.bool hasError() => $_has(12);
  @$pb.TagNumber(13)
  void clearError() => $_clearField(13);

  /// tested on the config of config_path, with the core not running: DNS was not asked, so a domain with
  /// no address given meets no rule by IP address
  @$pb.TagNumber(14)
  $core.bool get offline => $_getBF(13);
  @$pb.TagNumber(14)
  set offline($core.bool value) => $_setBool(13, value);
  @$pb.TagNumber(14)
  $core.bool hasOffline() => $_has(13);
  @$pb.TagNumber(14)
  void clearOffline() => $_clearField(14);

  /// offline: the rule sets the route rules use that could not be downloaded; they matched nothing
  @$pb.TagNumber(15)
  $pb.PbList<$core.String> get missingRuleSets => $_getList(14);
}

/// A command for the running app, from the command line (HiddifyCli app <command> [args]).
class AppControlRequest extends $pb.GeneratedMessage {
  factory AppControlRequest({
    $core.String? id,
    $core.String? command,
    $core.Iterable<$core.String>? args,
  }) {
    final result = create();
    if (id != null) result.id = id;
    if (command != null) result.command = command;
    if (args != null) result.args.addAll(args);
    return result;
  }

  AppControlRequest._();

  factory AppControlRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory AppControlRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AppControlRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aOS(2, _omitFieldNames ? '' : 'command')
    ..pPS(3, _omitFieldNames ? '' : 'args')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AppControlRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AppControlRequest copyWith(void Function(AppControlRequest) updates) =>
      super.copyWith((message) => updates(message as AppControlRequest))
          as AppControlRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static AppControlRequest create() => AppControlRequest._();
  @$core.override
  AppControlRequest createEmptyInstance() => create();
  static $pb.PbList<AppControlRequest> createRepeated() =>
      $pb.PbList<AppControlRequest>();
  @$core.pragma('dart2js:noInline')
  static AppControlRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<AppControlRequest>(create);
  static AppControlRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  /// status, connect, disconnect, toggle, profiles, profile <name or id>, proxies, proxy <name>,
  /// mode <proxy|system-proxy|vpn>
  @$pb.TagNumber(2)
  $core.String get command => $_getSZ(1);
  @$pb.TagNumber(2)
  set command($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasCommand() => $_has(1);
  @$pb.TagNumber(2)
  void clearCommand() => $_clearField(2);

  @$pb.TagNumber(3)
  $pb.PbList<$core.String> get args => $_getList(2);
}

/// The app's answer to an AppControlRequest.
class AppControlResponse extends $pb.GeneratedMessage {
  factory AppControlResponse({
    $core.String? id,
    $core.bool? ok,
    $core.String? message,
  }) {
    final result = create();
    if (id != null) result.id = id;
    if (ok != null) result.ok = ok;
    if (message != null) result.message = message;
    return result;
  }

  AppControlResponse._();

  factory AppControlResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory AppControlResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'AppControlResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aOB(2, _omitFieldNames ? '' : 'ok')
    ..aOS(3, _omitFieldNames ? '' : 'message')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AppControlResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  AppControlResponse copyWith(void Function(AppControlResponse) updates) =>
      super.copyWith((message) => updates(message as AppControlResponse))
          as AppControlResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static AppControlResponse create() => AppControlResponse._();
  @$core.override
  AppControlResponse createEmptyInstance() => create();
  static $pb.PbList<AppControlResponse> createRepeated() =>
      $pb.PbList<AppControlResponse>();
  @$core.pragma('dart2js:noInline')
  static AppControlResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<AppControlResponse>(create);
  static AppControlResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.bool get ok => $_getBF(1);
  @$pb.TagNumber(2)
  set ok($core.bool value) => $_setBool(1, value);
  @$pb.TagNumber(2)
  $core.bool hasOk() => $_has(1);
  @$pb.TagNumber(2)
  void clearOk() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get message => $_getSZ(2);
  @$pb.TagNumber(3)
  set message($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasMessage() => $_has(2);
  @$pb.TagNumber(3)
  void clearMessage() => $_clearField(3);
}

class DownloadFileRequest extends $pb.GeneratedMessage {
  factory DownloadFileRequest({
    $core.String? url,
    $core.String? path,
    $core.String? userAgent,
    $core.String? githubProxy,
    $core.String? proxy,
    $core.bool? vpn,
  }) {
    final result = create();
    if (url != null) result.url = url;
    if (path != null) result.path = path;
    if (userAgent != null) result.userAgent = userAgent;
    if (githubProxy != null) result.githubProxy = githubProxy;
    if (proxy != null) result.proxy = proxy;
    if (vpn != null) result.vpn = vpn;
    return result;
  }

  DownloadFileRequest._();

  factory DownloadFileRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory DownloadFileRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DownloadFileRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'url')
    ..aOS(2, _omitFieldNames ? '' : 'path')
    ..aOS(3, _omitFieldNames ? '' : 'userAgent')
    ..aOS(4, _omitFieldNames ? '' : 'githubProxy')
    ..aOS(5, _omitFieldNames ? '' : 'proxy')
    ..aOB(6, _omitFieldNames ? '' : 'vpn')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DownloadFileRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DownloadFileRequest copyWith(void Function(DownloadFileRequest) updates) =>
      super.copyWith((message) => updates(message as DownloadFileRequest))
          as DownloadFileRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static DownloadFileRequest create() => DownloadFileRequest._();
  @$core.override
  DownloadFileRequest createEmptyInstance() => create();
  static $pb.PbList<DownloadFileRequest> createRepeated() =>
      $pb.PbList<DownloadFileRequest>();
  @$core.pragma('dart2js:noInline')
  static DownloadFileRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<DownloadFileRequest>(create);
  static DownloadFileRequest? _defaultInstance;

  /// http or https
  @$pb.TagNumber(1)
  $core.String get url => $_getSZ(0);
  @$pb.TagNumber(1)
  set url($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasUrl() => $_has(0);
  @$pb.TagNumber(1)
  void clearUrl() => $_clearField(1);

  /// Where the file is written, its folder made if needed; a file there is replaced once the whole
  /// new one came. What came of a download that broke is kept in path + ".part" and continued.
  @$pb.TagNumber(2)
  $core.String get path => $_getSZ(1);
  @$pb.TagNumber(2)
  set path($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasPath() => $_has(1);
  @$pb.TagNumber(2)
  void clearPath() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get userAgent => $_getSZ(2);
  @$pb.TagNumber(3)
  set userAgent($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasUserAgent() => $_has(2);
  @$pb.TagNumber(3)
  void clearUserAgent() => $_clearField(3);

  /// as in FetchUrlRequest
  @$pb.TagNumber(4)
  $core.String get githubProxy => $_getSZ(3);
  @$pb.TagNumber(4)
  set githubProxy($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasGithubProxy() => $_has(3);
  @$pb.TagNumber(4)
  void clearGithubProxy() => $_clearField(4);

  /// as in FetchUrlRequest
  @$pb.TagNumber(5)
  $core.String get proxy => $_getSZ(4);
  @$pb.TagNumber(5)
  set proxy($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasProxy() => $_has(4);
  @$pb.TagNumber(5)
  void clearProxy() => $_clearField(5);

  /// as in FetchUrlRequest
  @$pb.TagNumber(6)
  $core.bool get vpn => $_getBF(5);
  @$pb.TagNumber(6)
  set vpn($core.bool value) => $_setBool(5, value);
  @$pb.TagNumber(6)
  $core.bool hasVpn() => $_has(5);
  @$pb.TagNumber(6)
  void clearVpn() => $_clearField(6);
}

/// The progress of a download; the last one has done set.
class DownloadFileProgress extends $pb.GeneratedMessage {
  factory DownloadFileProgress({
    $fixnum.Int64? received,
    $fixnum.Int64? total,
    $core.bool? done,
    FetchUrlError? error,
    $core.String? errorDetail,
    $core.int? statusCode,
    $core.String? via,
  }) {
    final result = create();
    if (received != null) result.received = received;
    if (total != null) result.total = total;
    if (done != null) result.done = done;
    if (error != null) result.error = error;
    if (errorDetail != null) result.errorDetail = errorDetail;
    if (statusCode != null) result.statusCode = statusCode;
    if (via != null) result.via = via;
    return result;
  }

  DownloadFileProgress._();

  factory DownloadFileProgress.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory DownloadFileProgress.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'DownloadFileProgress',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aInt64(1, _omitFieldNames ? '' : 'received')
    ..aInt64(2, _omitFieldNames ? '' : 'total')
    ..aOB(3, _omitFieldNames ? '' : 'done')
    ..aE<FetchUrlError>(4, _omitFieldNames ? '' : 'error',
        enumValues: FetchUrlError.values)
    ..aOS(5, _omitFieldNames ? '' : 'errorDetail')
    ..aI(6, _omitFieldNames ? '' : 'statusCode')
    ..aOS(7, _omitFieldNames ? '' : 'via')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DownloadFileProgress clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  DownloadFileProgress copyWith(void Function(DownloadFileProgress) updates) =>
      super.copyWith((message) => updates(message as DownloadFileProgress))
          as DownloadFileProgress;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static DownloadFileProgress create() => DownloadFileProgress._();
  @$core.override
  DownloadFileProgress createEmptyInstance() => create();
  static $pb.PbList<DownloadFileProgress> createRepeated() =>
      $pb.PbList<DownloadFileProgress>();
  @$core.pragma('dart2js:noInline')
  static DownloadFileProgress getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<DownloadFileProgress>(create);
  static DownloadFileProgress? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get received => $_getI64(0);
  @$pb.TagNumber(1)
  set received($fixnum.Int64 value) => $_setInt64(0, value);
  @$pb.TagNumber(1)
  $core.bool hasReceived() => $_has(0);
  @$pb.TagNumber(1)
  void clearReceived() => $_clearField(1);

  /// the size the server announced; -1 when it gave none
  @$pb.TagNumber(2)
  $fixnum.Int64 get total => $_getI64(1);
  @$pb.TagNumber(2)
  set total($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasTotal() => $_has(1);
  @$pb.TagNumber(2)
  void clearTotal() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.bool get done => $_getBF(2);
  @$pb.TagNumber(3)
  set done($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDone() => $_has(2);
  @$pb.TagNumber(3)
  void clearDone() => $_clearField(3);

  /// with done: why no way gave the file (see FetchUrlResponse.error and error_detail)
  @$pb.TagNumber(4)
  FetchUrlError get error => $_getN(3);
  @$pb.TagNumber(4)
  set error(FetchUrlError value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasError() => $_has(3);
  @$pb.TagNumber(4)
  void clearError() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get errorDetail => $_getSZ(4);
  @$pb.TagNumber(5)
  set errorDetail($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasErrorDetail() => $_has(4);
  @$pb.TagNumber(5)
  void clearErrorDetail() => $_clearField(5);

  /// with done: the HTTP status of the answer used; the file is written only for a 2xx
  @$pb.TagNumber(6)
  $core.int get statusCode => $_getIZ(5);
  @$pb.TagNumber(6)
  set statusCode($core.int value) => $_setSignedInt32(5, value);
  @$pb.TagNumber(6)
  $core.bool hasStatusCode() => $_has(5);
  @$pb.TagNumber(6)
  void clearStatusCode() => $_clearField(6);

  /// with done: how the file came, as FetchUrlResponse.via
  @$pb.TagNumber(7)
  $core.String get via => $_getSZ(6);
  @$pb.TagNumber(7)
  set via($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasVia() => $_has(6);
  @$pb.TagNumber(7)
  void clearVia() => $_clearField(7);
}

/// TransferCheck is a result of the automatic transfer check: a small upload, download or both through
/// the fastest proxies after the periodic URL tests. It is not a speed test: time_ms includes connecting.
class TransferCheck extends $pb.GeneratedMessage {
  factory TransferCheck({
    $core.bool? passed,
    $core.int? timeMs,
    $fixnum.Int64? at,
  }) {
    final result = create();
    if (passed != null) result.passed = passed;
    if (timeMs != null) result.timeMs = timeMs;
    if (at != null) result.at = at;
    return result;
  }

  TransferCheck._();

  factory TransferCheck.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory TransferCheck.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'TransferCheck',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOB(1, _omitFieldNames ? '' : 'passed')
    ..aI(2, _omitFieldNames ? '' : 'timeMs')
    ..aInt64(3, _omitFieldNames ? '' : 'at')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TransferCheck clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TransferCheck copyWith(void Function(TransferCheck) updates) =>
      super.copyWith((message) => updates(message as TransferCheck))
          as TransferCheck;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static TransferCheck create() => TransferCheck._();
  @$core.override
  TransferCheck createEmptyInstance() => create();
  static $pb.PbList<TransferCheck> createRepeated() =>
      $pb.PbList<TransferCheck>();
  @$core.pragma('dart2js:noInline')
  static TransferCheck getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<TransferCheck>(create);
  static TransferCheck? _defaultInstance;

  @$pb.TagNumber(1)
  $core.bool get passed => $_getBF(0);
  @$pb.TagNumber(1)
  set passed($core.bool value) => $_setBool(0, value);
  @$pb.TagNumber(1)
  $core.bool hasPassed() => $_has(0);
  @$pb.TagNumber(1)
  void clearPassed() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.int get timeMs => $_getIZ(1);
  @$pb.TagNumber(2)
  set timeMs($core.int value) => $_setSignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasTimeMs() => $_has(1);
  @$pb.TagNumber(2)
  void clearTimeMs() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get at => $_getI64(2);
  @$pb.TagNumber(3)
  set at($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasAt() => $_has(2);
  @$pb.TagNumber(3)
  void clearAt() => $_clearField(3);
}

/// The small panel: proxy servers on the local network with their own users (HiddifyOptions.panel).
class PanelUser extends $pb.GeneratedMessage {
  factory PanelUser({
    $core.String? id,
    $core.String? name,
    $core.String? password,
  }) {
    final result = create();
    if (id != null) result.id = id;
    if (name != null) result.name = name;
    if (password != null) result.password = password;
    return result;
  }

  PanelUser._();

  factory PanelUser.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory PanelUser.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PanelUser',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..aOS(3, _omitFieldNames ? '' : 'password')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PanelUser clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PanelUser copyWith(void Function(PanelUser) updates) =>
      super.copyWith((message) => updates(message as PanelUser)) as PanelUser;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static PanelUser create() => PanelUser._();
  @$core.override
  PanelUser createEmptyInstance() => create();
  static $pb.PbList<PanelUser> createRepeated() => $pb.PbList<PanelUser>();
  @$core.pragma('dart2js:noInline')
  static PanelUser getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<PanelUser>(create);
  static PanelUser? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get password => $_getSZ(2);
  @$pb.TagNumber(3)
  set password($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasPassword() => $_has(2);
  @$pb.TagNumber(3)
  void clearPassword() => $_clearField(3);
}

class PanelUserList extends $pb.GeneratedMessage {
  factory PanelUserList({
    $core.Iterable<PanelUser>? users,
    $core.String? keys,
  }) {
    final result = create();
    if (users != null) result.users.addAll(users);
    if (keys != null) result.keys = keys;
    return result;
  }

  PanelUserList._();

  factory PanelUserList.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory PanelUserList.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PanelUserList',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..pPM<PanelUser>(1, _omitFieldNames ? '' : 'users',
        subBuilder: PanelUser.create)
    ..aOS(2, _omitFieldNames ? '' : 'keys')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PanelUserList clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PanelUserList copyWith(void Function(PanelUserList) updates) =>
      super.copyWith((message) => updates(message as PanelUserList))
          as PanelUserList;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static PanelUserList create() => PanelUserList._();
  @$core.override
  PanelUserList createEmptyInstance() => create();
  static $pb.PbList<PanelUserList> createRepeated() =>
      $pb.PbList<PanelUserList>();
  @$core.pragma('dart2js:noInline')
  static PanelUserList getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PanelUserList>(create);
  static PanelUserList? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<PanelUser> get users => $_getList(0);

  /// The keys their links are made of (HiddifyOptions.panel.keys), for the engine to serve the same links as this core would.
  /// As secret as the passwords.
  @$pb.TagNumber(2)
  $core.String get keys => $_getSZ(1);
  @$pb.TagNumber(2)
  set keys($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasKeys() => $_has(1);
  @$pb.TagNumber(2)
  void clearKeys() => $_clearField(2);
}

class PanelUserID extends $pb.GeneratedMessage {
  factory PanelUserID({
    $core.String? id,
  }) {
    final result = create();
    if (id != null) result.id = id;
    return result;
  }

  PanelUserID._();

  factory PanelUserID.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory PanelUserID.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PanelUserID',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PanelUserID clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PanelUserID copyWith(void Function(PanelUserID) updates) =>
      super.copyWith((message) => updates(message as PanelUserID))
          as PanelUserID;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static PanelUserID create() => PanelUserID._();
  @$core.override
  PanelUserID createEmptyInstance() => create();
  static $pb.PbList<PanelUserID> createRepeated() => $pb.PbList<PanelUserID>();
  @$core.pragma('dart2js:noInline')
  static PanelUserID getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PanelUserID>(create);
  static PanelUserID? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);
}

class PanelTraffic extends $pb.GeneratedMessage {
  factory PanelTraffic({
    $core.String? id,
    $fixnum.Int64? upload,
    $fixnum.Int64? download,
    $core.String? page,
    $core.String? internetPage,
  }) {
    final result = create();
    if (id != null) result.id = id;
    if (upload != null) result.upload = upload;
    if (download != null) result.download = download;
    if (page != null) result.page = page;
    if (internetPage != null) result.internetPage = internetPage;
    return result;
  }

  PanelTraffic._();

  factory PanelTraffic.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory PanelTraffic.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PanelTraffic',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aInt64(2, _omitFieldNames ? '' : 'upload')
    ..aInt64(3, _omitFieldNames ? '' : 'download')
    ..aOS(4, _omitFieldNames ? '' : 'page')
    ..aOS(5, _omitFieldNames ? '' : 'internetPage')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PanelTraffic clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PanelTraffic copyWith(void Function(PanelTraffic) updates) =>
      super.copyWith((message) => updates(message as PanelTraffic))
          as PanelTraffic;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static PanelTraffic create() => PanelTraffic._();
  @$core.override
  PanelTraffic createEmptyInstance() => create();
  static $pb.PbList<PanelTraffic> createRepeated() =>
      $pb.PbList<PanelTraffic>();
  @$core.pragma('dart2js:noInline')
  static PanelTraffic getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PanelTraffic>(create);
  static PanelTraffic? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => $_clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get upload => $_getI64(1);
  @$pb.TagNumber(2)
  set upload($fixnum.Int64 value) => $_setInt64(1, value);
  @$pb.TagNumber(2)
  $core.bool hasUpload() => $_has(1);
  @$pb.TagNumber(2)
  void clearUpload() => $_clearField(2);

  @$pb.TagNumber(3)
  $fixnum.Int64 get download => $_getI64(2);
  @$pb.TagNumber(3)
  set download($fixnum.Int64 value) => $_setInt64(2, value);
  @$pb.TagNumber(3)
  $core.bool hasDownload() => $_has(2);
  @$pb.TagNumber(3)
  void clearDownload() => $_clearField(3);

  /// The address of the user's share page on the local network, what its QR code carries; empty while none is served. It
  /// is a secret: the page shows the password.
  @$pb.TagNumber(4)
  $core.String get page => $_getSZ(3);
  @$pb.TagNumber(4)
  set page($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasPage() => $_has(3);
  @$pb.TagNumber(4)
  void clearPage() => $_clearField(4);

  /// The same page for the internet; empty when the users may not come from there.
  @$pb.TagNumber(5)
  $core.String get internetPage => $_getSZ(4);
  @$pb.TagNumber(5)
  set internetPage($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasInternetPage() => $_has(4);
  @$pb.TagNumber(5)
  void clearInternetPage() => $_clearField(5);
}

class PanelStatusResponse extends $pb.GeneratedMessage {
  factory PanelStatusResponse({
    $core.Iterable<PanelTraffic>? traffic,
    $core.Iterable<$core.String>? addresses,
    $core.String? pageKey,
    $core.Iterable<$core.String>? publicAddresses,
    $core.bool? ikev2Available,
    $core.String? pageError,
    $core.int? pagePort,
    $core.int? freePagePort,
    $core.String? store,
  }) {
    final result = create();
    if (traffic != null) result.traffic.addAll(traffic);
    if (addresses != null) result.addresses.addAll(addresses);
    if (pageKey != null) result.pageKey = pageKey;
    if (publicAddresses != null) result.publicAddresses.addAll(publicAddresses);
    if (ikev2Available != null) result.ikev2Available = ikev2Available;
    if (pageError != null) result.pageError = pageError;
    if (pagePort != null) result.pagePort = pagePort;
    if (freePagePort != null) result.freePagePort = freePagePort;
    if (store != null) result.store = store;
    return result;
  }

  PanelStatusResponse._();

  factory PanelStatusResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory PanelStatusResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PanelStatusResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..pPM<PanelTraffic>(1, _omitFieldNames ? '' : 'traffic',
        subBuilder: PanelTraffic.create)
    ..pPS(2, _omitFieldNames ? '' : 'addresses')
    ..aOS(3, _omitFieldNames ? '' : 'pageKey')
    ..pPS(4, _omitFieldNames ? '' : 'publicAddresses')
    ..aOB(5, _omitFieldNames ? '' : 'ikev2Available')
    ..aOS(6, _omitFieldNames ? '' : 'pageError')
    ..aI(7, _omitFieldNames ? '' : 'pagePort', fieldType: $pb.PbFieldType.OU3)
    ..aI(8, _omitFieldNames ? '' : 'freePagePort',
        fieldType: $pb.PbFieldType.OU3)
    ..aOS(9, _omitFieldNames ? '' : 'store')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PanelStatusResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PanelStatusResponse copyWith(void Function(PanelStatusResponse) updates) =>
      super.copyWith((message) => updates(message as PanelStatusResponse))
          as PanelStatusResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static PanelStatusResponse create() => PanelStatusResponse._();
  @$core.override
  PanelStatusResponse createEmptyInstance() => create();
  static $pb.PbList<PanelStatusResponse> createRepeated() =>
      $pb.PbList<PanelStatusResponse>();
  @$core.pragma('dart2js:noInline')
  static PanelStatusResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PanelStatusResponse>(create);
  static PanelStatusResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<PanelTraffic> get traffic => $_getList(0);

  /// This device's addresses on its local networks, what a client connects to.
  @$pb.TagNumber(2)
  $pb.PbList<$core.String> get addresses => $_getList(1);

  /// SHA-256 of the public key the share pages are served with, in hex. The app of a user shows it when
  /// it asks to trust the page, and this one shows it to compare.
  @$pb.TagNumber(3)
  $core.String get pageKey => $_getSZ(2);
  @$pb.TagNumber(3)
  set pageKey($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasPageKey() => $_has(2);
  @$pb.TagNumber(3)
  void clearPageKey() => $_clearField(3);

  /// This device's own public addresses: where users can reach it from the internet with no port
  /// forwarding.
  @$pb.TagNumber(4)
  $pb.PbList<$core.String> get publicAddresses => $_getList(3);

  /// This core can open the IKEv2 ports (500 and 4500).
  @$pb.TagNumber(5)
  $core.bool get ikev2Available => $_getBF(4);
  @$pb.TagNumber(5)
  set ikev2Available($core.bool value) => $_setBool(4, value);
  @$pb.TagNumber(5)
  $core.bool hasIkev2Available() => $_has(4);
  @$pb.TagNumber(5)
  void clearIkev2Available() => $_clearField(5);

  /// Why the share pages are not served although the connection runs, such as a port that another program has, with that port
  /// and a free one (0 for none); empty for no problem.
  @$pb.TagNumber(6)
  $core.String get pageError => $_getSZ(5);
  @$pb.TagNumber(6)
  set pageError($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasPageError() => $_has(5);
  @$pb.TagNumber(6)
  void clearPageError() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.int get pagePort => $_getIZ(6);
  @$pb.TagNumber(7)
  set pagePort($core.int value) => $_setUnsignedInt32(6, value);
  @$pb.TagNumber(7)
  $core.bool hasPagePort() => $_has(6);
  @$pb.TagNumber(7)
  void clearPagePort() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.int get freePagePort => $_getIZ(7);
  @$pb.TagNumber(8)
  set freePagePort($core.int value) => $_setUnsignedInt32(7, value);
  @$pb.TagNumber(8)
  $core.bool hasFreePagePort() => $_has(7);
  @$pb.TagNumber(8)
  void clearFreePagePort() => $_clearField(8);

  /// Names the store the traffic was counted in, for PanelMergeTraffic.
  @$pb.TagNumber(9)
  $core.String get store => $_getSZ(8);
  @$pb.TagNumber(9)
  set store($core.String value) => $_setString(8, value);
  @$pb.TagNumber(9)
  $core.bool hasStore() => $_has(8);
  @$pb.TagNumber(9)
  void clearStore() => $_clearField(9);
}

/// The users' traffic as one core's store has it; only id, upload and download of each are set.
class PanelStoreTraffic extends $pb.GeneratedMessage {
  factory PanelStoreTraffic({
    $core.String? store,
    $core.Iterable<PanelTraffic>? traffic,
  }) {
    final result = create();
    if (store != null) result.store = store;
    if (traffic != null) result.traffic.addAll(traffic);
    return result;
  }

  PanelStoreTraffic._();

  factory PanelStoreTraffic.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory PanelStoreTraffic.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'PanelStoreTraffic',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'store')
    ..pPM<PanelTraffic>(2, _omitFieldNames ? '' : 'traffic',
        subBuilder: PanelTraffic.create)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PanelStoreTraffic clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  PanelStoreTraffic copyWith(void Function(PanelStoreTraffic) updates) =>
      super.copyWith((message) => updates(message as PanelStoreTraffic))
          as PanelStoreTraffic;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static PanelStoreTraffic create() => PanelStoreTraffic._();
  @$core.override
  PanelStoreTraffic createEmptyInstance() => create();
  static $pb.PbList<PanelStoreTraffic> createRepeated() =>
      $pb.PbList<PanelStoreTraffic>();
  @$core.pragma('dart2js:noInline')
  static PanelStoreTraffic getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<PanelStoreTraffic>(create);
  static PanelStoreTraffic? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get store => $_getSZ(0);
  @$pb.TagNumber(1)
  set store($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasStore() => $_has(0);
  @$pb.TagNumber(1)
  void clearStore() => $_clearField(1);

  @$pb.TagNumber(2)
  $pb.PbList<PanelTraffic> get traffic => $_getList(1);
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
