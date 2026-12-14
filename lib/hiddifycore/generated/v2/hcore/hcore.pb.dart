//
//  Generated code. Do not modify.
//  source: v2/hcore/hcore.proto
//
// @dart = 2.12

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_final_fields
// ignore_for_file: unnecessary_import, unnecessary_this, unused_import

import 'dart:core' as $core;

import 'package:fixnum/fixnum.dart' as $fixnum;
import 'package:protobuf/protobuf.dart' as $pb;

import '../../google/protobuf/timestamp.pb.dart' as $2;
import '../hcommon/common.pbenum.dart' as $1;
import 'hcore.pbenum.dart';

export 'hcore.pbenum.dart';

class CoreInfoResponse extends $pb.GeneratedMessage {
  factory CoreInfoResponse({
    CoreStates? coreState,
    MessageType? messageType,
    $core.String? message,
  }) {
    final $result = create();
    if (coreState != null) {
      $result.coreState = coreState;
    }
    if (messageType != null) {
      $result.messageType = messageType;
    }
    if (message != null) {
      $result.message = message;
    }
    return $result;
  }
  CoreInfoResponse._() : super();
  factory CoreInfoResponse.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory CoreInfoResponse.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'CoreInfoResponse', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..e<CoreStates>(1, _omitFieldNames ? '' : 'coreState', $pb.PbFieldType.OE, defaultOrMaker: CoreStates.STOPPED, valueOf: CoreStates.valueOf, enumValues: CoreStates.values)
    ..e<MessageType>(2, _omitFieldNames ? '' : 'messageType', $pb.PbFieldType.OE, defaultOrMaker: MessageType.EMPTY, valueOf: MessageType.valueOf, enumValues: MessageType.values)
    ..aOS(3, _omitFieldNames ? '' : 'message')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  CoreInfoResponse clone() => CoreInfoResponse()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  CoreInfoResponse copyWith(void Function(CoreInfoResponse) updates) => super.copyWith((message) => updates(message as CoreInfoResponse)) as CoreInfoResponse;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static CoreInfoResponse create() => CoreInfoResponse._();
  CoreInfoResponse createEmptyInstance() => create();
  static $pb.PbList<CoreInfoResponse> createRepeated() => $pb.PbList<CoreInfoResponse>();
  @$core.pragma('dart2js:noInline')
  static CoreInfoResponse getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<CoreInfoResponse>(create);
  static CoreInfoResponse? _defaultInstance;

  @$pb.TagNumber(1)
  CoreStates get coreState => $_getN(0);
  @$pb.TagNumber(1)
  set coreState(CoreStates v) { setField(1, v); }
  @$pb.TagNumber(1)
  $core.bool hasCoreState() => $_has(0);
  @$pb.TagNumber(1)
  void clearCoreState() => clearField(1);

  @$pb.TagNumber(2)
  MessageType get messageType => $_getN(1);
  @$pb.TagNumber(2)
  set messageType(MessageType v) { setField(2, v); }
  @$pb.TagNumber(2)
  $core.bool hasMessageType() => $_has(1);
  @$pb.TagNumber(2)
  void clearMessageType() => clearField(2);

  @$pb.TagNumber(3)
  $core.String get message => $_getSZ(2);
  @$pb.TagNumber(3)
  set message($core.String v) { $_setString(2, v); }
  @$pb.TagNumber(3)
  $core.bool hasMessage() => $_has(2);
  @$pb.TagNumber(3)
  void clearMessage() => clearField(3);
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
    final $result = create();
    if (configPath != null) {
      $result.configPath = configPath;
    }
    if (configContent != null) {
      $result.configContent = configContent;
    }
    if (disableMemoryLimit != null) {
      $result.disableMemoryLimit = disableMemoryLimit;
    }
    if (delayStart != null) {
      $result.delayStart = delayStart;
    }
    if (enableOldCommandServer != null) {
      $result.enableOldCommandServer = enableOldCommandServer;
    }
    if (enableRawConfig != null) {
      $result.enableRawConfig = enableRawConfig;
    }
    if (configName != null) {
      $result.configName = configName;
    }
    return $result;
  }
  StartRequest._() : super();
  factory StartRequest.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory StartRequest.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'StartRequest', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'configPath')
    ..aOS(2, _omitFieldNames ? '' : 'configContent')
    ..aOB(3, _omitFieldNames ? '' : 'disableMemoryLimit')
    ..aOB(4, _omitFieldNames ? '' : 'delayStart')
    ..aOB(5, _omitFieldNames ? '' : 'enableOldCommandServer')
    ..aOB(6, _omitFieldNames ? '' : 'enableRawConfig')
    ..aOS(7, _omitFieldNames ? '' : 'configName')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  StartRequest clone() => StartRequest()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  StartRequest copyWith(void Function(StartRequest) updates) => super.copyWith((message) => updates(message as StartRequest)) as StartRequest;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static StartRequest create() => StartRequest._();
  StartRequest createEmptyInstance() => create();
  static $pb.PbList<StartRequest> createRepeated() => $pb.PbList<StartRequest>();
  @$core.pragma('dart2js:noInline')
  static StartRequest getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<StartRequest>(create);
  static StartRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get configPath => $_getSZ(0);
  @$pb.TagNumber(1)
  set configPath($core.String v) { $_setString(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasConfigPath() => $_has(0);
  @$pb.TagNumber(1)
  void clearConfigPath() => clearField(1);

  @$pb.TagNumber(2)
  $core.String get configContent => $_getSZ(1);
  @$pb.TagNumber(2)
  set configContent($core.String v) { $_setString(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasConfigContent() => $_has(1);
  @$pb.TagNumber(2)
  void clearConfigContent() => clearField(2);

  @$pb.TagNumber(3)
  $core.bool get disableMemoryLimit => $_getBF(2);
  @$pb.TagNumber(3)
  set disableMemoryLimit($core.bool v) { $_setBool(2, v); }
  @$pb.TagNumber(3)
  $core.bool hasDisableMemoryLimit() => $_has(2);
  @$pb.TagNumber(3)
  void clearDisableMemoryLimit() => clearField(3);

  @$pb.TagNumber(4)
  $core.bool get delayStart => $_getBF(3);
  @$pb.TagNumber(4)
  set delayStart($core.bool v) { $_setBool(3, v); }
  @$pb.TagNumber(4)
  $core.bool hasDelayStart() => $_has(3);
  @$pb.TagNumber(4)
  void clearDelayStart() => clearField(4);

  @$pb.TagNumber(5)
  $core.bool get enableOldCommandServer => $_getBF(4);
  @$pb.TagNumber(5)
  set enableOldCommandServer($core.bool v) { $_setBool(4, v); }
  @$pb.TagNumber(5)
  $core.bool hasEnableOldCommandServer() => $_has(4);
  @$pb.TagNumber(5)
  void clearEnableOldCommandServer() => clearField(5);

  @$pb.TagNumber(6)
  $core.bool get enableRawConfig => $_getBF(5);
  @$pb.TagNumber(6)
  set enableRawConfig($core.bool v) { $_setBool(5, v); }
  @$pb.TagNumber(6)
  $core.bool hasEnableRawConfig() => $_has(5);
  @$pb.TagNumber(6)
  void clearEnableRawConfig() => clearField(6);

  @$pb.TagNumber(7)
  $core.String get configName => $_getSZ(6);
  @$pb.TagNumber(7)
  set configName($core.String v) { $_setString(6, v); }
  @$pb.TagNumber(7)
  $core.bool hasConfigName() => $_has(6);
  @$pb.TagNumber(7)
  void clearConfigName() => clearField(7);
}

class CloseRequest extends $pb.GeneratedMessage {
  factory CloseRequest({
    SetupMode? mode,
  }) {
    final $result = create();
    if (mode != null) {
      $result.mode = mode;
    }
    return $result;
  }
  CloseRequest._() : super();
  factory CloseRequest.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory CloseRequest.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'CloseRequest', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..e<SetupMode>(1, _omitFieldNames ? '' : 'mode', $pb.PbFieldType.OE, defaultOrMaker: SetupMode.OLD, valueOf: SetupMode.valueOf, enumValues: SetupMode.values)
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  CloseRequest clone() => CloseRequest()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  CloseRequest copyWith(void Function(CloseRequest) updates) => super.copyWith((message) => updates(message as CloseRequest)) as CloseRequest;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static CloseRequest create() => CloseRequest._();
  CloseRequest createEmptyInstance() => create();
  static $pb.PbList<CloseRequest> createRepeated() => $pb.PbList<CloseRequest>();
  @$core.pragma('dart2js:noInline')
  static CloseRequest getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<CloseRequest>(create);
  static CloseRequest? _defaultInstance;

  @$pb.TagNumber(1)
  SetupMode get mode => $_getN(0);
  @$pb.TagNumber(1)
  set mode(SetupMode v) { setField(1, v); }
  @$pb.TagNumber(1)
  $core.bool hasMode() => $_has(0);
  @$pb.TagNumber(1)
  void clearMode() => clearField(1);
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
    final $result = create();
    if (basePath != null) {
      $result.basePath = basePath;
    }
    if (workingDir != null) {
      $result.workingDir = workingDir;
    }
    if (tempDir != null) {
      $result.tempDir = tempDir;
    }
    if (flutterStatusPort != null) {
      $result.flutterStatusPort = flutterStatusPort;
    }
    if (listen != null) {
      $result.listen = listen;
    }
    if (secret != null) {
      $result.secret = secret;
    }
    if (debug != null) {
      $result.debug = debug;
    }
    if (mode != null) {
      $result.mode = mode;
    }
    if (fixAndroidStack != null) {
      $result.fixAndroidStack = fixAndroidStack;
    }
    return $result;
  }
  SetupRequest._() : super();
  factory SetupRequest.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory SetupRequest.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'SetupRequest', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'basePath')
    ..aOS(2, _omitFieldNames ? '' : 'workingDir')
    ..aOS(3, _omitFieldNames ? '' : 'tempDir')
    ..aInt64(4, _omitFieldNames ? '' : 'flutterStatusPort')
    ..aOS(5, _omitFieldNames ? '' : 'listen')
    ..aOS(6, _omitFieldNames ? '' : 'secret')
    ..aOB(7, _omitFieldNames ? '' : 'debug')
    ..e<SetupMode>(8, _omitFieldNames ? '' : 'mode', $pb.PbFieldType.OE, defaultOrMaker: SetupMode.OLD, valueOf: SetupMode.valueOf, enumValues: SetupMode.values)
    ..aOB(9, _omitFieldNames ? '' : 'fixAndroidStack')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  SetupRequest clone() => SetupRequest()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  SetupRequest copyWith(void Function(SetupRequest) updates) => super.copyWith((message) => updates(message as SetupRequest)) as SetupRequest;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static SetupRequest create() => SetupRequest._();
  SetupRequest createEmptyInstance() => create();
  static $pb.PbList<SetupRequest> createRepeated() => $pb.PbList<SetupRequest>();
  @$core.pragma('dart2js:noInline')
  static SetupRequest getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SetupRequest>(create);
  static SetupRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get basePath => $_getSZ(0);
  @$pb.TagNumber(1)
  set basePath($core.String v) { $_setString(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasBasePath() => $_has(0);
  @$pb.TagNumber(1)
  void clearBasePath() => clearField(1);

  @$pb.TagNumber(2)
  $core.String get workingDir => $_getSZ(1);
  @$pb.TagNumber(2)
  set workingDir($core.String v) { $_setString(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasWorkingDir() => $_has(1);
  @$pb.TagNumber(2)
  void clearWorkingDir() => clearField(2);

  @$pb.TagNumber(3)
  $core.String get tempDir => $_getSZ(2);
  @$pb.TagNumber(3)
  set tempDir($core.String v) { $_setString(2, v); }
  @$pb.TagNumber(3)
  $core.bool hasTempDir() => $_has(2);
  @$pb.TagNumber(3)
  void clearTempDir() => clearField(3);

  @$pb.TagNumber(4)
  $fixnum.Int64 get flutterStatusPort => $_getI64(3);
  @$pb.TagNumber(4)
  set flutterStatusPort($fixnum.Int64 v) { $_setInt64(3, v); }
  @$pb.TagNumber(4)
  $core.bool hasFlutterStatusPort() => $_has(3);
  @$pb.TagNumber(4)
  void clearFlutterStatusPort() => clearField(4);

  @$pb.TagNumber(5)
  $core.String get listen => $_getSZ(4);
  @$pb.TagNumber(5)
  set listen($core.String v) { $_setString(4, v); }
  @$pb.TagNumber(5)
  $core.bool hasListen() => $_has(4);
  @$pb.TagNumber(5)
  void clearListen() => clearField(5);

  @$pb.TagNumber(6)
  $core.String get secret => $_getSZ(5);
  @$pb.TagNumber(6)
  set secret($core.String v) { $_setString(5, v); }
  @$pb.TagNumber(6)
  $core.bool hasSecret() => $_has(5);
  @$pb.TagNumber(6)
  void clearSecret() => clearField(6);

  @$pb.TagNumber(7)
  $core.bool get debug => $_getBF(6);
  @$pb.TagNumber(7)
  set debug($core.bool v) { $_setBool(6, v); }
  @$pb.TagNumber(7)
  $core.bool hasDebug() => $_has(6);
  @$pb.TagNumber(7)
  void clearDebug() => clearField(7);

  @$pb.TagNumber(8)
  SetupMode get mode => $_getN(7);
  @$pb.TagNumber(8)
  set mode(SetupMode v) { setField(8, v); }
  @$pb.TagNumber(8)
  $core.bool hasMode() => $_has(7);
  @$pb.TagNumber(8)
  void clearMode() => clearField(8);

  @$pb.TagNumber(9)
  $core.bool get fixAndroidStack => $_getBF(8);
  @$pb.TagNumber(9)
  set fixAndroidStack($core.bool v) { $_setBool(8, v); }
  @$pb.TagNumber(9)
  $core.bool hasFixAndroidStack() => $_has(8);
  @$pb.TagNumber(9)
  void clearFixAndroidStack() => clearField(9);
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
    final $result = create();
    if (memory != null) {
      $result.memory = memory;
    }
    if (goroutines != null) {
      $result.goroutines = goroutines;
    }
    if (connectionsIn != null) {
      $result.connectionsIn = connectionsIn;
    }
    if (connectionsOut != null) {
      $result.connectionsOut = connectionsOut;
    }
    if (trafficAvailable != null) {
      $result.trafficAvailable = trafficAvailable;
    }
    if (uplink != null) {
      $result.uplink = uplink;
    }
    if (downlink != null) {
      $result.downlink = downlink;
    }
    if (uplinkTotal != null) {
      $result.uplinkTotal = uplinkTotal;
    }
    if (downlinkTotal != null) {
      $result.downlinkTotal = downlinkTotal;
    }
    if (currentOutbound != null) {
      $result.currentOutbound = currentOutbound;
    }
    if (currentProfile != null) {
      $result.currentProfile = currentProfile;
    }
    return $result;
  }
  SystemInfo._() : super();
  factory SystemInfo.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory SystemInfo.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'SystemInfo', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..aInt64(1, _omitFieldNames ? '' : 'memory')
    ..a<$core.int>(2, _omitFieldNames ? '' : 'goroutines', $pb.PbFieldType.O3)
    ..a<$core.int>(3, _omitFieldNames ? '' : 'connectionsIn', $pb.PbFieldType.O3)
    ..a<$core.int>(4, _omitFieldNames ? '' : 'connectionsOut', $pb.PbFieldType.O3)
    ..aOB(5, _omitFieldNames ? '' : 'trafficAvailable')
    ..aInt64(6, _omitFieldNames ? '' : 'uplink')
    ..aInt64(7, _omitFieldNames ? '' : 'downlink')
    ..aInt64(8, _omitFieldNames ? '' : 'uplinkTotal')
    ..aInt64(9, _omitFieldNames ? '' : 'downlinkTotal')
    ..aOS(10, _omitFieldNames ? '' : 'currentOutbound')
    ..aOS(11, _omitFieldNames ? '' : 'currentProfile')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  SystemInfo clone() => SystemInfo()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  SystemInfo copyWith(void Function(SystemInfo) updates) => super.copyWith((message) => updates(message as SystemInfo)) as SystemInfo;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static SystemInfo create() => SystemInfo._();
  SystemInfo createEmptyInstance() => create();
  static $pb.PbList<SystemInfo> createRepeated() => $pb.PbList<SystemInfo>();
  @$core.pragma('dart2js:noInline')
  static SystemInfo getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SystemInfo>(create);
  static SystemInfo? _defaultInstance;

  @$pb.TagNumber(1)
  $fixnum.Int64 get memory => $_getI64(0);
  @$pb.TagNumber(1)
  set memory($fixnum.Int64 v) { $_setInt64(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasMemory() => $_has(0);
  @$pb.TagNumber(1)
  void clearMemory() => clearField(1);

  @$pb.TagNumber(2)
  $core.int get goroutines => $_getIZ(1);
  @$pb.TagNumber(2)
  set goroutines($core.int v) { $_setSignedInt32(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasGoroutines() => $_has(1);
  @$pb.TagNumber(2)
  void clearGoroutines() => clearField(2);

  @$pb.TagNumber(3)
  $core.int get connectionsIn => $_getIZ(2);
  @$pb.TagNumber(3)
  set connectionsIn($core.int v) { $_setSignedInt32(2, v); }
  @$pb.TagNumber(3)
  $core.bool hasConnectionsIn() => $_has(2);
  @$pb.TagNumber(3)
  void clearConnectionsIn() => clearField(3);

  @$pb.TagNumber(4)
  $core.int get connectionsOut => $_getIZ(3);
  @$pb.TagNumber(4)
  set connectionsOut($core.int v) { $_setSignedInt32(3, v); }
  @$pb.TagNumber(4)
  $core.bool hasConnectionsOut() => $_has(3);
  @$pb.TagNumber(4)
  void clearConnectionsOut() => clearField(4);

  @$pb.TagNumber(5)
  $core.bool get trafficAvailable => $_getBF(4);
  @$pb.TagNumber(5)
  set trafficAvailable($core.bool v) { $_setBool(4, v); }
  @$pb.TagNumber(5)
  $core.bool hasTrafficAvailable() => $_has(4);
  @$pb.TagNumber(5)
  void clearTrafficAvailable() => clearField(5);

  @$pb.TagNumber(6)
  $fixnum.Int64 get uplink => $_getI64(5);
  @$pb.TagNumber(6)
  set uplink($fixnum.Int64 v) { $_setInt64(5, v); }
  @$pb.TagNumber(6)
  $core.bool hasUplink() => $_has(5);
  @$pb.TagNumber(6)
  void clearUplink() => clearField(6);

  @$pb.TagNumber(7)
  $fixnum.Int64 get downlink => $_getI64(6);
  @$pb.TagNumber(7)
  set downlink($fixnum.Int64 v) { $_setInt64(6, v); }
  @$pb.TagNumber(7)
  $core.bool hasDownlink() => $_has(6);
  @$pb.TagNumber(7)
  void clearDownlink() => clearField(7);

  @$pb.TagNumber(8)
  $fixnum.Int64 get uplinkTotal => $_getI64(7);
  @$pb.TagNumber(8)
  set uplinkTotal($fixnum.Int64 v) { $_setInt64(7, v); }
  @$pb.TagNumber(8)
  $core.bool hasUplinkTotal() => $_has(7);
  @$pb.TagNumber(8)
  void clearUplinkTotal() => clearField(8);

  @$pb.TagNumber(9)
  $fixnum.Int64 get downlinkTotal => $_getI64(8);
  @$pb.TagNumber(9)
  set downlinkTotal($fixnum.Int64 v) { $_setInt64(8, v); }
  @$pb.TagNumber(9)
  $core.bool hasDownlinkTotal() => $_has(8);
  @$pb.TagNumber(9)
  void clearDownlinkTotal() => clearField(9);

  @$pb.TagNumber(10)
  $core.String get currentOutbound => $_getSZ(9);
  @$pb.TagNumber(10)
  set currentOutbound($core.String v) { $_setString(9, v); }
  @$pb.TagNumber(10)
  $core.bool hasCurrentOutbound() => $_has(9);
  @$pb.TagNumber(10)
  void clearCurrentOutbound() => clearField(10);

  @$pb.TagNumber(11)
  $core.String get currentProfile => $_getSZ(10);
  @$pb.TagNumber(11)
  set currentProfile($core.String v) { $_setString(10, v); }
  @$pb.TagNumber(11)
  $core.bool hasCurrentProfile() => $_has(10);
  @$pb.TagNumber(11)
  void clearCurrentProfile() => clearField(11);
}

class OutboundInfo extends $pb.GeneratedMessage {
  factory OutboundInfo({
    $core.String? tag,
    $core.String? type,
    $2.Timestamp? urlTestTime,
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
  }) {
    final $result = create();
    if (tag != null) {
      $result.tag = tag;
    }
    if (type != null) {
      $result.type = type;
    }
    if (urlTestTime != null) {
      $result.urlTestTime = urlTestTime;
    }
    if (urlTestDelay != null) {
      $result.urlTestDelay = urlTestDelay;
    }
    if (ipinfo != null) {
      $result.ipinfo = ipinfo;
    }
    if (isSelected != null) {
      $result.isSelected = isSelected;
    }
    if (isGroup != null) {
      $result.isGroup = isGroup;
    }
    if (isSecure != null) {
      $result.isSecure = isSecure;
    }
    if (isVisible != null) {
      $result.isVisible = isVisible;
    }
    if (port != null) {
      $result.port = port;
    }
    if (host != null) {
      $result.host = host;
    }
    if (tagDisplay != null) {
      $result.tagDisplay = tagDisplay;
    }
    if (groupSelectedTag != null) {
      $result.groupSelectedTag = groupSelectedTag;
    }
    if (groupSelectedTagDisplay != null) {
      $result.groupSelectedTagDisplay = groupSelectedTagDisplay;
    }
    if (upload != null) {
      $result.upload = upload;
    }
    if (download != null) {
      $result.download = download;
    }
    if (detour != null) {
      $result.detour = detour;
    }
    if (status != null) {
      $result.status = status;
    }
    if (uploadSpeed != null) {
      $result.uploadSpeed = uploadSpeed;
    }
    if (uploadTesting != null) {
      $result.uploadTesting = uploadTesting;
    }
    if (downloadSpeed != null) {
      $result.downloadSpeed = downloadSpeed;
    }
    if (downloadTesting != null) {
      $result.downloadTesting = downloadTesting;
    }
    if (uploadSpeedCached != null) {
      $result.uploadSpeedCached = uploadSpeedCached;
    }
    if (downloadSpeedCached != null) {
      $result.downloadSpeedCached = downloadSpeedCached;
    }
    if (error != null) {
      $result.error = error;
    }
    if (sortDelay != null) {
      $result.sortDelay = sortDelay;
    }
    if (resting != null) {
      $result.resting = resting;
    }
    if (insecureReason != null) {
      $result.insecureReason = insecureReason;
    }
    if (deepSearchAvailable != null) {
      $result.deepSearchAvailable = deepSearchAvailable;
    }
    if (needsUpgrade != null) {
      $result.needsUpgrade.addAll(needsUpgrade);
    }
    if (lastUse != null) {
      $result.lastUse = lastUse;
    }
    if (serverIpinfo != null) {
      $result.serverIpinfo = serverIpinfo;
    }
    if (uploadQueued != null) {
      $result.uploadQueued = uploadQueued;
    }
    if (downloadQueued != null) {
      $result.downloadQueued = downloadQueued;
    }
    return $result;
  }
  OutboundInfo._() : super();
  factory OutboundInfo.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory OutboundInfo.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'OutboundInfo', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'tag')
    ..aOS(2, _omitFieldNames ? '' : 'type')
    ..aOM<$2.Timestamp>(3, _omitFieldNames ? '' : 'urlTestTime', subBuilder: $2.Timestamp.create)
    ..a<$core.int>(4, _omitFieldNames ? '' : 'urlTestDelay', $pb.PbFieldType.O3)
    ..aOM<IpInfo>(5, _omitFieldNames ? '' : 'ipinfo', subBuilder: IpInfo.create)
    ..aOB(6, _omitFieldNames ? '' : 'isSelected')
    ..aOB(7, _omitFieldNames ? '' : 'isGroup')
    ..aOB(8, _omitFieldNames ? '' : 'isSecure')
    ..aOB(9, _omitFieldNames ? '' : 'isVisible')
    ..a<$core.int>(10, _omitFieldNames ? '' : 'port', $pb.PbFieldType.OU3)
    ..aOS(11, _omitFieldNames ? '' : 'host')
    ..aOS(12, _omitFieldNames ? '' : 'tagDisplay')
    ..aOS(13, _omitFieldNames ? '' : 'groupSelectedTag')
    ..aOS(14, _omitFieldNames ? '' : 'groupSelectedTagDisplay')
    ..aInt64(15, _omitFieldNames ? '' : 'upload')
    ..aInt64(16, _omitFieldNames ? '' : 'download')
    ..aOS(17, _omitFieldNames ? '' : 'detour')
    ..e<Status>(18, _omitFieldNames ? '' : 'status', $pb.PbFieldType.OE, defaultOrMaker: Status.READY, valueOf: Status.valueOf, enumValues: Status.values)
    ..aInt64(19, _omitFieldNames ? '' : 'uploadSpeed')
    ..aOB(20, _omitFieldNames ? '' : 'uploadTesting')
    ..aInt64(21, _omitFieldNames ? '' : 'downloadSpeed')
    ..aOB(22, _omitFieldNames ? '' : 'downloadTesting')
    ..aOB(23, _omitFieldNames ? '' : 'uploadSpeedCached')
    ..aOB(24, _omitFieldNames ? '' : 'downloadSpeedCached')
    ..aOS(25, _omitFieldNames ? '' : 'error')
    ..a<$core.int>(26, _omitFieldNames ? '' : 'sortDelay', $pb.PbFieldType.O3)
    ..aOB(27, _omitFieldNames ? '' : 'resting')
    ..aOS(28, _omitFieldNames ? '' : 'insecureReason')
    ..aOB(29, _omitFieldNames ? '' : 'deepSearchAvailable')
    ..pc<ServerUpgrade>(30, _omitFieldNames ? '' : 'needsUpgrade', $pb.PbFieldType.PM, subBuilder: ServerUpgrade.create)
    ..aInt64(31, _omitFieldNames ? '' : 'lastUse')
    ..aOM<IpInfo>(32, _omitFieldNames ? '' : 'serverIpinfo', subBuilder: IpInfo.create)
    ..aOB(33, _omitFieldNames ? '' : 'uploadQueued')
    ..aOB(34, _omitFieldNames ? '' : 'downloadQueued')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  OutboundInfo clone() => OutboundInfo()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  OutboundInfo copyWith(void Function(OutboundInfo) updates) => super.copyWith((message) => updates(message as OutboundInfo)) as OutboundInfo;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static OutboundInfo create() => OutboundInfo._();
  OutboundInfo createEmptyInstance() => create();
  static $pb.PbList<OutboundInfo> createRepeated() => $pb.PbList<OutboundInfo>();
  @$core.pragma('dart2js:noInline')
  static OutboundInfo getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<OutboundInfo>(create);
  static OutboundInfo? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get tag => $_getSZ(0);
  @$pb.TagNumber(1)
  set tag($core.String v) { $_setString(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasTag() => $_has(0);
  @$pb.TagNumber(1)
  void clearTag() => clearField(1);

  @$pb.TagNumber(2)
  $core.String get type => $_getSZ(1);
  @$pb.TagNumber(2)
  set type($core.String v) { $_setString(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasType() => $_has(1);
  @$pb.TagNumber(2)
  void clearType() => clearField(2);

  @$pb.TagNumber(3)
  $2.Timestamp get urlTestTime => $_getN(2);
  @$pb.TagNumber(3)
  set urlTestTime($2.Timestamp v) { setField(3, v); }
  @$pb.TagNumber(3)
  $core.bool hasUrlTestTime() => $_has(2);
  @$pb.TagNumber(3)
  void clearUrlTestTime() => clearField(3);
  @$pb.TagNumber(3)
  $2.Timestamp ensureUrlTestTime() => $_ensure(2);

  @$pb.TagNumber(4)
  $core.int get urlTestDelay => $_getIZ(3);
  @$pb.TagNumber(4)
  set urlTestDelay($core.int v) { $_setSignedInt32(3, v); }
  @$pb.TagNumber(4)
  $core.bool hasUrlTestDelay() => $_has(3);
  @$pb.TagNumber(4)
  void clearUrlTestDelay() => clearField(4);

  @$pb.TagNumber(5)
  IpInfo get ipinfo => $_getN(4);
  @$pb.TagNumber(5)
  set ipinfo(IpInfo v) { setField(5, v); }
  @$pb.TagNumber(5)
  $core.bool hasIpinfo() => $_has(4);
  @$pb.TagNumber(5)
  void clearIpinfo() => clearField(5);
  @$pb.TagNumber(5)
  IpInfo ensureIpinfo() => $_ensure(4);

  @$pb.TagNumber(6)
  $core.bool get isSelected => $_getBF(5);
  @$pb.TagNumber(6)
  set isSelected($core.bool v) { $_setBool(5, v); }
  @$pb.TagNumber(6)
  $core.bool hasIsSelected() => $_has(5);
  @$pb.TagNumber(6)
  void clearIsSelected() => clearField(6);

  @$pb.TagNumber(7)
  $core.bool get isGroup => $_getBF(6);
  @$pb.TagNumber(7)
  set isGroup($core.bool v) { $_setBool(6, v); }
  @$pb.TagNumber(7)
  $core.bool hasIsGroup() => $_has(6);
  @$pb.TagNumber(7)
  void clearIsGroup() => clearField(7);

  @$pb.TagNumber(8)
  $core.bool get isSecure => $_getBF(7);
  @$pb.TagNumber(8)
  set isSecure($core.bool v) { $_setBool(7, v); }
  @$pb.TagNumber(8)
  $core.bool hasIsSecure() => $_has(7);
  @$pb.TagNumber(8)
  void clearIsSecure() => clearField(8);

  @$pb.TagNumber(9)
  $core.bool get isVisible => $_getBF(8);
  @$pb.TagNumber(9)
  set isVisible($core.bool v) { $_setBool(8, v); }
  @$pb.TagNumber(9)
  $core.bool hasIsVisible() => $_has(8);
  @$pb.TagNumber(9)
  void clearIsVisible() => clearField(9);

  @$pb.TagNumber(10)
  $core.int get port => $_getIZ(9);
  @$pb.TagNumber(10)
  set port($core.int v) { $_setUnsignedInt32(9, v); }
  @$pb.TagNumber(10)
  $core.bool hasPort() => $_has(9);
  @$pb.TagNumber(10)
  void clearPort() => clearField(10);

  @$pb.TagNumber(11)
  $core.String get host => $_getSZ(10);
  @$pb.TagNumber(11)
  set host($core.String v) { $_setString(10, v); }
  @$pb.TagNumber(11)
  $core.bool hasHost() => $_has(10);
  @$pb.TagNumber(11)
  void clearHost() => clearField(11);

  @$pb.TagNumber(12)
  $core.String get tagDisplay => $_getSZ(11);
  @$pb.TagNumber(12)
  set tagDisplay($core.String v) { $_setString(11, v); }
  @$pb.TagNumber(12)
  $core.bool hasTagDisplay() => $_has(11);
  @$pb.TagNumber(12)
  void clearTagDisplay() => clearField(12);

  @$pb.TagNumber(13)
  $core.String get groupSelectedTag => $_getSZ(12);
  @$pb.TagNumber(13)
  set groupSelectedTag($core.String v) { $_setString(12, v); }
  @$pb.TagNumber(13)
  $core.bool hasGroupSelectedTag() => $_has(12);
  @$pb.TagNumber(13)
  void clearGroupSelectedTag() => clearField(13);

  @$pb.TagNumber(14)
  $core.String get groupSelectedTagDisplay => $_getSZ(13);
  @$pb.TagNumber(14)
  set groupSelectedTagDisplay($core.String v) { $_setString(13, v); }
  @$pb.TagNumber(14)
  $core.bool hasGroupSelectedTagDisplay() => $_has(13);
  @$pb.TagNumber(14)
  void clearGroupSelectedTagDisplay() => clearField(14);

  @$pb.TagNumber(15)
  $fixnum.Int64 get upload => $_getI64(14);
  @$pb.TagNumber(15)
  set upload($fixnum.Int64 v) { $_setInt64(14, v); }
  @$pb.TagNumber(15)
  $core.bool hasUpload() => $_has(14);
  @$pb.TagNumber(15)
  void clearUpload() => clearField(15);

  @$pb.TagNumber(16)
  $fixnum.Int64 get download => $_getI64(15);
  @$pb.TagNumber(16)
  set download($fixnum.Int64 v) { $_setInt64(15, v); }
  @$pb.TagNumber(16)
  $core.bool hasDownload() => $_has(15);
  @$pb.TagNumber(16)
  void clearDownload() => clearField(16);

  @$pb.TagNumber(17)
  $core.String get detour => $_getSZ(16);
  @$pb.TagNumber(17)
  set detour($core.String v) { $_setString(16, v); }
  @$pb.TagNumber(17)
  $core.bool hasDetour() => $_has(16);
  @$pb.TagNumber(17)
  void clearDetour() => clearField(17);

  @$pb.TagNumber(18)
  Status get status => $_getN(17);
  @$pb.TagNumber(18)
  set status(Status v) { setField(18, v); }
  @$pb.TagNumber(18)
  $core.bool hasStatus() => $_has(17);
  @$pb.TagNumber(18)
  void clearStatus() => clearField(18);

  @$pb.TagNumber(19)
  $fixnum.Int64 get uploadSpeed => $_getI64(18);
  @$pb.TagNumber(19)
  set uploadSpeed($fixnum.Int64 v) { $_setInt64(18, v); }
  @$pb.TagNumber(19)
  $core.bool hasUploadSpeed() => $_has(18);
  @$pb.TagNumber(19)
  void clearUploadSpeed() => clearField(19);

  @$pb.TagNumber(20)
  $core.bool get uploadTesting => $_getBF(19);
  @$pb.TagNumber(20)
  set uploadTesting($core.bool v) { $_setBool(19, v); }
  @$pb.TagNumber(20)
  $core.bool hasUploadTesting() => $_has(19);
  @$pb.TagNumber(20)
  void clearUploadTesting() => clearField(20);

  @$pb.TagNumber(21)
  $fixnum.Int64 get downloadSpeed => $_getI64(20);
  @$pb.TagNumber(21)
  set downloadSpeed($fixnum.Int64 v) { $_setInt64(20, v); }
  @$pb.TagNumber(21)
  $core.bool hasDownloadSpeed() => $_has(20);
  @$pb.TagNumber(21)
  void clearDownloadSpeed() => clearField(21);

  @$pb.TagNumber(22)
  $core.bool get downloadTesting => $_getBF(21);
  @$pb.TagNumber(22)
  set downloadTesting($core.bool v) { $_setBool(21, v); }
  @$pb.TagNumber(22)
  $core.bool hasDownloadTesting() => $_has(21);
  @$pb.TagNumber(22)
  void clearDownloadTesting() => clearField(22);

  @$pb.TagNumber(23)
  $core.bool get uploadSpeedCached => $_getBF(22);
  @$pb.TagNumber(23)
  set uploadSpeedCached($core.bool v) { $_setBool(22, v); }
  @$pb.TagNumber(23)
  $core.bool hasUploadSpeedCached() => $_has(22);
  @$pb.TagNumber(23)
  void clearUploadSpeedCached() => clearField(23);

  @$pb.TagNumber(24)
  $core.bool get downloadSpeedCached => $_getBF(23);
  @$pb.TagNumber(24)
  set downloadSpeedCached($core.bool v) { $_setBool(23, v); }
  @$pb.TagNumber(24)
  $core.bool hasDownloadSpeedCached() => $_has(23);
  @$pb.TagNumber(24)
  void clearDownloadSpeedCached() => clearField(24);

  @$pb.TagNumber(25)
  $core.String get error => $_getSZ(24);
  @$pb.TagNumber(25)
  set error($core.String v) { $_setString(24, v); }
  @$pb.TagNumber(25)
  $core.bool hasError() => $_has(24);
  @$pb.TagNumber(25)
  void clearError() => clearField(25);

  @$pb.TagNumber(26)
  $core.int get sortDelay => $_getIZ(25);
  @$pb.TagNumber(26)
  set sortDelay($core.int v) { $_setSignedInt32(25, v); }
  @$pb.TagNumber(26)
  $core.bool hasSortDelay() => $_has(25);
  @$pb.TagNumber(26)
  void clearSortDelay() => clearField(26);

  @$pb.TagNumber(27)
  $core.bool get resting => $_getBF(26);
  @$pb.TagNumber(27)
  set resting($core.bool v) { $_setBool(26, v); }
  @$pb.TagNumber(27)
  $core.bool hasResting() => $_has(26);
  @$pb.TagNumber(27)
  void clearResting() => clearField(27);

  @$pb.TagNumber(28)
  $core.String get insecureReason => $_getSZ(27);
  @$pb.TagNumber(28)
  set insecureReason($core.String v) { $_setString(27, v); }
  @$pb.TagNumber(28)
  $core.bool hasInsecureReason() => $_has(27);
  @$pb.TagNumber(28)
  void clearInsecureReason() => clearField(28);

  @$pb.TagNumber(29)
  $core.bool get deepSearchAvailable => $_getBF(28);
  @$pb.TagNumber(29)
  set deepSearchAvailable($core.bool v) { $_setBool(28, v); }
  @$pb.TagNumber(29)
  $core.bool hasDeepSearchAvailable() => $_has(28);
  @$pb.TagNumber(29)
  void clearDeepSearchAvailable() => clearField(29);

  @$pb.TagNumber(30)
  $core.List<ServerUpgrade> get needsUpgrade => $_getList(29);

  @$pb.TagNumber(31)
  $fixnum.Int64 get lastUse => $_getI64(30);
  @$pb.TagNumber(31)
  set lastUse($fixnum.Int64 v) { $_setInt64(30, v); }
  @$pb.TagNumber(31)
  $core.bool hasLastUse() => $_has(30);
  @$pb.TagNumber(31)
  void clearLastUse() => clearField(31);

  @$pb.TagNumber(32)
  IpInfo get serverIpinfo => $_getN(31);
  @$pb.TagNumber(32)
  set serverIpinfo(IpInfo v) { setField(32, v); }
  @$pb.TagNumber(32)
  $core.bool hasServerIpinfo() => $_has(31);
  @$pb.TagNumber(32)
  void clearServerIpinfo() => clearField(32);
  @$pb.TagNumber(32)
  IpInfo ensureServerIpinfo() => $_ensure(31);

  @$pb.TagNumber(33)
  $core.bool get uploadQueued => $_getBF(32);
  @$pb.TagNumber(33)
  set uploadQueued($core.bool v) { $_setBool(32, v); }
  @$pb.TagNumber(33)
  $core.bool hasUploadQueued() => $_has(32);
  @$pb.TagNumber(33)
  void clearUploadQueued() => clearField(33);

  @$pb.TagNumber(34)
  $core.bool get downloadQueued => $_getBF(33);
  @$pb.TagNumber(34)
  set downloadQueued($core.bool v) { $_setBool(33, v); }
  @$pb.TagNumber(34)
  $core.bool hasDownloadQueued() => $_has(33);
  @$pb.TagNumber(34)
  void clearDownloadQueued() => clearField(34);
}

/// ServerUpgrade is a compatibility path (hiddify-sing-box hiddify/sunset) that a proxy takes because
/// its server has not caught up with a client update. The app warns the user from warn_from, and the
/// path is off from remove_at: the server stops working unless it is upgraded.
class ServerUpgrade extends $pb.GeneratedMessage {
  factory ServerUpgrade({
    $core.String? id,
    $2.Timestamp? warnFrom,
    $2.Timestamp? removeAt,
  }) {
    final $result = create();
    if (id != null) {
      $result.id = id;
    }
    if (warnFrom != null) {
      $result.warnFrom = warnFrom;
    }
    if (removeAt != null) {
      $result.removeAt = removeAt;
    }
    return $result;
  }
  ServerUpgrade._() : super();
  factory ServerUpgrade.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory ServerUpgrade.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'ServerUpgrade', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..aOM<$2.Timestamp>(2, _omitFieldNames ? '' : 'warnFrom', subBuilder: $2.Timestamp.create)
    ..aOM<$2.Timestamp>(3, _omitFieldNames ? '' : 'removeAt', subBuilder: $2.Timestamp.create)
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  ServerUpgrade clone() => ServerUpgrade()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  ServerUpgrade copyWith(void Function(ServerUpgrade) updates) => super.copyWith((message) => updates(message as ServerUpgrade)) as ServerUpgrade;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static ServerUpgrade create() => ServerUpgrade._();
  ServerUpgrade createEmptyInstance() => create();
  static $pb.PbList<ServerUpgrade> createRepeated() => $pb.PbList<ServerUpgrade>();
  @$core.pragma('dart2js:noInline')
  static ServerUpgrade getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ServerUpgrade>(create);
  static ServerUpgrade? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String v) { $_setString(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => clearField(1);

  @$pb.TagNumber(2)
  $2.Timestamp get warnFrom => $_getN(1);
  @$pb.TagNumber(2)
  set warnFrom($2.Timestamp v) { setField(2, v); }
  @$pb.TagNumber(2)
  $core.bool hasWarnFrom() => $_has(1);
  @$pb.TagNumber(2)
  void clearWarnFrom() => clearField(2);
  @$pb.TagNumber(2)
  $2.Timestamp ensureWarnFrom() => $_ensure(1);

  @$pb.TagNumber(3)
  $2.Timestamp get removeAt => $_getN(2);
  @$pb.TagNumber(3)
  set removeAt($2.Timestamp v) { setField(3, v); }
  @$pb.TagNumber(3)
  $core.bool hasRemoveAt() => $_has(2);
  @$pb.TagNumber(3)
  void clearRemoveAt() => clearField(3);
  @$pb.TagNumber(3)
  $2.Timestamp ensureRemoveAt() => $_ensure(2);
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
    final $result = create();
    if (ip != null) {
      $result.ip = ip;
    }
    if (countryCode != null) {
      $result.countryCode = countryCode;
    }
    if (region != null) {
      $result.region = region;
    }
    if (city != null) {
      $result.city = city;
    }
    if (asn != null) {
      $result.asn = asn;
    }
    if (org != null) {
      $result.org = org;
    }
    if (latitude != null) {
      $result.latitude = latitude;
    }
    if (longitude != null) {
      $result.longitude = longitude;
    }
    if (postalCode != null) {
      $result.postalCode = postalCode;
    }
    if (fromCache != null) {
      $result.fromCache = fromCache;
    }
    return $result;
  }
  IpInfo._() : super();
  factory IpInfo.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory IpInfo.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'IpInfo', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'ip')
    ..aOS(2, _omitFieldNames ? '' : 'country_code')
    ..aOS(3, _omitFieldNames ? '' : 'region')
    ..aOS(4, _omitFieldNames ? '' : 'city')
    ..a<$core.int>(5, _omitFieldNames ? '' : 'asn', $pb.PbFieldType.O3)
    ..aOS(6, _omitFieldNames ? '' : 'org')
    ..a<$core.double>(7, _omitFieldNames ? '' : 'latitude', $pb.PbFieldType.OD)
    ..a<$core.double>(8, _omitFieldNames ? '' : 'longitude', $pb.PbFieldType.OD)
    ..aOS(9, _omitFieldNames ? '' : 'postal_code')
    ..aOB(10, _omitFieldNames ? '' : 'from_cache')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  IpInfo clone() => IpInfo()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  IpInfo copyWith(void Function(IpInfo) updates) => super.copyWith((message) => updates(message as IpInfo)) as IpInfo;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static IpInfo create() => IpInfo._();
  IpInfo createEmptyInstance() => create();
  static $pb.PbList<IpInfo> createRepeated() => $pb.PbList<IpInfo>();
  @$core.pragma('dart2js:noInline')
  static IpInfo getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<IpInfo>(create);
  static IpInfo? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get ip => $_getSZ(0);
  @$pb.TagNumber(1)
  set ip($core.String v) { $_setString(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasIp() => $_has(0);
  @$pb.TagNumber(1)
  void clearIp() => clearField(1);

  @$pb.TagNumber(2)
  $core.String get countryCode => $_getSZ(1);
  @$pb.TagNumber(2)
  set countryCode($core.String v) { $_setString(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasCountryCode() => $_has(1);
  @$pb.TagNumber(2)
  void clearCountryCode() => clearField(2);

  @$pb.TagNumber(3)
  $core.String get region => $_getSZ(2);
  @$pb.TagNumber(3)
  set region($core.String v) { $_setString(2, v); }
  @$pb.TagNumber(3)
  $core.bool hasRegion() => $_has(2);
  @$pb.TagNumber(3)
  void clearRegion() => clearField(3);

  @$pb.TagNumber(4)
  $core.String get city => $_getSZ(3);
  @$pb.TagNumber(4)
  set city($core.String v) { $_setString(3, v); }
  @$pb.TagNumber(4)
  $core.bool hasCity() => $_has(3);
  @$pb.TagNumber(4)
  void clearCity() => clearField(4);

  @$pb.TagNumber(5)
  $core.int get asn => $_getIZ(4);
  @$pb.TagNumber(5)
  set asn($core.int v) { $_setSignedInt32(4, v); }
  @$pb.TagNumber(5)
  $core.bool hasAsn() => $_has(4);
  @$pb.TagNumber(5)
  void clearAsn() => clearField(5);

  @$pb.TagNumber(6)
  $core.String get org => $_getSZ(5);
  @$pb.TagNumber(6)
  set org($core.String v) { $_setString(5, v); }
  @$pb.TagNumber(6)
  $core.bool hasOrg() => $_has(5);
  @$pb.TagNumber(6)
  void clearOrg() => clearField(6);

  @$pb.TagNumber(7)
  $core.double get latitude => $_getN(6);
  @$pb.TagNumber(7)
  set latitude($core.double v) { $_setDouble(6, v); }
  @$pb.TagNumber(7)
  $core.bool hasLatitude() => $_has(6);
  @$pb.TagNumber(7)
  void clearLatitude() => clearField(7);

  @$pb.TagNumber(8)
  $core.double get longitude => $_getN(7);
  @$pb.TagNumber(8)
  set longitude($core.double v) { $_setDouble(7, v); }
  @$pb.TagNumber(8)
  $core.bool hasLongitude() => $_has(7);
  @$pb.TagNumber(8)
  void clearLongitude() => clearField(8);

  @$pb.TagNumber(9)
  $core.String get postalCode => $_getSZ(8);
  @$pb.TagNumber(9)
  set postalCode($core.String v) { $_setString(8, v); }
  @$pb.TagNumber(9)
  $core.bool hasPostalCode() => $_has(8);
  @$pb.TagNumber(9)
  void clearPostalCode() => clearField(9);

  @$pb.TagNumber(10)
  $core.bool get fromCache => $_getBF(9);
  @$pb.TagNumber(10)
  set fromCache($core.bool v) { $_setBool(9, v); }
  @$pb.TagNumber(10)
  $core.bool hasFromCache() => $_has(9);
  @$pb.TagNumber(10)
  void clearFromCache() => clearField(10);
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
  }) {
    final $result = create();
    if (tag != null) {
      $result.tag = tag;
    }
    if (type != null) {
      $result.type = type;
    }
    if (selected != null) {
      $result.selected = selected;
    }
    if (selectable != null) {
      $result.selectable = selectable;
    }
    if (isExpand != null) {
      $result.isExpand = isExpand;
    }
    if (items != null) {
      $result.items.addAll(items);
    }
    if (keepTopPicking != null) {
      $result.keepTopPicking = keepTopPicking;
    }
    return $result;
  }
  OutboundGroup._() : super();
  factory OutboundGroup.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory OutboundGroup.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'OutboundGroup', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'tag')
    ..aOS(2, _omitFieldNames ? '' : 'type')
    ..aOS(3, _omitFieldNames ? '' : 'selected')
    ..aOB(4, _omitFieldNames ? '' : 'selectable')
    ..aOB(5, _omitFieldNames ? '' : 'IsExpand', protoName: 'Is_expand')
    ..pc<OutboundInfo>(6, _omitFieldNames ? '' : 'items', $pb.PbFieldType.PM, subBuilder: OutboundInfo.create)
    ..aOB(7, _omitFieldNames ? '' : 'keepTopPicking')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  OutboundGroup clone() => OutboundGroup()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  OutboundGroup copyWith(void Function(OutboundGroup) updates) => super.copyWith((message) => updates(message as OutboundGroup)) as OutboundGroup;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static OutboundGroup create() => OutboundGroup._();
  OutboundGroup createEmptyInstance() => create();
  static $pb.PbList<OutboundGroup> createRepeated() => $pb.PbList<OutboundGroup>();
  @$core.pragma('dart2js:noInline')
  static OutboundGroup getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<OutboundGroup>(create);
  static OutboundGroup? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get tag => $_getSZ(0);
  @$pb.TagNumber(1)
  set tag($core.String v) { $_setString(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasTag() => $_has(0);
  @$pb.TagNumber(1)
  void clearTag() => clearField(1);

  @$pb.TagNumber(2)
  $core.String get type => $_getSZ(1);
  @$pb.TagNumber(2)
  set type($core.String v) { $_setString(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasType() => $_has(1);
  @$pb.TagNumber(2)
  void clearType() => clearField(2);

  @$pb.TagNumber(3)
  $core.String get selected => $_getSZ(2);
  @$pb.TagNumber(3)
  set selected($core.String v) { $_setString(2, v); }
  @$pb.TagNumber(3)
  $core.bool hasSelected() => $_has(2);
  @$pb.TagNumber(3)
  void clearSelected() => clearField(3);

  @$pb.TagNumber(4)
  $core.bool get selectable => $_getBF(3);
  @$pb.TagNumber(4)
  set selectable($core.bool v) { $_setBool(3, v); }
  @$pb.TagNumber(4)
  $core.bool hasSelectable() => $_has(3);
  @$pb.TagNumber(4)
  void clearSelectable() => clearField(4);

  @$pb.TagNumber(5)
  $core.bool get isExpand => $_getBF(4);
  @$pb.TagNumber(5)
  set isExpand($core.bool v) { $_setBool(4, v); }
  @$pb.TagNumber(5)
  $core.bool hasIsExpand() => $_has(4);
  @$pb.TagNumber(5)
  void clearIsExpand() => clearField(5);

  @$pb.TagNumber(6)
  $core.List<OutboundInfo> get items => $_getList(5);

  @$pb.TagNumber(7)
  $core.bool get keepTopPicking => $_getBF(6);
  @$pb.TagNumber(7)
  set keepTopPicking($core.bool v) { $_setBool(6, v); }
  @$pb.TagNumber(7)
  $core.bool hasKeepTopPicking() => $_has(6);
  @$pb.TagNumber(7)
  void clearKeepTopPicking() => clearField(7);
}

class OutboundGroupList extends $pb.GeneratedMessage {
  factory OutboundGroupList({
    $core.Iterable<OutboundGroup>? items,
    OutboundInfo? chainHop,
  }) {
    final $result = create();
    if (items != null) {
      $result.items.addAll(items);
    }
    if (chainHop != null) {
      $result.chainHop = chainHop;
    }
    return $result;
  }
  OutboundGroupList._() : super();
  factory OutboundGroupList.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory OutboundGroupList.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'OutboundGroupList', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..pc<OutboundGroup>(1, _omitFieldNames ? '' : 'items', $pb.PbFieldType.PM, subBuilder: OutboundGroup.create)
    ..aOM<OutboundInfo>(2, _omitFieldNames ? '' : 'chainHop', subBuilder: OutboundInfo.create)
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  OutboundGroupList clone() => OutboundGroupList()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  OutboundGroupList copyWith(void Function(OutboundGroupList) updates) => super.copyWith((message) => updates(message as OutboundGroupList)) as OutboundGroupList;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static OutboundGroupList create() => OutboundGroupList._();
  OutboundGroupList createEmptyInstance() => create();
  static $pb.PbList<OutboundGroupList> createRepeated() => $pb.PbList<OutboundGroupList>();
  @$core.pragma('dart2js:noInline')
  static OutboundGroupList getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<OutboundGroupList>(create);
  static OutboundGroupList? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<OutboundGroup> get items => $_getList(0);

  @$pb.TagNumber(2)
  OutboundInfo get chainHop => $_getN(1);
  @$pb.TagNumber(2)
  set chainHop(OutboundInfo v) { setField(2, v); }
  @$pb.TagNumber(2)
  $core.bool hasChainHop() => $_has(1);
  @$pb.TagNumber(2)
  void clearChainHop() => clearField(2);
  @$pb.TagNumber(2)
  OutboundInfo ensureChainHop() => $_ensure(1);
}

class WarpAccount extends $pb.GeneratedMessage {
  factory WarpAccount({
    $core.String? accountId,
    $core.String? accessToken,
  }) {
    final $result = create();
    if (accountId != null) {
      $result.accountId = accountId;
    }
    if (accessToken != null) {
      $result.accessToken = accessToken;
    }
    return $result;
  }
  WarpAccount._() : super();
  factory WarpAccount.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory WarpAccount.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'WarpAccount', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'accountId')
    ..aOS(2, _omitFieldNames ? '' : 'accessToken')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  WarpAccount clone() => WarpAccount()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  WarpAccount copyWith(void Function(WarpAccount) updates) => super.copyWith((message) => updates(message as WarpAccount)) as WarpAccount;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static WarpAccount create() => WarpAccount._();
  WarpAccount createEmptyInstance() => create();
  static $pb.PbList<WarpAccount> createRepeated() => $pb.PbList<WarpAccount>();
  @$core.pragma('dart2js:noInline')
  static WarpAccount getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<WarpAccount>(create);
  static WarpAccount? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get accountId => $_getSZ(0);
  @$pb.TagNumber(1)
  set accountId($core.String v) { $_setString(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasAccountId() => $_has(0);
  @$pb.TagNumber(1)
  void clearAccountId() => clearField(1);

  @$pb.TagNumber(2)
  $core.String get accessToken => $_getSZ(1);
  @$pb.TagNumber(2)
  set accessToken($core.String v) { $_setString(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasAccessToken() => $_has(1);
  @$pb.TagNumber(2)
  void clearAccessToken() => clearField(2);
}

class WarpWireguardConfig extends $pb.GeneratedMessage {
  factory WarpWireguardConfig({
    $core.String? privateKey,
    $core.String? localAddressIpv4,
    $core.String? localAddressIpv6,
    $core.String? peerPublicKey,
    $core.String? clientId,
  }) {
    final $result = create();
    if (privateKey != null) {
      $result.privateKey = privateKey;
    }
    if (localAddressIpv4 != null) {
      $result.localAddressIpv4 = localAddressIpv4;
    }
    if (localAddressIpv6 != null) {
      $result.localAddressIpv6 = localAddressIpv6;
    }
    if (peerPublicKey != null) {
      $result.peerPublicKey = peerPublicKey;
    }
    if (clientId != null) {
      $result.clientId = clientId;
    }
    return $result;
  }
  WarpWireguardConfig._() : super();
  factory WarpWireguardConfig.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory WarpWireguardConfig.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'WarpWireguardConfig', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'private-key', protoName: 'private_key')
    ..aOS(2, _omitFieldNames ? '' : 'local-address-ipv4', protoName: 'local_address_ipv4')
    ..aOS(3, _omitFieldNames ? '' : 'local-address-ipv6', protoName: 'local_address_ipv6')
    ..aOS(4, _omitFieldNames ? '' : 'peer-public-key', protoName: 'peer_public_key')
    ..aOS(5, _omitFieldNames ? '' : 'client-id', protoName: 'client_id')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  WarpWireguardConfig clone() => WarpWireguardConfig()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  WarpWireguardConfig copyWith(void Function(WarpWireguardConfig) updates) => super.copyWith((message) => updates(message as WarpWireguardConfig)) as WarpWireguardConfig;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static WarpWireguardConfig create() => WarpWireguardConfig._();
  WarpWireguardConfig createEmptyInstance() => create();
  static $pb.PbList<WarpWireguardConfig> createRepeated() => $pb.PbList<WarpWireguardConfig>();
  @$core.pragma('dart2js:noInline')
  static WarpWireguardConfig getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<WarpWireguardConfig>(create);
  static WarpWireguardConfig? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get privateKey => $_getSZ(0);
  @$pb.TagNumber(1)
  set privateKey($core.String v) { $_setString(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasPrivateKey() => $_has(0);
  @$pb.TagNumber(1)
  void clearPrivateKey() => clearField(1);

  @$pb.TagNumber(2)
  $core.String get localAddressIpv4 => $_getSZ(1);
  @$pb.TagNumber(2)
  set localAddressIpv4($core.String v) { $_setString(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasLocalAddressIpv4() => $_has(1);
  @$pb.TagNumber(2)
  void clearLocalAddressIpv4() => clearField(2);

  @$pb.TagNumber(3)
  $core.String get localAddressIpv6 => $_getSZ(2);
  @$pb.TagNumber(3)
  set localAddressIpv6($core.String v) { $_setString(2, v); }
  @$pb.TagNumber(3)
  $core.bool hasLocalAddressIpv6() => $_has(2);
  @$pb.TagNumber(3)
  void clearLocalAddressIpv6() => clearField(3);

  @$pb.TagNumber(4)
  $core.String get peerPublicKey => $_getSZ(3);
  @$pb.TagNumber(4)
  set peerPublicKey($core.String v) { $_setString(3, v); }
  @$pb.TagNumber(4)
  $core.bool hasPeerPublicKey() => $_has(3);
  @$pb.TagNumber(4)
  void clearPeerPublicKey() => clearField(4);

  @$pb.TagNumber(5)
  $core.String get clientId => $_getSZ(4);
  @$pb.TagNumber(5)
  set clientId($core.String v) { $_setString(4, v); }
  @$pb.TagNumber(5)
  $core.bool hasClientId() => $_has(4);
  @$pb.TagNumber(5)
  void clearClientId() => clearField(5);
}

class WarpGenerationResponse extends $pb.GeneratedMessage {
  factory WarpGenerationResponse({
    WarpAccount? account,
    $core.String? log,
    WarpWireguardConfig? config,
  }) {
    final $result = create();
    if (account != null) {
      $result.account = account;
    }
    if (log != null) {
      $result.log = log;
    }
    if (config != null) {
      $result.config = config;
    }
    return $result;
  }
  WarpGenerationResponse._() : super();
  factory WarpGenerationResponse.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory WarpGenerationResponse.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'WarpGenerationResponse', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..aOM<WarpAccount>(1, _omitFieldNames ? '' : 'account', subBuilder: WarpAccount.create)
    ..aOS(2, _omitFieldNames ? '' : 'log')
    ..aOM<WarpWireguardConfig>(3, _omitFieldNames ? '' : 'config', subBuilder: WarpWireguardConfig.create)
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  WarpGenerationResponse clone() => WarpGenerationResponse()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  WarpGenerationResponse copyWith(void Function(WarpGenerationResponse) updates) => super.copyWith((message) => updates(message as WarpGenerationResponse)) as WarpGenerationResponse;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static WarpGenerationResponse create() => WarpGenerationResponse._();
  WarpGenerationResponse createEmptyInstance() => create();
  static $pb.PbList<WarpGenerationResponse> createRepeated() => $pb.PbList<WarpGenerationResponse>();
  @$core.pragma('dart2js:noInline')
  static WarpGenerationResponse getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<WarpGenerationResponse>(create);
  static WarpGenerationResponse? _defaultInstance;

  @$pb.TagNumber(1)
  WarpAccount get account => $_getN(0);
  @$pb.TagNumber(1)
  set account(WarpAccount v) { setField(1, v); }
  @$pb.TagNumber(1)
  $core.bool hasAccount() => $_has(0);
  @$pb.TagNumber(1)
  void clearAccount() => clearField(1);
  @$pb.TagNumber(1)
  WarpAccount ensureAccount() => $_ensure(0);

  @$pb.TagNumber(2)
  $core.String get log => $_getSZ(1);
  @$pb.TagNumber(2)
  set log($core.String v) { $_setString(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasLog() => $_has(1);
  @$pb.TagNumber(2)
  void clearLog() => clearField(2);

  @$pb.TagNumber(3)
  WarpWireguardConfig get config => $_getN(2);
  @$pb.TagNumber(3)
  set config(WarpWireguardConfig v) { setField(3, v); }
  @$pb.TagNumber(3)
  $core.bool hasConfig() => $_has(2);
  @$pb.TagNumber(3)
  void clearConfig() => clearField(3);
  @$pb.TagNumber(3)
  WarpWireguardConfig ensureConfig() => $_ensure(2);
}

class SystemProxyStatus extends $pb.GeneratedMessage {
  factory SystemProxyStatus({
    $core.bool? available,
    $core.bool? enabled,
  }) {
    final $result = create();
    if (available != null) {
      $result.available = available;
    }
    if (enabled != null) {
      $result.enabled = enabled;
    }
    return $result;
  }
  SystemProxyStatus._() : super();
  factory SystemProxyStatus.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory SystemProxyStatus.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'SystemProxyStatus', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..aOB(1, _omitFieldNames ? '' : 'available')
    ..aOB(2, _omitFieldNames ? '' : 'enabled')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  SystemProxyStatus clone() => SystemProxyStatus()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  SystemProxyStatus copyWith(void Function(SystemProxyStatus) updates) => super.copyWith((message) => updates(message as SystemProxyStatus)) as SystemProxyStatus;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static SystemProxyStatus create() => SystemProxyStatus._();
  SystemProxyStatus createEmptyInstance() => create();
  static $pb.PbList<SystemProxyStatus> createRepeated() => $pb.PbList<SystemProxyStatus>();
  @$core.pragma('dart2js:noInline')
  static SystemProxyStatus getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SystemProxyStatus>(create);
  static SystemProxyStatus? _defaultInstance;

  @$pb.TagNumber(1)
  $core.bool get available => $_getBF(0);
  @$pb.TagNumber(1)
  set available($core.bool v) { $_setBool(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasAvailable() => $_has(0);
  @$pb.TagNumber(1)
  void clearAvailable() => clearField(1);

  @$pb.TagNumber(2)
  $core.bool get enabled => $_getBF(1);
  @$pb.TagNumber(2)
  set enabled($core.bool v) { $_setBool(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasEnabled() => $_has(1);
  @$pb.TagNumber(2)
  void clearEnabled() => clearField(2);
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
    final $result = create();
    if (content != null) {
      $result.content = content;
    }
    if (configPath != null) {
      $result.configPath = configPath;
    }
    if (tempPath != null) {
      $result.tempPath = tempPath;
    }
    if (debug != null) {
      $result.debug = debug;
    }
    if (hwid != null) {
      $result.hwid = hwid;
    }
    if (password != null) {
      $result.password = password;
    }
    if (unlock != null) {
      $result.unlock = unlock;
    }
    return $result;
  }
  ParseRequest._() : super();
  factory ParseRequest.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory ParseRequest.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'ParseRequest', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'content')
    ..aOS(2, _omitFieldNames ? '' : 'configPath')
    ..aOS(3, _omitFieldNames ? '' : 'tempPath')
    ..aOB(4, _omitFieldNames ? '' : 'debug')
    ..aOS(5, _omitFieldNames ? '' : 'hwid')
    ..aOS(6, _omitFieldNames ? '' : 'password')
    ..aOB(7, _omitFieldNames ? '' : 'unlock')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  ParseRequest clone() => ParseRequest()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  ParseRequest copyWith(void Function(ParseRequest) updates) => super.copyWith((message) => updates(message as ParseRequest)) as ParseRequest;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static ParseRequest create() => ParseRequest._();
  ParseRequest createEmptyInstance() => create();
  static $pb.PbList<ParseRequest> createRepeated() => $pb.PbList<ParseRequest>();
  @$core.pragma('dart2js:noInline')
  static ParseRequest getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ParseRequest>(create);
  static ParseRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get content => $_getSZ(0);
  @$pb.TagNumber(1)
  set content($core.String v) { $_setString(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasContent() => $_has(0);
  @$pb.TagNumber(1)
  void clearContent() => clearField(1);

  @$pb.TagNumber(2)
  $core.String get configPath => $_getSZ(1);
  @$pb.TagNumber(2)
  set configPath($core.String v) { $_setString(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasConfigPath() => $_has(1);
  @$pb.TagNumber(2)
  void clearConfigPath() => clearField(2);

  @$pb.TagNumber(3)
  $core.String get tempPath => $_getSZ(2);
  @$pb.TagNumber(3)
  set tempPath($core.String v) { $_setString(2, v); }
  @$pb.TagNumber(3)
  $core.bool hasTempPath() => $_has(2);
  @$pb.TagNumber(3)
  void clearTempPath() => clearField(3);

  @$pb.TagNumber(4)
  $core.bool get debug => $_getBF(3);
  @$pb.TagNumber(4)
  set debug($core.bool v) { $_setBool(3, v); }
  @$pb.TagNumber(4)
  $core.bool hasDebug() => $_has(3);
  @$pb.TagNumber(4)
  void clearDebug() => clearField(4);

  /// This device's HWID: an encodify text locked for this device opens with it.
  @$pb.TagNumber(5)
  $core.String get hwid => $_getSZ(4);
  @$pb.TagNumber(5)
  set hwid($core.String v) { $_setString(4, v); }
  @$pb.TagNumber(5)
  $core.bool hasHwid() => $_has(4);
  @$pb.TagNumber(5)
  void clearHwid() => clearField(5);

  /// A password for an encodify text locked with one; with unlock, the decryption password of an
  /// encrypted config.
  @$pb.TagNumber(6)
  $core.String get password => $_getSZ(5);
  @$pb.TagNumber(6)
  set password($core.String v) { $_setString(5, v); }
  @$pb.TagNumber(6)
  $core.bool hasPassword() => $_has(5);
  @$pb.TagNumber(6)
  void clearPassword() => clearField(6);

  /// Turn an encrypted config into a plain one: it opens only with its decryption password.
  @$pb.TagNumber(7)
  $core.bool get unlock => $_getBF(6);
  @$pb.TagNumber(7)
  set unlock($core.bool v) { $_setBool(6, v); }
  @$pb.TagNumber(7)
  $core.bool hasUnlock() => $_has(6);
  @$pb.TagNumber(7)
  void clearUnlock() => clearField(7);
}

class ParseResponse extends $pb.GeneratedMessage {
  factory ParseResponse({
    $1.ResponseCode? responseCode,
    $core.String? content,
    $core.String? message,
    Protection? protection,
    $core.bool? hasPassword,
    $core.bool? needPassword,
  }) {
    final $result = create();
    if (responseCode != null) {
      $result.responseCode = responseCode;
    }
    if (content != null) {
      $result.content = content;
    }
    if (message != null) {
      $result.message = message;
    }
    if (protection != null) {
      $result.protection = protection;
    }
    if (hasPassword != null) {
      $result.hasPassword = hasPassword;
    }
    if (needPassword != null) {
      $result.needPassword = needPassword;
    }
    return $result;
  }
  ParseResponse._() : super();
  factory ParseResponse.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory ParseResponse.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'ParseResponse', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..e<$1.ResponseCode>(1, _omitFieldNames ? '' : 'responseCode', $pb.PbFieldType.OE, defaultOrMaker: $1.ResponseCode.OK, valueOf: $1.ResponseCode.valueOf, enumValues: $1.ResponseCode.values)
    ..aOS(2, _omitFieldNames ? '' : 'content')
    ..aOS(3, _omitFieldNames ? '' : 'message')
    ..e<Protection>(4, _omitFieldNames ? '' : 'protection', $pb.PbFieldType.OE, defaultOrMaker: Protection.PROTECTION_NONE, valueOf: Protection.valueOf, enumValues: Protection.values)
    ..aOB(5, _omitFieldNames ? '' : 'hasPassword')
    ..aOB(6, _omitFieldNames ? '' : 'needPassword')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  ParseResponse clone() => ParseResponse()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  ParseResponse copyWith(void Function(ParseResponse) updates) => super.copyWith((message) => updates(message as ParseResponse)) as ParseResponse;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static ParseResponse create() => ParseResponse._();
  ParseResponse createEmptyInstance() => create();
  static $pb.PbList<ParseResponse> createRepeated() => $pb.PbList<ParseResponse>();
  @$core.pragma('dart2js:noInline')
  static ParseResponse getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ParseResponse>(create);
  static ParseResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $1.ResponseCode get responseCode => $_getN(0);
  @$pb.TagNumber(1)
  set responseCode($1.ResponseCode v) { setField(1, v); }
  @$pb.TagNumber(1)
  $core.bool hasResponseCode() => $_has(0);
  @$pb.TagNumber(1)
  void clearResponseCode() => clearField(1);

  /// the stored config; empty for PROTECTION_FULL
  @$pb.TagNumber(2)
  $core.String get content => $_getSZ(1);
  @$pb.TagNumber(2)
  set content($core.String v) { $_setString(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasContent() => $_has(1);
  @$pb.TagNumber(2)
  void clearContent() => clearField(2);

  @$pb.TagNumber(3)
  $core.String get message => $_getSZ(2);
  @$pb.TagNumber(3)
  set message($core.String v) { $_setString(2, v); }
  @$pb.TagNumber(3)
  $core.bool hasMessage() => $_has(2);
  @$pb.TagNumber(3)
  void clearMessage() => clearField(3);

  @$pb.TagNumber(4)
  Protection get protection => $_getN(3);
  @$pb.TagNumber(4)
  set protection(Protection v) { setField(4, v); }
  @$pb.TagNumber(4)
  $core.bool hasProtection() => $_has(3);
  @$pb.TagNumber(4)
  void clearProtection() => clearField(4);

  /// the config has a decryption password, so it can be unlocked
  @$pb.TagNumber(5)
  $core.bool get hasPassword => $_getBF(4);
  @$pb.TagNumber(5)
  set hasPassword($core.bool v) { $_setBool(4, v); }
  @$pb.TagNumber(5)
  $core.bool hasHasPassword() => $_has(4);
  @$pb.TagNumber(5)
  void clearHasPassword() => clearField(5);

  /// the content is locked (an encodify password, or a wrong decryption password for unlock)
  @$pb.TagNumber(6)
  $core.bool get needPassword => $_getBF(5);
  @$pb.TagNumber(6)
  set needPassword($core.bool v) { $_setBool(5, v); }
  @$pb.TagNumber(6)
  $core.bool hasNeedPassword() => $_has(5);
  @$pb.TagNumber(6)
  void clearNeedPassword() => clearField(6);
}

class EncodifyEncodeRequest extends $pb.GeneratedMessage {
  factory EncodifyEncodeRequest({
    $core.List<$core.int>? content,
    $core.String? method,
    $core.String? lang,
    $core.String? secret,
    $core.String? carrier,
  }) {
    final $result = create();
    if (content != null) {
      $result.content = content;
    }
    if (method != null) {
      $result.method = method;
    }
    if (lang != null) {
      $result.lang = lang;
    }
    if (secret != null) {
      $result.secret = secret;
    }
    if (carrier != null) {
      $result.carrier = carrier;
    }
    return $result;
  }
  EncodifyEncodeRequest._() : super();
  factory EncodifyEncodeRequest.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory EncodifyEncodeRequest.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'EncodifyEncodeRequest', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..a<$core.List<$core.int>>(1, _omitFieldNames ? '' : 'content', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'method')
    ..aOS(3, _omitFieldNames ? '' : 'lang')
    ..aOS(4, _omitFieldNames ? '' : 'secret')
    ..aOS(5, _omitFieldNames ? '' : 'carrier')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  EncodifyEncodeRequest clone() => EncodifyEncodeRequest()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  EncodifyEncodeRequest copyWith(void Function(EncodifyEncodeRequest) updates) => super.copyWith((message) => updates(message as EncodifyEncodeRequest)) as EncodifyEncodeRequest;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static EncodifyEncodeRequest create() => EncodifyEncodeRequest._();
  EncodifyEncodeRequest createEmptyInstance() => create();
  static $pb.PbList<EncodifyEncodeRequest> createRepeated() => $pb.PbList<EncodifyEncodeRequest>();
  @$core.pragma('dart2js:noInline')
  static EncodifyEncodeRequest getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<EncodifyEncodeRequest>(create);
  static EncodifyEncodeRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get content => $_getN(0);
  @$pb.TagNumber(1)
  set content($core.List<$core.int> v) { $_setBytes(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasContent() => $_has(0);
  @$pb.TagNumber(1)
  void clearContent() => clearField(1);

  /// letters, mini, compact, sentence, stealth or zwc; empty = letters
  @$pb.TagNumber(2)
  $core.String get method => $_getSZ(1);
  @$pb.TagNumber(2)
  set method($core.String v) { $_setString(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasMethod() => $_has(1);
  @$pb.TagNumber(2)
  void clearMethod() => clearField(2);

  /// fa or en; empty = fa
  @$pb.TagNumber(3)
  $core.String get lang => $_getSZ(2);
  @$pb.TagNumber(3)
  set lang($core.String v) { $_setString(2, v); }
  @$pb.TagNumber(3)
  $core.bool hasLang() => $_has(2);
  @$pb.TagNumber(3)
  void clearLang() => clearField(3);

  /// a light password, or the recipient's HWID; empty = no lock
  @$pb.TagNumber(4)
  $core.String get secret => $_getSZ(3);
  @$pb.TagNumber(4)
  set secret($core.String v) { $_setString(3, v); }
  @$pb.TagNumber(4)
  $core.bool hasSecret() => $_has(3);
  @$pb.TagNumber(4)
  void clearSecret() => clearField(4);

  /// cover text for stealth and zwc
  @$pb.TagNumber(5)
  $core.String get carrier => $_getSZ(4);
  @$pb.TagNumber(5)
  set carrier($core.String v) { $_setString(4, v); }
  @$pb.TagNumber(5)
  $core.bool hasCarrier() => $_has(4);
  @$pb.TagNumber(5)
  void clearCarrier() => clearField(5);
}

class EncodifyEncodeResponse extends $pb.GeneratedMessage {
  factory EncodifyEncodeResponse({
    $core.String? text,
    $core.String? error,
  }) {
    final $result = create();
    if (text != null) {
      $result.text = text;
    }
    if (error != null) {
      $result.error = error;
    }
    return $result;
  }
  EncodifyEncodeResponse._() : super();
  factory EncodifyEncodeResponse.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory EncodifyEncodeResponse.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'EncodifyEncodeResponse', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'text')
    ..aOS(2, _omitFieldNames ? '' : 'error')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  EncodifyEncodeResponse clone() => EncodifyEncodeResponse()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  EncodifyEncodeResponse copyWith(void Function(EncodifyEncodeResponse) updates) => super.copyWith((message) => updates(message as EncodifyEncodeResponse)) as EncodifyEncodeResponse;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static EncodifyEncodeResponse create() => EncodifyEncodeResponse._();
  EncodifyEncodeResponse createEmptyInstance() => create();
  static $pb.PbList<EncodifyEncodeResponse> createRepeated() => $pb.PbList<EncodifyEncodeResponse>();
  @$core.pragma('dart2js:noInline')
  static EncodifyEncodeResponse getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<EncodifyEncodeResponse>(create);
  static EncodifyEncodeResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get text => $_getSZ(0);
  @$pb.TagNumber(1)
  set text($core.String v) { $_setString(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasText() => $_has(0);
  @$pb.TagNumber(1)
  void clearText() => clearField(1);

  @$pb.TagNumber(2)
  $core.String get error => $_getSZ(1);
  @$pb.TagNumber(2)
  set error($core.String v) { $_setString(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasError() => $_has(1);
  @$pb.TagNumber(2)
  void clearError() => clearField(2);
}

class EncodifyDecodeRequest extends $pb.GeneratedMessage {
  factory EncodifyDecodeRequest({
    $core.String? text,
    $core.Iterable<$core.String>? secrets,
  }) {
    final $result = create();
    if (text != null) {
      $result.text = text;
    }
    if (secrets != null) {
      $result.secrets.addAll(secrets);
    }
    return $result;
  }
  EncodifyDecodeRequest._() : super();
  factory EncodifyDecodeRequest.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory EncodifyDecodeRequest.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'EncodifyDecodeRequest', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'text')
    ..pPS(2, _omitFieldNames ? '' : 'secrets')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  EncodifyDecodeRequest clone() => EncodifyDecodeRequest()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  EncodifyDecodeRequest copyWith(void Function(EncodifyDecodeRequest) updates) => super.copyWith((message) => updates(message as EncodifyDecodeRequest)) as EncodifyDecodeRequest;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static EncodifyDecodeRequest create() => EncodifyDecodeRequest._();
  EncodifyDecodeRequest createEmptyInstance() => create();
  static $pb.PbList<EncodifyDecodeRequest> createRepeated() => $pb.PbList<EncodifyDecodeRequest>();
  @$core.pragma('dart2js:noInline')
  static EncodifyDecodeRequest getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<EncodifyDecodeRequest>(create);
  static EncodifyDecodeRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get text => $_getSZ(0);
  @$pb.TagNumber(1)
  set text($core.String v) { $_setString(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasText() => $_has(0);
  @$pb.TagNumber(1)
  void clearText() => clearField(1);

  /// tried in order on a locked text, for example the HWID, then a password
  @$pb.TagNumber(2)
  $core.List<$core.String> get secrets => $_getList(1);
}

class EncodifyDecodeResponse extends $pb.GeneratedMessage {
  factory EncodifyDecodeResponse({
    EncodifyStatus? status,
    $core.List<$core.int>? content,
    $core.String? method,
    $core.String? lang,
    $core.bool? locked,
  }) {
    final $result = create();
    if (status != null) {
      $result.status = status;
    }
    if (content != null) {
      $result.content = content;
    }
    if (method != null) {
      $result.method = method;
    }
    if (lang != null) {
      $result.lang = lang;
    }
    if (locked != null) {
      $result.locked = locked;
    }
    return $result;
  }
  EncodifyDecodeResponse._() : super();
  factory EncodifyDecodeResponse.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory EncodifyDecodeResponse.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'EncodifyDecodeResponse', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..e<EncodifyStatus>(1, _omitFieldNames ? '' : 'status', $pb.PbFieldType.OE, defaultOrMaker: EncodifyStatus.ENCODIFY_NOT_ENCODED, valueOf: EncodifyStatus.valueOf, enumValues: EncodifyStatus.values)
    ..a<$core.List<$core.int>>(2, _omitFieldNames ? '' : 'content', $pb.PbFieldType.OY)
    ..aOS(3, _omitFieldNames ? '' : 'method')
    ..aOS(4, _omitFieldNames ? '' : 'lang')
    ..aOB(5, _omitFieldNames ? '' : 'locked')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  EncodifyDecodeResponse clone() => EncodifyDecodeResponse()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  EncodifyDecodeResponse copyWith(void Function(EncodifyDecodeResponse) updates) => super.copyWith((message) => updates(message as EncodifyDecodeResponse)) as EncodifyDecodeResponse;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static EncodifyDecodeResponse create() => EncodifyDecodeResponse._();
  EncodifyDecodeResponse createEmptyInstance() => create();
  static $pb.PbList<EncodifyDecodeResponse> createRepeated() => $pb.PbList<EncodifyDecodeResponse>();
  @$core.pragma('dart2js:noInline')
  static EncodifyDecodeResponse getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<EncodifyDecodeResponse>(create);
  static EncodifyDecodeResponse? _defaultInstance;

  @$pb.TagNumber(1)
  EncodifyStatus get status => $_getN(0);
  @$pb.TagNumber(1)
  set status(EncodifyStatus v) { setField(1, v); }
  @$pb.TagNumber(1)
  $core.bool hasStatus() => $_has(0);
  @$pb.TagNumber(1)
  void clearStatus() => clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get content => $_getN(1);
  @$pb.TagNumber(2)
  set content($core.List<$core.int> v) { $_setBytes(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasContent() => $_has(1);
  @$pb.TagNumber(2)
  void clearContent() => clearField(2);

  @$pb.TagNumber(3)
  $core.String get method => $_getSZ(2);
  @$pb.TagNumber(3)
  set method($core.String v) { $_setString(2, v); }
  @$pb.TagNumber(3)
  $core.bool hasMethod() => $_has(2);
  @$pb.TagNumber(3)
  void clearMethod() => clearField(3);

  @$pb.TagNumber(4)
  $core.String get lang => $_getSZ(3);
  @$pb.TagNumber(4)
  set lang($core.String v) { $_setString(3, v); }
  @$pb.TagNumber(4)
  $core.bool hasLang() => $_has(3);
  @$pb.TagNumber(4)
  void clearLang() => clearField(4);

  @$pb.TagNumber(5)
  $core.bool get locked => $_getBF(4);
  @$pb.TagNumber(5)
  set locked($core.bool v) { $_setBool(4, v); }
  @$pb.TagNumber(5)
  $core.bool hasLocked() => $_has(4);
  @$pb.TagNumber(5)
  void clearLocked() => clearField(5);
}

class ConfigEncryptRequest extends $pb.GeneratedMessage {
  factory ConfigEncryptRequest({
    $core.List<$core.int>? content,
    $core.String? mode,
    $core.String? password,
    $core.String? publicKey,
  }) {
    final $result = create();
    if (content != null) {
      $result.content = content;
    }
    if (mode != null) {
      $result.mode = mode;
    }
    if (password != null) {
      $result.password = password;
    }
    if (publicKey != null) {
      $result.publicKey = publicKey;
    }
    return $result;
  }
  ConfigEncryptRequest._() : super();
  factory ConfigEncryptRequest.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory ConfigEncryptRequest.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'ConfigEncryptRequest', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..a<$core.List<$core.int>>(1, _omitFieldNames ? '' : 'content', $pb.PbFieldType.OY)
    ..aOS(2, _omitFieldNames ? '' : 'mode')
    ..aOS(3, _omitFieldNames ? '' : 'password')
    ..aOS(4, _omitFieldNames ? '' : 'publicKey')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  ConfigEncryptRequest clone() => ConfigEncryptRequest()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  ConfigEncryptRequest copyWith(void Function(ConfigEncryptRequest) updates) => super.copyWith((message) => updates(message as ConfigEncryptRequest)) as ConfigEncryptRequest;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static ConfigEncryptRequest create() => ConfigEncryptRequest._();
  ConfigEncryptRequest createEmptyInstance() => create();
  static $pb.PbList<ConfigEncryptRequest> createRepeated() => $pb.PbList<ConfigEncryptRequest>();
  @$core.pragma('dart2js:noInline')
  static ConfigEncryptRequest getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ConfigEncryptRequest>(create);
  static ConfigEncryptRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get content => $_getN(0);
  @$pb.TagNumber(1)
  set content($core.List<$core.int> v) { $_setBytes(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasContent() => $_has(0);
  @$pb.TagNumber(1)
  void clearContent() => clearField(1);

  /// fields (sensitive values of a sing-box JSON config) or full
  @$pb.TagNumber(2)
  $core.String get mode => $_getSZ(1);
  @$pb.TagNumber(2)
  set mode($core.String v) { $_setString(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasMode() => $_has(1);
  @$pb.TagNumber(2)
  void clearMode() => clearField(2);

  /// optional decryption password
  @$pb.TagNumber(3)
  $core.String get password => $_getSZ(2);
  @$pb.TagNumber(3)
  set password($core.String v) { $_setString(2, v); }
  @$pb.TagNumber(3)
  $core.bool hasPassword() => $_has(2);
  @$pb.TagNumber(3)
  void clearPassword() => clearField(3);

  /// empty = this app's public key
  @$pb.TagNumber(4)
  $core.String get publicKey => $_getSZ(3);
  @$pb.TagNumber(4)
  set publicKey($core.String v) { $_setString(3, v); }
  @$pb.TagNumber(4)
  $core.bool hasPublicKey() => $_has(3);
  @$pb.TagNumber(4)
  void clearPublicKey() => clearField(4);
}

class ConfigEncryptResponse extends $pb.GeneratedMessage {
  factory ConfigEncryptResponse({
    $core.String? content,
    $core.String? error,
  }) {
    final $result = create();
    if (content != null) {
      $result.content = content;
    }
    if (error != null) {
      $result.error = error;
    }
    return $result;
  }
  ConfigEncryptResponse._() : super();
  factory ConfigEncryptResponse.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory ConfigEncryptResponse.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'ConfigEncryptResponse', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'content')
    ..aOS(2, _omitFieldNames ? '' : 'error')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  ConfigEncryptResponse clone() => ConfigEncryptResponse()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  ConfigEncryptResponse copyWith(void Function(ConfigEncryptResponse) updates) => super.copyWith((message) => updates(message as ConfigEncryptResponse)) as ConfigEncryptResponse;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static ConfigEncryptResponse create() => ConfigEncryptResponse._();
  ConfigEncryptResponse createEmptyInstance() => create();
  static $pb.PbList<ConfigEncryptResponse> createRepeated() => $pb.PbList<ConfigEncryptResponse>();
  @$core.pragma('dart2js:noInline')
  static ConfigEncryptResponse getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ConfigEncryptResponse>(create);
  static ConfigEncryptResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get content => $_getSZ(0);
  @$pb.TagNumber(1)
  set content($core.String v) { $_setString(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasContent() => $_has(0);
  @$pb.TagNumber(1)
  void clearContent() => clearField(1);

  @$pb.TagNumber(2)
  $core.String get error => $_getSZ(1);
  @$pb.TagNumber(2)
  set error($core.String v) { $_setString(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasError() => $_has(1);
  @$pb.TagNumber(2)
  void clearError() => clearField(2);
}

class ConfigInspectRequest extends $pb.GeneratedMessage {
  factory ConfigInspectRequest({
    $core.List<$core.int>? content,
  }) {
    final $result = create();
    if (content != null) {
      $result.content = content;
    }
    return $result;
  }
  ConfigInspectRequest._() : super();
  factory ConfigInspectRequest.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory ConfigInspectRequest.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'ConfigInspectRequest', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..a<$core.List<$core.int>>(1, _omitFieldNames ? '' : 'content', $pb.PbFieldType.OY)
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  ConfigInspectRequest clone() => ConfigInspectRequest()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  ConfigInspectRequest copyWith(void Function(ConfigInspectRequest) updates) => super.copyWith((message) => updates(message as ConfigInspectRequest)) as ConfigInspectRequest;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static ConfigInspectRequest create() => ConfigInspectRequest._();
  ConfigInspectRequest createEmptyInstance() => create();
  static $pb.PbList<ConfigInspectRequest> createRepeated() => $pb.PbList<ConfigInspectRequest>();
  @$core.pragma('dart2js:noInline')
  static ConfigInspectRequest getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ConfigInspectRequest>(create);
  static ConfigInspectRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<$core.int> get content => $_getN(0);
  @$pb.TagNumber(1)
  set content($core.List<$core.int> v) { $_setBytes(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasContent() => $_has(0);
  @$pb.TagNumber(1)
  void clearContent() => clearField(1);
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
    final $result = create();
    if (protection != null) {
      $result.protection = protection;
    }
    if (hasPassword != null) {
      $result.hasPassword = hasPassword;
    }
    if (canOpen != null) {
      $result.canOpen = canOpen;
    }
    if (isLink != null) {
      $result.isLink = isLink;
    }
    if (publicKey != null) {
      $result.publicKey = publicKey;
    }
    if (error != null) {
      $result.error = error;
    }
    return $result;
  }
  ConfigInspectResponse._() : super();
  factory ConfigInspectResponse.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory ConfigInspectResponse.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'ConfigInspectResponse', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..e<Protection>(1, _omitFieldNames ? '' : 'protection', $pb.PbFieldType.OE, defaultOrMaker: Protection.PROTECTION_NONE, valueOf: Protection.valueOf, enumValues: Protection.values)
    ..aOB(2, _omitFieldNames ? '' : 'hasPassword')
    ..aOB(3, _omitFieldNames ? '' : 'canOpen')
    ..aOB(4, _omitFieldNames ? '' : 'isLink')
    ..aOS(5, _omitFieldNames ? '' : 'publicKey')
    ..aOS(6, _omitFieldNames ? '' : 'error')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  ConfigInspectResponse clone() => ConfigInspectResponse()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  ConfigInspectResponse copyWith(void Function(ConfigInspectResponse) updates) => super.copyWith((message) => updates(message as ConfigInspectResponse)) as ConfigInspectResponse;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static ConfigInspectResponse create() => ConfigInspectResponse._();
  ConfigInspectResponse createEmptyInstance() => create();
  static $pb.PbList<ConfigInspectResponse> createRepeated() => $pb.PbList<ConfigInspectResponse>();
  @$core.pragma('dart2js:noInline')
  static ConfigInspectResponse getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ConfigInspectResponse>(create);
  static ConfigInspectResponse? _defaultInstance;

  @$pb.TagNumber(1)
  Protection get protection => $_getN(0);
  @$pb.TagNumber(1)
  set protection(Protection v) { setField(1, v); }
  @$pb.TagNumber(1)
  $core.bool hasProtection() => $_has(0);
  @$pb.TagNumber(1)
  void clearProtection() => clearField(1);

  @$pb.TagNumber(2)
  $core.bool get hasPassword => $_getBF(1);
  @$pb.TagNumber(2)
  set hasPassword($core.bool v) { $_setBool(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasHasPassword() => $_has(1);
  @$pb.TagNumber(2)
  void clearHasPassword() => clearField(2);

  /// this build can run configs encrypted for the app
  @$pb.TagNumber(3)
  $core.bool get canOpen => $_getBF(2);
  @$pb.TagNumber(3)
  set canOpen($core.bool v) { $_setBool(2, v); }
  @$pb.TagNumber(3)
  $core.bool hasCanOpen() => $_has(2);
  @$pb.TagNumber(3)
  void clearCanOpen() => clearField(3);

  /// a fully encrypted content that holds a subscription link
  @$pb.TagNumber(4)
  $core.bool get isLink => $_getBF(3);
  @$pb.TagNumber(4)
  set isLink($core.bool v) { $_setBool(3, v); }
  @$pb.TagNumber(4)
  $core.bool hasIsLink() => $_has(3);
  @$pb.TagNumber(4)
  void clearIsLink() => clearField(4);

  /// the app public key to encrypt configs with
  @$pb.TagNumber(5)
  $core.String get publicKey => $_getSZ(4);
  @$pb.TagNumber(5)
  set publicKey($core.String v) { $_setString(4, v); }
  @$pb.TagNumber(5)
  $core.bool hasPublicKey() => $_has(4);
  @$pb.TagNumber(5)
  void clearPublicKey() => clearField(5);

  @$pb.TagNumber(6)
  $core.String get error => $_getSZ(5);
  @$pb.TagNumber(6)
  set error($core.String v) { $_setString(5, v); }
  @$pb.TagNumber(6)
  $core.bool hasError() => $_has(5);
  @$pb.TagNumber(6)
  void clearError() => clearField(6);
}

class ChangeHiddifySettingsRequest extends $pb.GeneratedMessage {
  factory ChangeHiddifySettingsRequest({
    $core.String? hiddifySettingsJson,
  }) {
    final $result = create();
    if (hiddifySettingsJson != null) {
      $result.hiddifySettingsJson = hiddifySettingsJson;
    }
    return $result;
  }
  ChangeHiddifySettingsRequest._() : super();
  factory ChangeHiddifySettingsRequest.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory ChangeHiddifySettingsRequest.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'ChangeHiddifySettingsRequest', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'hiddifySettingsJson')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  ChangeHiddifySettingsRequest clone() => ChangeHiddifySettingsRequest()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  ChangeHiddifySettingsRequest copyWith(void Function(ChangeHiddifySettingsRequest) updates) => super.copyWith((message) => updates(message as ChangeHiddifySettingsRequest)) as ChangeHiddifySettingsRequest;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static ChangeHiddifySettingsRequest create() => ChangeHiddifySettingsRequest._();
  ChangeHiddifySettingsRequest createEmptyInstance() => create();
  static $pb.PbList<ChangeHiddifySettingsRequest> createRepeated() => $pb.PbList<ChangeHiddifySettingsRequest>();
  @$core.pragma('dart2js:noInline')
  static ChangeHiddifySettingsRequest getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ChangeHiddifySettingsRequest>(create);
  static ChangeHiddifySettingsRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get hiddifySettingsJson => $_getSZ(0);
  @$pb.TagNumber(1)
  set hiddifySettingsJson($core.String v) { $_setString(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasHiddifySettingsJson() => $_has(0);
  @$pb.TagNumber(1)
  void clearHiddifySettingsJson() => clearField(1);
}

class GenerateConfigRequest extends $pb.GeneratedMessage {
  factory GenerateConfigRequest({
    $core.String? path,
    $core.String? tempPath,
    $core.bool? debug,
  }) {
    final $result = create();
    if (path != null) {
      $result.path = path;
    }
    if (tempPath != null) {
      $result.tempPath = tempPath;
    }
    if (debug != null) {
      $result.debug = debug;
    }
    return $result;
  }
  GenerateConfigRequest._() : super();
  factory GenerateConfigRequest.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory GenerateConfigRequest.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'GenerateConfigRequest', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'path')
    ..aOS(2, _omitFieldNames ? '' : 'tempPath')
    ..aOB(3, _omitFieldNames ? '' : 'debug')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  GenerateConfigRequest clone() => GenerateConfigRequest()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  GenerateConfigRequest copyWith(void Function(GenerateConfigRequest) updates) => super.copyWith((message) => updates(message as GenerateConfigRequest)) as GenerateConfigRequest;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static GenerateConfigRequest create() => GenerateConfigRequest._();
  GenerateConfigRequest createEmptyInstance() => create();
  static $pb.PbList<GenerateConfigRequest> createRepeated() => $pb.PbList<GenerateConfigRequest>();
  @$core.pragma('dart2js:noInline')
  static GenerateConfigRequest getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<GenerateConfigRequest>(create);
  static GenerateConfigRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get path => $_getSZ(0);
  @$pb.TagNumber(1)
  set path($core.String v) { $_setString(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasPath() => $_has(0);
  @$pb.TagNumber(1)
  void clearPath() => clearField(1);

  @$pb.TagNumber(2)
  $core.String get tempPath => $_getSZ(1);
  @$pb.TagNumber(2)
  set tempPath($core.String v) { $_setString(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasTempPath() => $_has(1);
  @$pb.TagNumber(2)
  void clearTempPath() => clearField(2);

  @$pb.TagNumber(3)
  $core.bool get debug => $_getBF(2);
  @$pb.TagNumber(3)
  set debug($core.bool v) { $_setBool(2, v); }
  @$pb.TagNumber(3)
  $core.bool hasDebug() => $_has(2);
  @$pb.TagNumber(3)
  void clearDebug() => clearField(3);
}

class GenerateConfigResponse extends $pb.GeneratedMessage {
  factory GenerateConfigResponse({
    $core.String? configContent,
  }) {
    final $result = create();
    if (configContent != null) {
      $result.configContent = configContent;
    }
    return $result;
  }
  GenerateConfigResponse._() : super();
  factory GenerateConfigResponse.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory GenerateConfigResponse.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'GenerateConfigResponse', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'configContent')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  GenerateConfigResponse clone() => GenerateConfigResponse()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  GenerateConfigResponse copyWith(void Function(GenerateConfigResponse) updates) => super.copyWith((message) => updates(message as GenerateConfigResponse)) as GenerateConfigResponse;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static GenerateConfigResponse create() => GenerateConfigResponse._();
  GenerateConfigResponse createEmptyInstance() => create();
  static $pb.PbList<GenerateConfigResponse> createRepeated() => $pb.PbList<GenerateConfigResponse>();
  @$core.pragma('dart2js:noInline')
  static GenerateConfigResponse getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<GenerateConfigResponse>(create);
  static GenerateConfigResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get configContent => $_getSZ(0);
  @$pb.TagNumber(1)
  set configContent($core.String v) { $_setString(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasConfigContent() => $_has(0);
  @$pb.TagNumber(1)
  void clearConfigContent() => clearField(1);
}

class SelectOutboundRequest extends $pb.GeneratedMessage {
  factory SelectOutboundRequest({
    $core.String? groupTag,
    $core.String? outboundTag,
  }) {
    final $result = create();
    if (groupTag != null) {
      $result.groupTag = groupTag;
    }
    if (outboundTag != null) {
      $result.outboundTag = outboundTag;
    }
    return $result;
  }
  SelectOutboundRequest._() : super();
  factory SelectOutboundRequest.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory SelectOutboundRequest.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'SelectOutboundRequest', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'groupTag')
    ..aOS(2, _omitFieldNames ? '' : 'outboundTag')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  SelectOutboundRequest clone() => SelectOutboundRequest()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  SelectOutboundRequest copyWith(void Function(SelectOutboundRequest) updates) => super.copyWith((message) => updates(message as SelectOutboundRequest)) as SelectOutboundRequest;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static SelectOutboundRequest create() => SelectOutboundRequest._();
  SelectOutboundRequest createEmptyInstance() => create();
  static $pb.PbList<SelectOutboundRequest> createRepeated() => $pb.PbList<SelectOutboundRequest>();
  @$core.pragma('dart2js:noInline')
  static SelectOutboundRequest getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SelectOutboundRequest>(create);
  static SelectOutboundRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get groupTag => $_getSZ(0);
  @$pb.TagNumber(1)
  set groupTag($core.String v) { $_setString(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasGroupTag() => $_has(0);
  @$pb.TagNumber(1)
  void clearGroupTag() => clearField(1);

  @$pb.TagNumber(2)
  $core.String get outboundTag => $_getSZ(1);
  @$pb.TagNumber(2)
  set outboundTag($core.String v) { $_setString(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasOutboundTag() => $_has(1);
  @$pb.TagNumber(2)
  void clearOutboundTag() => clearField(2);
}

class DeepSearchRequest extends $pb.GeneratedMessage {
  factory DeepSearchRequest({
    $core.String? tag,
  }) {
    final $result = create();
    if (tag != null) {
      $result.tag = tag;
    }
    return $result;
  }
  DeepSearchRequest._() : super();
  factory DeepSearchRequest.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory DeepSearchRequest.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'DeepSearchRequest', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'tag')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  DeepSearchRequest clone() => DeepSearchRequest()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  DeepSearchRequest copyWith(void Function(DeepSearchRequest) updates) => super.copyWith((message) => updates(message as DeepSearchRequest)) as DeepSearchRequest;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static DeepSearchRequest create() => DeepSearchRequest._();
  DeepSearchRequest createEmptyInstance() => create();
  static $pb.PbList<DeepSearchRequest> createRepeated() => $pb.PbList<DeepSearchRequest>();
  @$core.pragma('dart2js:noInline')
  static DeepSearchRequest getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<DeepSearchRequest>(create);
  static DeepSearchRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get tag => $_getSZ(0);
  @$pb.TagNumber(1)
  set tag($core.String v) { $_setString(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasTag() => $_has(0);
  @$pb.TagNumber(1)
  void clearTag() => clearField(1);
}

class UrlTestRequest extends $pb.GeneratedMessage {
  factory UrlTestRequest({
    $core.String? tag,
    $core.Iterable<$core.String>? tags,
  }) {
    final $result = create();
    if (tag != null) {
      $result.tag = tag;
    }
    if (tags != null) {
      $result.tags.addAll(tags);
    }
    return $result;
  }
  UrlTestRequest._() : super();
  factory UrlTestRequest.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory UrlTestRequest.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'UrlTestRequest', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'tag')
    ..pPS(2, _omitFieldNames ? '' : 'tags')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  UrlTestRequest clone() => UrlTestRequest()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  UrlTestRequest copyWith(void Function(UrlTestRequest) updates) => super.copyWith((message) => updates(message as UrlTestRequest)) as UrlTestRequest;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static UrlTestRequest create() => UrlTestRequest._();
  UrlTestRequest createEmptyInstance() => create();
  static $pb.PbList<UrlTestRequest> createRepeated() => $pb.PbList<UrlTestRequest>();
  @$core.pragma('dart2js:noInline')
  static UrlTestRequest getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<UrlTestRequest>(create);
  static UrlTestRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get tag => $_getSZ(0);
  @$pb.TagNumber(1)
  set tag($core.String v) { $_setString(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasTag() => $_has(0);
  @$pb.TagNumber(1)
  void clearTag() => clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.String> get tags => $_getList(1);
}

class SpeedTestRequest extends $pb.GeneratedMessage {
  factory SpeedTestRequest({
    $core.String? tag,
    $fixnum.Int64? size,
  }) {
    final $result = create();
    if (tag != null) {
      $result.tag = tag;
    }
    if (size != null) {
      $result.size = size;
    }
    return $result;
  }
  SpeedTestRequest._() : super();
  factory SpeedTestRequest.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory SpeedTestRequest.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'SpeedTestRequest', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'tag')
    ..aInt64(2, _omitFieldNames ? '' : 'size')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  SpeedTestRequest clone() => SpeedTestRequest()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  SpeedTestRequest copyWith(void Function(SpeedTestRequest) updates) => super.copyWith((message) => updates(message as SpeedTestRequest)) as SpeedTestRequest;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static SpeedTestRequest create() => SpeedTestRequest._();
  SpeedTestRequest createEmptyInstance() => create();
  static $pb.PbList<SpeedTestRequest> createRepeated() => $pb.PbList<SpeedTestRequest>();
  @$core.pragma('dart2js:noInline')
  static SpeedTestRequest getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SpeedTestRequest>(create);
  static SpeedTestRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get tag => $_getSZ(0);
  @$pb.TagNumber(1)
  set tag($core.String v) { $_setString(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasTag() => $_has(0);
  @$pb.TagNumber(1)
  void clearTag() => clearField(1);

  @$pb.TagNumber(2)
  $fixnum.Int64 get size => $_getI64(1);
  @$pb.TagNumber(2)
  set size($fixnum.Int64 v) { $_setInt64(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasSize() => $_has(1);
  @$pb.TagNumber(2)
  void clearSize() => clearField(2);
}

class GenerateWarpConfigRequest extends $pb.GeneratedMessage {
  factory GenerateWarpConfigRequest({
    $core.String? licenseKey,
    $core.String? accountId,
    $core.String? accessToken,
  }) {
    final $result = create();
    if (licenseKey != null) {
      $result.licenseKey = licenseKey;
    }
    if (accountId != null) {
      $result.accountId = accountId;
    }
    if (accessToken != null) {
      $result.accessToken = accessToken;
    }
    return $result;
  }
  GenerateWarpConfigRequest._() : super();
  factory GenerateWarpConfigRequest.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory GenerateWarpConfigRequest.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'GenerateWarpConfigRequest', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'licenseKey')
    ..aOS(2, _omitFieldNames ? '' : 'accountId')
    ..aOS(3, _omitFieldNames ? '' : 'accessToken')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  GenerateWarpConfigRequest clone() => GenerateWarpConfigRequest()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  GenerateWarpConfigRequest copyWith(void Function(GenerateWarpConfigRequest) updates) => super.copyWith((message) => updates(message as GenerateWarpConfigRequest)) as GenerateWarpConfigRequest;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static GenerateWarpConfigRequest create() => GenerateWarpConfigRequest._();
  GenerateWarpConfigRequest createEmptyInstance() => create();
  static $pb.PbList<GenerateWarpConfigRequest> createRepeated() => $pb.PbList<GenerateWarpConfigRequest>();
  @$core.pragma('dart2js:noInline')
  static GenerateWarpConfigRequest getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<GenerateWarpConfigRequest>(create);
  static GenerateWarpConfigRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get licenseKey => $_getSZ(0);
  @$pb.TagNumber(1)
  set licenseKey($core.String v) { $_setString(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasLicenseKey() => $_has(0);
  @$pb.TagNumber(1)
  void clearLicenseKey() => clearField(1);

  @$pb.TagNumber(2)
  $core.String get accountId => $_getSZ(1);
  @$pb.TagNumber(2)
  set accountId($core.String v) { $_setString(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasAccountId() => $_has(1);
  @$pb.TagNumber(2)
  void clearAccountId() => clearField(2);

  @$pb.TagNumber(3)
  $core.String get accessToken => $_getSZ(2);
  @$pb.TagNumber(3)
  set accessToken($core.String v) { $_setString(2, v); }
  @$pb.TagNumber(3)
  $core.bool hasAccessToken() => $_has(2);
  @$pb.TagNumber(3)
  void clearAccessToken() => clearField(3);
}

class SetSystemProxyEnabledRequest extends $pb.GeneratedMessage {
  factory SetSystemProxyEnabledRequest({
    $core.bool? isEnabled,
    $core.String? address,
    $core.bool? supportSocks,
  }) {
    final $result = create();
    if (isEnabled != null) {
      $result.isEnabled = isEnabled;
    }
    if (address != null) {
      $result.address = address;
    }
    if (supportSocks != null) {
      $result.supportSocks = supportSocks;
    }
    return $result;
  }
  SetSystemProxyEnabledRequest._() : super();
  factory SetSystemProxyEnabledRequest.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory SetSystemProxyEnabledRequest.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'SetSystemProxyEnabledRequest', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..aOB(1, _omitFieldNames ? '' : 'isEnabled')
    ..aOS(2, _omitFieldNames ? '' : 'address')
    ..aOB(3, _omitFieldNames ? '' : 'supportSocks')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  SetSystemProxyEnabledRequest clone() => SetSystemProxyEnabledRequest()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  SetSystemProxyEnabledRequest copyWith(void Function(SetSystemProxyEnabledRequest) updates) => super.copyWith((message) => updates(message as SetSystemProxyEnabledRequest)) as SetSystemProxyEnabledRequest;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static SetSystemProxyEnabledRequest create() => SetSystemProxyEnabledRequest._();
  SetSystemProxyEnabledRequest createEmptyInstance() => create();
  static $pb.PbList<SetSystemProxyEnabledRequest> createRepeated() => $pb.PbList<SetSystemProxyEnabledRequest>();
  @$core.pragma('dart2js:noInline')
  static SetSystemProxyEnabledRequest getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SetSystemProxyEnabledRequest>(create);
  static SetSystemProxyEnabledRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.bool get isEnabled => $_getBF(0);
  @$pb.TagNumber(1)
  set isEnabled($core.bool v) { $_setBool(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasIsEnabled() => $_has(0);
  @$pb.TagNumber(1)
  void clearIsEnabled() => clearField(1);

  /// Where the system proxy points (host:port), when enabling: the local proxy of a core that runs
  /// as root and cannot set the user's system proxy itself.
  @$pb.TagNumber(2)
  $core.String get address => $_getSZ(1);
  @$pb.TagNumber(2)
  set address($core.String v) { $_setString(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasAddress() => $_has(1);
  @$pb.TagNumber(2)
  void clearAddress() => clearField(2);

  @$pb.TagNumber(3)
  $core.bool get supportSocks => $_getBF(2);
  @$pb.TagNumber(3)
  set supportSocks($core.bool v) { $_setBool(2, v); }
  @$pb.TagNumber(3)
  $core.bool hasSupportSocks() => $_has(2);
  @$pb.TagNumber(3)
  void clearSupportSocks() => clearField(3);
}

class LogMessage extends $pb.GeneratedMessage {
  factory LogMessage({
    LogLevel? level,
    LogType? type,
    $core.String? message,
    $2.Timestamp? time,
  }) {
    final $result = create();
    if (level != null) {
      $result.level = level;
    }
    if (type != null) {
      $result.type = type;
    }
    if (message != null) {
      $result.message = message;
    }
    if (time != null) {
      $result.time = time;
    }
    return $result;
  }
  LogMessage._() : super();
  factory LogMessage.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory LogMessage.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'LogMessage', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..e<LogLevel>(1, _omitFieldNames ? '' : 'level', $pb.PbFieldType.OE, defaultOrMaker: LogLevel.TRACE, valueOf: LogLevel.valueOf, enumValues: LogLevel.values)
    ..e<LogType>(2, _omitFieldNames ? '' : 'type', $pb.PbFieldType.OE, defaultOrMaker: LogType.CORE, valueOf: LogType.valueOf, enumValues: LogType.values)
    ..aOS(3, _omitFieldNames ? '' : 'message')
    ..aOM<$2.Timestamp>(4, _omitFieldNames ? '' : 'time', subBuilder: $2.Timestamp.create)
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  LogMessage clone() => LogMessage()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  LogMessage copyWith(void Function(LogMessage) updates) => super.copyWith((message) => updates(message as LogMessage)) as LogMessage;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static LogMessage create() => LogMessage._();
  LogMessage createEmptyInstance() => create();
  static $pb.PbList<LogMessage> createRepeated() => $pb.PbList<LogMessage>();
  @$core.pragma('dart2js:noInline')
  static LogMessage getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<LogMessage>(create);
  static LogMessage? _defaultInstance;

  @$pb.TagNumber(1)
  LogLevel get level => $_getN(0);
  @$pb.TagNumber(1)
  set level(LogLevel v) { setField(1, v); }
  @$pb.TagNumber(1)
  $core.bool hasLevel() => $_has(0);
  @$pb.TagNumber(1)
  void clearLevel() => clearField(1);

  @$pb.TagNumber(2)
  LogType get type => $_getN(1);
  @$pb.TagNumber(2)
  set type(LogType v) { setField(2, v); }
  @$pb.TagNumber(2)
  $core.bool hasType() => $_has(1);
  @$pb.TagNumber(2)
  void clearType() => clearField(2);

  @$pb.TagNumber(3)
  $core.String get message => $_getSZ(2);
  @$pb.TagNumber(3)
  set message($core.String v) { $_setString(2, v); }
  @$pb.TagNumber(3)
  $core.bool hasMessage() => $_has(2);
  @$pb.TagNumber(3)
  void clearMessage() => clearField(3);

  @$pb.TagNumber(4)
  $2.Timestamp get time => $_getN(3);
  @$pb.TagNumber(4)
  set time($2.Timestamp v) { setField(4, v); }
  @$pb.TagNumber(4)
  $core.bool hasTime() => $_has(3);
  @$pb.TagNumber(4)
  void clearTime() => clearField(4);
  @$pb.TagNumber(4)
  $2.Timestamp ensureTime() => $_ensure(3);
}

class LogRequest extends $pb.GeneratedMessage {
  factory LogRequest({
    LogLevel? level,
  }) {
    final $result = create();
    if (level != null) {
      $result.level = level;
    }
    return $result;
  }
  LogRequest._() : super();
  factory LogRequest.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory LogRequest.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'LogRequest', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..e<LogLevel>(1, _omitFieldNames ? '' : 'level', $pb.PbFieldType.OE, defaultOrMaker: LogLevel.TRACE, valueOf: LogLevel.valueOf, enumValues: LogLevel.values)
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  LogRequest clone() => LogRequest()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  LogRequest copyWith(void Function(LogRequest) updates) => super.copyWith((message) => updates(message as LogRequest)) as LogRequest;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static LogRequest create() => LogRequest._();
  LogRequest createEmptyInstance() => create();
  static $pb.PbList<LogRequest> createRepeated() => $pb.PbList<LogRequest>();
  @$core.pragma('dart2js:noInline')
  static LogRequest getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<LogRequest>(create);
  static LogRequest? _defaultInstance;

  @$pb.TagNumber(1)
  LogLevel get level => $_getN(0);
  @$pb.TagNumber(1)
  set level(LogLevel v) { setField(1, v); }
  @$pb.TagNumber(1)
  $core.bool hasLevel() => $_has(0);
  @$pb.TagNumber(1)
  void clearLevel() => clearField(1);
}

class StopRequest extends $pb.GeneratedMessage {
  factory StopRequest() => create();
  StopRequest._() : super();
  factory StopRequest.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory StopRequest.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'StopRequest', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  StopRequest clone() => StopRequest()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  StopRequest copyWith(void Function(StopRequest) updates) => super.copyWith((message) => updates(message as StopRequest)) as StopRequest;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static StopRequest create() => StopRequest._();
  StopRequest createEmptyInstance() => create();
  static $pb.PbList<StopRequest> createRepeated() => $pb.PbList<StopRequest>();
  @$core.pragma('dart2js:noInline')
  static StopRequest getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<StopRequest>(create);
  static StopRequest? _defaultInstance;
}

class CrashReport extends $pb.GeneratedMessage {
  factory CrashReport({
    $core.String? name,
    $core.String? crashedAt,
    $core.String? source,
    $core.bool? isCrash,
  }) {
    final $result = create();
    if (name != null) {
      $result.name = name;
    }
    if (crashedAt != null) {
      $result.crashedAt = crashedAt;
    }
    if (source != null) {
      $result.source = source;
    }
    if (isCrash != null) {
      $result.isCrash = isCrash;
    }
    return $result;
  }
  CrashReport._() : super();
  factory CrashReport.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory CrashReport.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'CrashReport', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'name')
    ..aOS(2, _omitFieldNames ? '' : 'crashedAt')
    ..aOS(3, _omitFieldNames ? '' : 'source')
    ..aOB(4, _omitFieldNames ? '' : 'isCrash')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  CrashReport clone() => CrashReport()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  CrashReport copyWith(void Function(CrashReport) updates) => super.copyWith((message) => updates(message as CrashReport)) as CrashReport;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static CrashReport create() => CrashReport._();
  CrashReport createEmptyInstance() => create();
  static $pb.PbList<CrashReport> createRepeated() => $pb.PbList<CrashReport>();
  @$core.pragma('dart2js:noInline')
  static CrashReport getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<CrashReport>(create);
  static CrashReport? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get name => $_getSZ(0);
  @$pb.TagNumber(1)
  set name($core.String v) { $_setString(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasName() => $_has(0);
  @$pb.TagNumber(1)
  void clearName() => clearField(1);

  @$pb.TagNumber(2)
  $core.String get crashedAt => $_getSZ(1);
  @$pb.TagNumber(2)
  set crashedAt($core.String v) { $_setString(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasCrashedAt() => $_has(1);
  @$pb.TagNumber(2)
  void clearCrashedAt() => clearField(2);

  @$pb.TagNumber(3)
  $core.String get source => $_getSZ(2);
  @$pb.TagNumber(3)
  set source($core.String v) { $_setString(2, v); }
  @$pb.TagNumber(3)
  $core.bool hasSource() => $_has(2);
  @$pb.TagNumber(3)
  void clearSource() => clearField(3);

  @$pb.TagNumber(4)
  $core.bool get isCrash => $_getBF(3);
  @$pb.TagNumber(4)
  set isCrash($core.bool v) { $_setBool(3, v); }
  @$pb.TagNumber(4)
  $core.bool hasIsCrash() => $_has(3);
  @$pb.TagNumber(4)
  void clearIsCrash() => clearField(4);
}

class CrashReportList extends $pb.GeneratedMessage {
  factory CrashReportList({
    $core.Iterable<CrashReport>? reports,
  }) {
    final $result = create();
    if (reports != null) {
      $result.reports.addAll(reports);
    }
    return $result;
  }
  CrashReportList._() : super();
  factory CrashReportList.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory CrashReportList.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'CrashReportList', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..pc<CrashReport>(1, _omitFieldNames ? '' : 'reports', $pb.PbFieldType.PM, subBuilder: CrashReport.create)
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  CrashReportList clone() => CrashReportList()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  CrashReportList copyWith(void Function(CrashReportList) updates) => super.copyWith((message) => updates(message as CrashReportList)) as CrashReportList;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static CrashReportList create() => CrashReportList._();
  CrashReportList createEmptyInstance() => create();
  static $pb.PbList<CrashReportList> createRepeated() => $pb.PbList<CrashReportList>();
  @$core.pragma('dart2js:noInline')
  static CrashReportList getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<CrashReportList>(create);
  static CrashReportList? _defaultInstance;

  @$pb.TagNumber(1)
  $core.List<CrashReport> get reports => $_getList(0);
}

class ExportDiagnosticsRequest extends $pb.GeneratedMessage {
  factory ExportDiagnosticsRequest({
    $core.String? destinationPath,
    $core.Map<$core.String, $core.List<$core.int>>? extraFiles,
    $core.bool? inline,
    $core.bool? unencrypted,
    $core.Map<$core.String, $core.List<$core.int>>? genericFiles,
  }) {
    final $result = create();
    if (destinationPath != null) {
      $result.destinationPath = destinationPath;
    }
    if (extraFiles != null) {
      $result.extraFiles.addAll(extraFiles);
    }
    if (inline != null) {
      $result.inline = inline;
    }
    if (unencrypted != null) {
      $result.unencrypted = unencrypted;
    }
    if (genericFiles != null) {
      $result.genericFiles.addAll(genericFiles);
    }
    return $result;
  }
  ExportDiagnosticsRequest._() : super();
  factory ExportDiagnosticsRequest.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory ExportDiagnosticsRequest.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'ExportDiagnosticsRequest', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'destinationPath')
    ..m<$core.String, $core.List<$core.int>>(2, _omitFieldNames ? '' : 'extraFiles', entryClassName: 'ExportDiagnosticsRequest.ExtraFilesEntry', keyFieldType: $pb.PbFieldType.OS, valueFieldType: $pb.PbFieldType.OY, packageName: const $pb.PackageName('hcore'))
    ..aOB(3, _omitFieldNames ? '' : 'inline')
    ..aOB(4, _omitFieldNames ? '' : 'unencrypted')
    ..m<$core.String, $core.List<$core.int>>(5, _omitFieldNames ? '' : 'genericFiles', entryClassName: 'ExportDiagnosticsRequest.GenericFilesEntry', keyFieldType: $pb.PbFieldType.OS, valueFieldType: $pb.PbFieldType.OY, packageName: const $pb.PackageName('hcore'))
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  ExportDiagnosticsRequest clone() => ExportDiagnosticsRequest()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  ExportDiagnosticsRequest copyWith(void Function(ExportDiagnosticsRequest) updates) => super.copyWith((message) => updates(message as ExportDiagnosticsRequest)) as ExportDiagnosticsRequest;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static ExportDiagnosticsRequest create() => ExportDiagnosticsRequest._();
  ExportDiagnosticsRequest createEmptyInstance() => create();
  static $pb.PbList<ExportDiagnosticsRequest> createRepeated() => $pb.PbList<ExportDiagnosticsRequest>();
  @$core.pragma('dart2js:noInline')
  static ExportDiagnosticsRequest getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ExportDiagnosticsRequest>(create);
  static ExportDiagnosticsRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get destinationPath => $_getSZ(0);
  @$pb.TagNumber(1)
  set destinationPath($core.String v) { $_setString(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasDestinationPath() => $_has(0);
  @$pb.TagNumber(1)
  void clearDestinationPath() => clearField(1);

  @$pb.TagNumber(2)
  $core.Map<$core.String, $core.List<$core.int>> get extraFiles => $_getMap(1);

  @$pb.TagNumber(3)
  $core.bool get inline => $_getBF(2);
  @$pb.TagNumber(3)
  set inline($core.bool v) { $_setBool(2, v); }
  @$pb.TagNumber(3)
  $core.bool hasInline() => $_has(2);
  @$pb.TagNumber(3)
  void clearInline() => clearField(3);

  /// leave the sensitive part (config, logs, crashes, extra files) in the clear: for the user to
  /// look at, or for a zip that goes inside another core's report, which encrypts it
  @$pb.TagNumber(4)
  $core.bool get unencrypted => $_getBF(3);
  @$pb.TagNumber(4)
  set unencrypted($core.bool v) { $_setBool(3, v); }
  @$pb.TagNumber(4)
  $core.bool hasUnencrypted() => $_has(3);
  @$pb.TagNumber(4)
  void clearUnencrypted() => clearField(4);

  /// more files for the zip that are not sensitive, kept readable outside the encrypted part (the
  /// app's own exceptions with their stack traces)
  @$pb.TagNumber(5)
  $core.Map<$core.String, $core.List<$core.int>> get genericFiles => $_getMap(4);
}

class ExportDiagnosticsResponse extends $pb.GeneratedMessage {
  factory ExportDiagnosticsResponse({
    $core.String? path,
    $core.List<$core.int>? content,
    $core.bool? encrypted,
  }) {
    final $result = create();
    if (path != null) {
      $result.path = path;
    }
    if (content != null) {
      $result.content = content;
    }
    if (encrypted != null) {
      $result.encrypted = encrypted;
    }
    return $result;
  }
  ExportDiagnosticsResponse._() : super();
  factory ExportDiagnosticsResponse.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory ExportDiagnosticsResponse.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'ExportDiagnosticsResponse', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'path')
    ..a<$core.List<$core.int>>(2, _omitFieldNames ? '' : 'content', $pb.PbFieldType.OY)
    ..aOB(3, _omitFieldNames ? '' : 'encrypted')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  ExportDiagnosticsResponse clone() => ExportDiagnosticsResponse()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  ExportDiagnosticsResponse copyWith(void Function(ExportDiagnosticsResponse) updates) => super.copyWith((message) => updates(message as ExportDiagnosticsResponse)) as ExportDiagnosticsResponse;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static ExportDiagnosticsResponse create() => ExportDiagnosticsResponse._();
  ExportDiagnosticsResponse createEmptyInstance() => create();
  static $pb.PbList<ExportDiagnosticsResponse> createRepeated() => $pb.PbList<ExportDiagnosticsResponse>();
  @$core.pragma('dart2js:noInline')
  static ExportDiagnosticsResponse getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ExportDiagnosticsResponse>(create);
  static ExportDiagnosticsResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get path => $_getSZ(0);
  @$pb.TagNumber(1)
  set path($core.String v) { $_setString(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasPath() => $_has(0);
  @$pb.TagNumber(1)
  void clearPath() => clearField(1);

  @$pb.TagNumber(2)
  $core.List<$core.int> get content => $_getN(1);
  @$pb.TagNumber(2)
  set content($core.List<$core.int> v) { $_setBytes(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasContent() => $_has(1);
  @$pb.TagNumber(2)
  void clearContent() => clearField(2);

  /// the sensitive part is sensitive.encrypted.age, encrypted to the build's diagnostics key; false
  /// when it was asked unencrypted or the build has no key
  @$pb.TagNumber(3)
  $core.bool get encrypted => $_getBF(2);
  @$pb.TagNumber(3)
  set encrypted($core.bool v) { $_setBool(2, v); }
  @$pb.TagNumber(3)
  $core.bool hasEncrypted() => $_has(2);
  @$pb.TagNumber(3)
  void clearEncrypted() => clearField(3);
}

class LANIPResponse extends $pb.GeneratedMessage {
  factory LANIPResponse({
    $core.String? ip,
  }) {
    final $result = create();
    if (ip != null) {
      $result.ip = ip;
    }
    return $result;
  }
  LANIPResponse._() : super();
  factory LANIPResponse.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory LANIPResponse.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'LANIPResponse', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'ip')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  LANIPResponse clone() => LANIPResponse()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  LANIPResponse copyWith(void Function(LANIPResponse) updates) => super.copyWith((message) => updates(message as LANIPResponse)) as LANIPResponse;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static LANIPResponse create() => LANIPResponse._();
  LANIPResponse createEmptyInstance() => create();
  static $pb.PbList<LANIPResponse> createRepeated() => $pb.PbList<LANIPResponse>();
  @$core.pragma('dart2js:noInline')
  static LANIPResponse getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<LANIPResponse>(create);
  static LANIPResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get ip => $_getSZ(0);
  @$pb.TagNumber(1)
  set ip($core.String v) { $_setString(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasIp() => $_has(0);
  @$pb.TagNumber(1)
  void clearIp() => clearField(1);
}

class IsAdminResponse extends $pb.GeneratedMessage {
  factory IsAdminResponse({
    $core.bool? isAdmin,
  }) {
    final $result = create();
    if (isAdmin != null) {
      $result.isAdmin = isAdmin;
    }
    return $result;
  }
  IsAdminResponse._() : super();
  factory IsAdminResponse.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory IsAdminResponse.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'IsAdminResponse', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..aOB(1, _omitFieldNames ? '' : 'isAdmin')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  IsAdminResponse clone() => IsAdminResponse()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  IsAdminResponse copyWith(void Function(IsAdminResponse) updates) => super.copyWith((message) => updates(message as IsAdminResponse)) as IsAdminResponse;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static IsAdminResponse create() => IsAdminResponse._();
  IsAdminResponse createEmptyInstance() => create();
  static $pb.PbList<IsAdminResponse> createRepeated() => $pb.PbList<IsAdminResponse>();
  @$core.pragma('dart2js:noInline')
  static IsAdminResponse getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<IsAdminResponse>(create);
  static IsAdminResponse? _defaultInstance;

  /// True when the core process runs as Administrator (Windows) or root (Unix).
  @$pb.TagNumber(1)
  $core.bool get isAdmin => $_getBF(0);
  @$pb.TagNumber(1)
  set isAdmin($core.bool v) { $_setBool(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasIsAdmin() => $_has(0);
  @$pb.TagNumber(1)
  void clearIsAdmin() => clearField(1);
}

class AdminNeededProxy extends $pb.GeneratedMessage {
  factory AdminNeededProxy({
    $core.String? tag,
    $core.String? summary,
    $core.String? detail,
  }) {
    final $result = create();
    if (tag != null) {
      $result.tag = tag;
    }
    if (summary != null) {
      $result.summary = summary;
    }
    if (detail != null) {
      $result.detail = detail;
    }
    return $result;
  }
  AdminNeededProxy._() : super();
  factory AdminNeededProxy.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory AdminNeededProxy.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'AdminNeededProxy', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'tag')
    ..aOS(2, _omitFieldNames ? '' : 'summary')
    ..aOS(3, _omitFieldNames ? '' : 'detail')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  AdminNeededProxy clone() => AdminNeededProxy()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  AdminNeededProxy copyWith(void Function(AdminNeededProxy) updates) => super.copyWith((message) => updates(message as AdminNeededProxy)) as AdminNeededProxy;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static AdminNeededProxy create() => AdminNeededProxy._();
  AdminNeededProxy createEmptyInstance() => create();
  static $pb.PbList<AdminNeededProxy> createRepeated() => $pb.PbList<AdminNeededProxy>();
  @$core.pragma('dart2js:noInline')
  static AdminNeededProxy getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<AdminNeededProxy>(create);
  static AdminNeededProxy? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get tag => $_getSZ(0);
  @$pb.TagNumber(1)
  set tag($core.String v) { $_setString(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasTag() => $_has(0);
  @$pb.TagNumber(1)
  void clearTag() => clearField(1);

  @$pb.TagNumber(2)
  $core.String get summary => $_getSZ(1);
  @$pb.TagNumber(2)
  set summary($core.String v) { $_setString(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasSummary() => $_has(1);
  @$pb.TagNumber(2)
  void clearSummary() => clearField(2);

  @$pb.TagNumber(3)
  $core.String get detail => $_getSZ(2);
  @$pb.TagNumber(3)
  set detail($core.String v) { $_setString(2, v); }
  @$pb.TagNumber(3)
  $core.bool hasDetail() => $_has(2);
  @$pb.TagNumber(3)
  void clearDetail() => clearField(3);
}

class NeedAdminBgServiceRequest extends $pb.GeneratedMessage {
  factory NeedAdminBgServiceRequest({
    $core.String? serviceMode,
    $core.String? hiddifySettingsJson,
    AdminPreference? adminPreference,
    $core.bool? privilegeErrorRemembered,
  }) {
    final $result = create();
    if (serviceMode != null) {
      $result.serviceMode = serviceMode;
    }
    if (hiddifySettingsJson != null) {
      $result.hiddifySettingsJson = hiddifySettingsJson;
    }
    if (adminPreference != null) {
      $result.adminPreference = adminPreference;
    }
    if (privilegeErrorRemembered != null) {
      $result.privilegeErrorRemembered = privilegeErrorRemembered;
    }
    return $result;
  }
  NeedAdminBgServiceRequest._() : super();
  factory NeedAdminBgServiceRequest.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory NeedAdminBgServiceRequest.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'NeedAdminBgServiceRequest', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'serviceMode')
    ..aOS(2, _omitFieldNames ? '' : 'hiddifySettingsJson')
    ..e<AdminPreference>(3, _omitFieldNames ? '' : 'adminPreference', $pb.PbFieldType.OE, defaultOrMaker: AdminPreference.ADMIN_PREFERENCE_UNSET, valueOf: AdminPreference.valueOf, enumValues: AdminPreference.values)
    ..aOB(4, _omitFieldNames ? '' : 'privilegeErrorRemembered')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  NeedAdminBgServiceRequest clone() => NeedAdminBgServiceRequest()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  NeedAdminBgServiceRequest copyWith(void Function(NeedAdminBgServiceRequest) updates) => super.copyWith((message) => updates(message as NeedAdminBgServiceRequest)) as NeedAdminBgServiceRequest;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static NeedAdminBgServiceRequest create() => NeedAdminBgServiceRequest._();
  NeedAdminBgServiceRequest createEmptyInstance() => create();
  static $pb.PbList<NeedAdminBgServiceRequest> createRepeated() => $pb.PbList<NeedAdminBgServiceRequest>();
  @$core.pragma('dart2js:noInline')
  static NeedAdminBgServiceRequest getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<NeedAdminBgServiceRequest>(create);
  static NeedAdminBgServiceRequest? _defaultInstance;

  /// proxy | system-proxy | vpn
  @$pb.TagNumber(1)
  $core.String get serviceMode => $_getSZ(0);
  @$pb.TagNumber(1)
  set serviceMode($core.String v) { $_setString(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasServiceMode() => $_has(0);
  @$pb.TagNumber(1)
  void clearServiceMode() => clearField(1);

  @$pb.TagNumber(2)
  $core.String get hiddifySettingsJson => $_getSZ(1);
  @$pb.TagNumber(2)
  set hiddifySettingsJson($core.String v) { $_setString(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasHiddifySettingsJson() => $_has(1);
  @$pb.TagNumber(2)
  void clearHiddifySettingsJson() => clearField(2);

  @$pb.TagNumber(3)
  AdminPreference get adminPreference => $_getN(2);
  @$pb.TagNumber(3)
  set adminPreference(AdminPreference v) { setField(3, v); }
  @$pb.TagNumber(3)
  $core.bool hasAdminPreference() => $_has(2);
  @$pb.TagNumber(3)
  void clearAdminPreference() => clearField(3);

  /// True after an in-process start failed with a privilege error.
  @$pb.TagNumber(4)
  $core.bool get privilegeErrorRemembered => $_getBF(3);
  @$pb.TagNumber(4)
  set privilegeErrorRemembered($core.bool v) { $_setBool(3, v); }
  @$pb.TagNumber(4)
  $core.bool hasPrivilegeErrorRemembered() => $_has(3);
  @$pb.TagNumber(4)
  void clearPrivilegeErrorRemembered() => clearField(4);
}

class NeedAdminBgServiceResponse extends $pb.GeneratedMessage {
  factory NeedAdminBgServiceResponse({
    AdminBgServiceDecision? decision,
    $core.Iterable<AdminNeededProxy>? adminNeededProxies,
  }) {
    final $result = create();
    if (decision != null) {
      $result.decision = decision;
    }
    if (adminNeededProxies != null) {
      $result.adminNeededProxies.addAll(adminNeededProxies);
    }
    return $result;
  }
  NeedAdminBgServiceResponse._() : super();
  factory NeedAdminBgServiceResponse.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory NeedAdminBgServiceResponse.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'NeedAdminBgServiceResponse', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..e<AdminBgServiceDecision>(1, _omitFieldNames ? '' : 'decision', $pb.PbFieldType.OE, defaultOrMaker: AdminBgServiceDecision.ADMIN_BG_SERVICE_NO, valueOf: AdminBgServiceDecision.valueOf, enumValues: AdminBgServiceDecision.values)
    ..pc<AdminNeededProxy>(2, _omitFieldNames ? '' : 'adminNeededProxies', $pb.PbFieldType.PM, subBuilder: AdminNeededProxy.create)
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  NeedAdminBgServiceResponse clone() => NeedAdminBgServiceResponse()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  NeedAdminBgServiceResponse copyWith(void Function(NeedAdminBgServiceResponse) updates) => super.copyWith((message) => updates(message as NeedAdminBgServiceResponse)) as NeedAdminBgServiceResponse;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static NeedAdminBgServiceResponse create() => NeedAdminBgServiceResponse._();
  NeedAdminBgServiceResponse createEmptyInstance() => create();
  static $pb.PbList<NeedAdminBgServiceResponse> createRepeated() => $pb.PbList<NeedAdminBgServiceResponse>();
  @$core.pragma('dart2js:noInline')
  static NeedAdminBgServiceResponse getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<NeedAdminBgServiceResponse>(create);
  static NeedAdminBgServiceResponse? _defaultInstance;

  @$pb.TagNumber(1)
  AdminBgServiceDecision get decision => $_getN(0);
  @$pb.TagNumber(1)
  set decision(AdminBgServiceDecision v) { setField(1, v); }
  @$pb.TagNumber(1)
  $core.bool hasDecision() => $_has(0);
  @$pb.TagNumber(1)
  void clearDecision() => clearField(1);

  @$pb.TagNumber(2)
  $core.List<AdminNeededProxy> get adminNeededProxies => $_getList(1);
}

class EnsureAdminBgServiceRequest extends $pb.GeneratedMessage {
  factory EnsureAdminBgServiceRequest({
    $core.String? configContent,
    $core.String? configName,
    $core.String? settingsJson,
    $core.Map<$core.String, $core.List<$core.int>>? resources,
    $core.bool? disableMemoryLimit,
    $core.int? ownerPid,
    $core.String? cliPath,
    $core.String? ownerUser,
    $core.bool? proxyOnly,
  }) {
    final $result = create();
    if (configContent != null) {
      $result.configContent = configContent;
    }
    if (configName != null) {
      $result.configName = configName;
    }
    if (settingsJson != null) {
      $result.settingsJson = settingsJson;
    }
    if (resources != null) {
      $result.resources.addAll(resources);
    }
    if (disableMemoryLimit != null) {
      $result.disableMemoryLimit = disableMemoryLimit;
    }
    if (ownerPid != null) {
      $result.ownerPid = ownerPid;
    }
    if (cliPath != null) {
      $result.cliPath = cliPath;
    }
    if (ownerUser != null) {
      $result.ownerUser = ownerUser;
    }
    if (proxyOnly != null) {
      $result.proxyOnly = proxyOnly;
    }
    return $result;
  }
  EnsureAdminBgServiceRequest._() : super();
  factory EnsureAdminBgServiceRequest.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory EnsureAdminBgServiceRequest.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'EnsureAdminBgServiceRequest', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'configContent')
    ..aOS(2, _omitFieldNames ? '' : 'configName')
    ..aOS(3, _omitFieldNames ? '' : 'settingsJson')
    ..m<$core.String, $core.List<$core.int>>(4, _omitFieldNames ? '' : 'resources', entryClassName: 'EnsureAdminBgServiceRequest.ResourcesEntry', keyFieldType: $pb.PbFieldType.OS, valueFieldType: $pb.PbFieldType.OY, packageName: const $pb.PackageName('hcore'))
    ..aOB(5, _omitFieldNames ? '' : 'disableMemoryLimit')
    ..a<$core.int>(6, _omitFieldNames ? '' : 'ownerPid', $pb.PbFieldType.O3)
    ..aOS(7, _omitFieldNames ? '' : 'cliPath')
    ..aOS(8, _omitFieldNames ? '' : 'ownerUser')
    ..aOB(9, _omitFieldNames ? '' : 'proxyOnly')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  EnsureAdminBgServiceRequest clone() => EnsureAdminBgServiceRequest()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  EnsureAdminBgServiceRequest copyWith(void Function(EnsureAdminBgServiceRequest) updates) => super.copyWith((message) => updates(message as EnsureAdminBgServiceRequest)) as EnsureAdminBgServiceRequest;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static EnsureAdminBgServiceRequest create() => EnsureAdminBgServiceRequest._();
  EnsureAdminBgServiceRequest createEmptyInstance() => create();
  static $pb.PbList<EnsureAdminBgServiceRequest> createRepeated() => $pb.PbList<EnsureAdminBgServiceRequest>();
  @$core.pragma('dart2js:noInline')
  static EnsureAdminBgServiceRequest getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<EnsureAdminBgServiceRequest>(create);
  static EnsureAdminBgServiceRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get configContent => $_getSZ(0);
  @$pb.TagNumber(1)
  set configContent($core.String v) { $_setString(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasConfigContent() => $_has(0);
  @$pb.TagNumber(1)
  void clearConfigContent() => clearField(1);

  @$pb.TagNumber(2)
  $core.String get configName => $_getSZ(1);
  @$pb.TagNumber(2)
  set configName($core.String v) { $_setString(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasConfigName() => $_has(1);
  @$pb.TagNumber(2)
  void clearConfigName() => clearField(2);

  @$pb.TagNumber(3)
  $core.String get settingsJson => $_getSZ(2);
  @$pb.TagNumber(3)
  set settingsJson($core.String v) { $_setString(2, v); }
  @$pb.TagNumber(3)
  $core.bool hasSettingsJson() => $_has(2);
  @$pb.TagNumber(3)
  void clearSettingsJson() => clearField(3);

  @$pb.TagNumber(4)
  $core.Map<$core.String, $core.List<$core.int>> get resources => $_getMap(3);

  @$pb.TagNumber(5)
  $core.bool get disableMemoryLimit => $_getBF(4);
  @$pb.TagNumber(5)
  set disableMemoryLimit($core.bool v) { $_setBool(4, v); }
  @$pb.TagNumber(5)
  $core.bool hasDisableMemoryLimit() => $_has(4);
  @$pb.TagNumber(5)
  void clearDisableMemoryLimit() => clearField(5);

  @$pb.TagNumber(6)
  $core.int get ownerPid => $_getIZ(5);
  @$pb.TagNumber(6)
  set ownerPid($core.int v) { $_setSignedInt32(5, v); }
  @$pb.TagNumber(6)
  $core.bool hasOwnerPid() => $_has(5);
  @$pb.TagNumber(6)
  void clearOwnerPid() => clearField(6);

  /// Absolute path to this app's HiddifyCli / HiddifyCli.exe (used for elevate install).
  @$pb.TagNumber(7)
  $core.String get cliPath => $_getSZ(6);
  @$pb.TagNumber(7)
  set cliPath($core.String v) { $_setString(6, v); }
  @$pb.TagNumber(7)
  $core.bool hasCliPath() => $_has(6);
  @$pb.TagNumber(7)
  void clearCliPath() => clearField(7);

  @$pb.TagNumber(8)
  $core.String get ownerUser => $_getSZ(7);
  @$pb.TagNumber(8)
  set ownerUser($core.String v) { $_setString(7, v); }
  @$pb.TagNumber(8)
  $core.bool hasOwnerUser() => $_has(7);
  @$pb.TagNumber(8)
  void clearOwnerUser() => clearField(8);

  /// Runs the engine without its TUN: a proxy mode whose profile needs administrator rights.
  @$pb.TagNumber(9)
  $core.bool get proxyOnly => $_getBF(8);
  @$pb.TagNumber(9)
  set proxyOnly($core.bool v) { $_setBool(8, v); }
  @$pb.TagNumber(9)
  $core.bool hasProxyOnly() => $_has(8);
  @$pb.TagNumber(9)
  void clearProxyOnly() => clearField(9);
}

class EnsureAdminBgServiceEvent extends $pb.GeneratedMessage {
  factory EnsureAdminBgServiceEvent({
    EnsureAdminBgServiceProgress? progress,
    $core.String? message,
    $core.int? servicePort,
  }) {
    final $result = create();
    if (progress != null) {
      $result.progress = progress;
    }
    if (message != null) {
      $result.message = message;
    }
    if (servicePort != null) {
      $result.servicePort = servicePort;
    }
    return $result;
  }
  EnsureAdminBgServiceEvent._() : super();
  factory EnsureAdminBgServiceEvent.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory EnsureAdminBgServiceEvent.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'EnsureAdminBgServiceEvent', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..e<EnsureAdminBgServiceProgress>(1, _omitFieldNames ? '' : 'progress', $pb.PbFieldType.OE, defaultOrMaker: EnsureAdminBgServiceProgress.ENSURE_ADMIN_BG_WAITING_FOR_ELEVATION, valueOf: EnsureAdminBgServiceProgress.valueOf, enumValues: EnsureAdminBgServiceProgress.values)
    ..aOS(2, _omitFieldNames ? '' : 'message')
    ..a<$core.int>(3, _omitFieldNames ? '' : 'servicePort', $pb.PbFieldType.OU3)
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  EnsureAdminBgServiceEvent clone() => EnsureAdminBgServiceEvent()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  EnsureAdminBgServiceEvent copyWith(void Function(EnsureAdminBgServiceEvent) updates) => super.copyWith((message) => updates(message as EnsureAdminBgServiceEvent)) as EnsureAdminBgServiceEvent;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static EnsureAdminBgServiceEvent create() => EnsureAdminBgServiceEvent._();
  EnsureAdminBgServiceEvent createEmptyInstance() => create();
  static $pb.PbList<EnsureAdminBgServiceEvent> createRepeated() => $pb.PbList<EnsureAdminBgServiceEvent>();
  @$core.pragma('dart2js:noInline')
  static EnsureAdminBgServiceEvent getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<EnsureAdminBgServiceEvent>(create);
  static EnsureAdminBgServiceEvent? _defaultInstance;

  @$pb.TagNumber(1)
  EnsureAdminBgServiceProgress get progress => $_getN(0);
  @$pb.TagNumber(1)
  set progress(EnsureAdminBgServiceProgress v) { setField(1, v); }
  @$pb.TagNumber(1)
  $core.bool hasProgress() => $_has(0);
  @$pb.TagNumber(1)
  void clearProgress() => clearField(1);

  @$pb.TagNumber(2)
  $core.String get message => $_getSZ(1);
  @$pb.TagNumber(2)
  set message($core.String v) { $_setString(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasMessage() => $_has(1);
  @$pb.TagNumber(2)
  void clearMessage() => clearField(2);

  @$pb.TagNumber(3)
  $core.int get servicePort => $_getIZ(2);
  @$pb.TagNumber(3)
  set servicePort($core.int v) { $_setUnsignedInt32(2, v); }
  @$pb.TagNumber(3)
  $core.bool hasServicePort() => $_has(2);
  @$pb.TagNumber(3)
  void clearServicePort() => clearField(3);
}

class FetchUrlRequest extends $pb.GeneratedMessage {
  factory FetchUrlRequest({
    $core.String? url,
    $core.String? userAgent,
    $core.int? timeoutMs,
    $core.Iterable<HttpHeader>? headers,
  }) {
    final $result = create();
    if (url != null) {
      $result.url = url;
    }
    if (userAgent != null) {
      $result.userAgent = userAgent;
    }
    if (timeoutMs != null) {
      $result.timeoutMs = timeoutMs;
    }
    if (headers != null) {
      $result.headers.addAll(headers);
    }
    return $result;
  }
  FetchUrlRequest._() : super();
  factory FetchUrlRequest.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory FetchUrlRequest.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'FetchUrlRequest', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'url')
    ..aOS(2, _omitFieldNames ? '' : 'userAgent')
    ..a<$core.int>(3, _omitFieldNames ? '' : 'timeoutMs', $pb.PbFieldType.O3)
    ..pc<HttpHeader>(4, _omitFieldNames ? '' : 'headers', $pb.PbFieldType.PM, subBuilder: HttpHeader.create)
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  FetchUrlRequest clone() => FetchUrlRequest()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  FetchUrlRequest copyWith(void Function(FetchUrlRequest) updates) => super.copyWith((message) => updates(message as FetchUrlRequest)) as FetchUrlRequest;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static FetchUrlRequest create() => FetchUrlRequest._();
  FetchUrlRequest createEmptyInstance() => create();
  static $pb.PbList<FetchUrlRequest> createRepeated() => $pb.PbList<FetchUrlRequest>();
  @$core.pragma('dart2js:noInline')
  static FetchUrlRequest getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<FetchUrlRequest>(create);
  static FetchUrlRequest? _defaultInstance;

  /// http or https
  @$pb.TagNumber(1)
  $core.String get url => $_getSZ(0);
  @$pb.TagNumber(1)
  set url($core.String v) { $_setString(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasUrl() => $_has(0);
  @$pb.TagNumber(1)
  void clearUrl() => clearField(1);

  /// Sent as is: servers pick the format of a subscription by it.
  @$pb.TagNumber(2)
  $core.String get userAgent => $_getSZ(1);
  @$pb.TagNumber(2)
  set userAgent($core.String v) { $_setString(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasUserAgent() => $_has(1);
  @$pb.TagNumber(2)
  void clearUserAgent() => clearField(2);

  /// For the whole download, redirects included; 0 for the default (30 s).
  @$pb.TagNumber(3)
  $core.int get timeoutMs => $_getIZ(2);
  @$pb.TagNumber(3)
  set timeoutMs($core.int v) { $_setSignedInt32(2, v); }
  @$pb.TagNumber(3)
  $core.bool hasTimeoutMs() => $_has(2);
  @$pb.TagNumber(3)
  void clearTimeoutMs() => clearField(3);

  /// Sent with the request as they are, such as the device id (x-hwid) a panel limits devices by.
  @$pb.TagNumber(4)
  $core.List<HttpHeader> get headers => $_getList(3);
}

class HttpHeader extends $pb.GeneratedMessage {
  factory HttpHeader({
    $core.String? name,
    $core.String? value,
  }) {
    final $result = create();
    if (name != null) {
      $result.name = name;
    }
    if (value != null) {
      $result.value = value;
    }
    return $result;
  }
  HttpHeader._() : super();
  factory HttpHeader.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory HttpHeader.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'HttpHeader', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'name')
    ..aOS(2, _omitFieldNames ? '' : 'value')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  HttpHeader clone() => HttpHeader()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  HttpHeader copyWith(void Function(HttpHeader) updates) => super.copyWith((message) => updates(message as HttpHeader)) as HttpHeader;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static HttpHeader create() => HttpHeader._();
  HttpHeader createEmptyInstance() => create();
  static $pb.PbList<HttpHeader> createRepeated() => $pb.PbList<HttpHeader>();
  @$core.pragma('dart2js:noInline')
  static HttpHeader getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<HttpHeader>(create);
  static HttpHeader? _defaultInstance;

  /// lower case
  @$pb.TagNumber(1)
  $core.String get name => $_getSZ(0);
  @$pb.TagNumber(1)
  set name($core.String v) { $_setString(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasName() => $_has(0);
  @$pb.TagNumber(1)
  void clearName() => clearField(1);

  @$pb.TagNumber(2)
  $core.String get value => $_getSZ(1);
  @$pb.TagNumber(2)
  set value($core.String v) { $_setString(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasValue() => $_has(1);
  @$pb.TagNumber(2)
  void clearValue() => clearField(2);
}

class FetchUrlResponse extends $pb.GeneratedMessage {
  factory FetchUrlResponse({
    $core.int? statusCode,
    $core.Iterable<HttpHeader>? headers,
    $core.List<$core.int>? body,
    FetchUrlError? error,
    $core.String? errorDetail,
  }) {
    final $result = create();
    if (statusCode != null) {
      $result.statusCode = statusCode;
    }
    if (headers != null) {
      $result.headers.addAll(headers);
    }
    if (body != null) {
      $result.body = body;
    }
    if (error != null) {
      $result.error = error;
    }
    if (errorDetail != null) {
      $result.errorDetail = errorDetail;
    }
    return $result;
  }
  FetchUrlResponse._() : super();
  factory FetchUrlResponse.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory FetchUrlResponse.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'FetchUrlResponse', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..a<$core.int>(1, _omitFieldNames ? '' : 'statusCode', $pb.PbFieldType.O3)
    ..pc<HttpHeader>(2, _omitFieldNames ? '' : 'headers', $pb.PbFieldType.PM, subBuilder: HttpHeader.create)
    ..a<$core.List<$core.int>>(3, _omitFieldNames ? '' : 'body', $pb.PbFieldType.OY)
    ..e<FetchUrlError>(4, _omitFieldNames ? '' : 'error', $pb.PbFieldType.OE, defaultOrMaker: FetchUrlError.FETCH_URL_ERROR_NONE, valueOf: FetchUrlError.valueOf, enumValues: FetchUrlError.values)
    ..aOS(5, _omitFieldNames ? '' : 'errorDetail')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  FetchUrlResponse clone() => FetchUrlResponse()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  FetchUrlResponse copyWith(void Function(FetchUrlResponse) updates) => super.copyWith((message) => updates(message as FetchUrlResponse)) as FetchUrlResponse;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static FetchUrlResponse create() => FetchUrlResponse._();
  FetchUrlResponse createEmptyInstance() => create();
  static $pb.PbList<FetchUrlResponse> createRepeated() => $pb.PbList<FetchUrlResponse>();
  @$core.pragma('dart2js:noInline')
  static FetchUrlResponse getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<FetchUrlResponse>(create);
  static FetchUrlResponse? _defaultInstance;

  /// 0 when there is an error
  @$pb.TagNumber(1)
  $core.int get statusCode => $_getIZ(0);
  @$pb.TagNumber(1)
  set statusCode($core.int v) { $_setSignedInt32(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasStatusCode() => $_has(0);
  @$pb.TagNumber(1)
  void clearStatusCode() => clearField(1);

  /// One entry per value: a header sent twice comes twice.
  @$pb.TagNumber(2)
  $core.List<HttpHeader> get headers => $_getList(1);

  @$pb.TagNumber(3)
  $core.List<$core.int> get body => $_getN(2);
  @$pb.TagNumber(3)
  set body($core.List<$core.int> v) { $_setBytes(2, v); }
  @$pb.TagNumber(3)
  $core.bool hasBody() => $_has(2);
  @$pb.TagNumber(3)
  void clearBody() => clearField(3);

  @$pb.TagNumber(4)
  FetchUrlError get error => $_getN(3);
  @$pb.TagNumber(4)
  set error(FetchUrlError v) { setField(4, v); }
  @$pb.TagNumber(4)
  $core.bool hasError() => $_has(3);
  @$pb.TagNumber(4)
  void clearError() => clearField(4);

  /// the error in technical words, without the URL (it carries the user's token)
  @$pb.TagNumber(5)
  $core.String get errorDetail => $_getSZ(4);
  @$pb.TagNumber(5)
  set errorDetail($core.String v) { $_setString(4, v); }
  @$pb.TagNumber(5)
  $core.bool hasErrorDetail() => $_has(4);
  @$pb.TagNumber(5)
  void clearErrorDetail() => clearField(5);
}

class ServiceCheckRequest extends $pb.GeneratedMessage {
  factory ServiceCheckRequest({
    $core.String? tag,
  }) {
    final $result = create();
    if (tag != null) {
      $result.tag = tag;
    }
    return $result;
  }
  ServiceCheckRequest._() : super();
  factory ServiceCheckRequest.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory ServiceCheckRequest.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'ServiceCheckRequest', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'tag')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  ServiceCheckRequest clone() => ServiceCheckRequest()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  ServiceCheckRequest copyWith(void Function(ServiceCheckRequest) updates) => super.copyWith((message) => updates(message as ServiceCheckRequest)) as ServiceCheckRequest;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static ServiceCheckRequest create() => ServiceCheckRequest._();
  ServiceCheckRequest createEmptyInstance() => create();
  static $pb.PbList<ServiceCheckRequest> createRepeated() => $pb.PbList<ServiceCheckRequest>();
  @$core.pragma('dart2js:noInline')
  static ServiceCheckRequest getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ServiceCheckRequest>(create);
  static ServiceCheckRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get tag => $_getSZ(0);
  @$pb.TagNumber(1)
  set tag($core.String v) { $_setString(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasTag() => $_has(0);
  @$pb.TagNumber(1)
  void clearTag() => clearField(1);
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
    final $result = create();
    if (id != null) {
      $result.id = id;
    }
    if (category != null) {
      $result.category = category;
    }
    if (status != null) {
      $result.status = status;
    }
    if (region != null) {
      $result.region = region;
    }
    if (detail != null) {
      $result.detail = detail;
    }
    if (about != null) {
      $result.about = about;
    }
    if (steps != null) {
      $result.steps.addAll(steps);
    }
    return $result;
  }
  ServiceCheckResult._() : super();
  factory ServiceCheckResult.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory ServiceCheckResult.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'ServiceCheckResult', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'id')
    ..e<ServiceCategory>(2, _omitFieldNames ? '' : 'category', $pb.PbFieldType.OE, defaultOrMaker: ServiceCategory.SERVICE_CATEGORY_AI, valueOf: ServiceCategory.valueOf, enumValues: ServiceCategory.values)
    ..e<ServiceStatus>(3, _omitFieldNames ? '' : 'status', $pb.PbFieldType.OE, defaultOrMaker: ServiceStatus.SERVICE_STATUS_CHECKING, valueOf: ServiceStatus.valueOf, enumValues: ServiceStatus.values)
    ..aOS(4, _omitFieldNames ? '' : 'region')
    ..aOS(5, _omitFieldNames ? '' : 'detail')
    ..aOS(6, _omitFieldNames ? '' : 'about')
    ..pc<ServiceCheckStep>(7, _omitFieldNames ? '' : 'steps', $pb.PbFieldType.PM, subBuilder: ServiceCheckStep.create)
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  ServiceCheckResult clone() => ServiceCheckResult()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  ServiceCheckResult copyWith(void Function(ServiceCheckResult) updates) => super.copyWith((message) => updates(message as ServiceCheckResult)) as ServiceCheckResult;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static ServiceCheckResult create() => ServiceCheckResult._();
  ServiceCheckResult createEmptyInstance() => create();
  static $pb.PbList<ServiceCheckResult> createRepeated() => $pb.PbList<ServiceCheckResult>();
  @$core.pragma('dart2js:noInline')
  static ServiceCheckResult getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ServiceCheckResult>(create);
  static ServiceCheckResult? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get id => $_getSZ(0);
  @$pb.TagNumber(1)
  set id($core.String v) { $_setString(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasId() => $_has(0);
  @$pb.TagNumber(1)
  void clearId() => clearField(1);

  @$pb.TagNumber(2)
  ServiceCategory get category => $_getN(1);
  @$pb.TagNumber(2)
  set category(ServiceCategory v) { setField(2, v); }
  @$pb.TagNumber(2)
  $core.bool hasCategory() => $_has(1);
  @$pb.TagNumber(2)
  void clearCategory() => clearField(2);

  @$pb.TagNumber(3)
  ServiceStatus get status => $_getN(2);
  @$pb.TagNumber(3)
  set status(ServiceStatus v) { setField(3, v); }
  @$pb.TagNumber(3)
  $core.bool hasStatus() => $_has(2);
  @$pb.TagNumber(3)
  void clearStatus() => clearField(3);

  @$pb.TagNumber(4)
  $core.String get region => $_getSZ(3);
  @$pb.TagNumber(4)
  set region($core.String v) { $_setString(3, v); }
  @$pb.TagNumber(4)
  $core.bool hasRegion() => $_has(3);
  @$pb.TagNumber(4)
  void clearRegion() => clearField(4);

  @$pb.TagNumber(5)
  $core.String get detail => $_getSZ(4);
  @$pb.TagNumber(5)
  set detail($core.String v) { $_setString(4, v); }
  @$pb.TagNumber(5)
  $core.bool hasDetail() => $_has(4);
  @$pb.TagNumber(5)
  void clearDetail() => clearField(5);

  @$pb.TagNumber(6)
  $core.String get about => $_getSZ(5);
  @$pb.TagNumber(6)
  set about($core.String v) { $_setString(5, v); }
  @$pb.TagNumber(6)
  $core.bool hasAbout() => $_has(5);
  @$pb.TagNumber(6)
  void clearAbout() => clearField(6);

  @$pb.TagNumber(7)
  $core.List<ServiceCheckStep> get steps => $_getList(6);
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
  }) {
    final $result = create();
    if (url != null) {
      $result.url = url;
    }
    if (code != null) {
      $result.code = code;
    }
    if (location != null) {
      $result.location = location;
    }
    if (redirects != null) {
      $result.redirects.addAll(redirects);
    }
    if (durationMs != null) {
      $result.durationMs = durationMs;
    }
    if (error != null) {
      $result.error = error;
    }
    if (size != null) {
      $result.size = size;
    }
    if (contentType != null) {
      $result.contentType = contentType;
    }
    if (server != null) {
      $result.server = server;
    }
    if (found != null) {
      $result.found.addAll(found);
    }
    if (excerpt != null) {
      $result.excerpt = excerpt;
    }
    return $result;
  }
  ServiceCheckStep._() : super();
  factory ServiceCheckStep.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory ServiceCheckStep.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'ServiceCheckStep', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'url')
    ..a<$core.int>(2, _omitFieldNames ? '' : 'code', $pb.PbFieldType.O3)
    ..aOS(3, _omitFieldNames ? '' : 'location')
    ..pPS(4, _omitFieldNames ? '' : 'redirects')
    ..aInt64(5, _omitFieldNames ? '' : 'durationMs')
    ..aOS(6, _omitFieldNames ? '' : 'error')
    ..aInt64(7, _omitFieldNames ? '' : 'size')
    ..aOS(8, _omitFieldNames ? '' : 'contentType')
    ..aOS(9, _omitFieldNames ? '' : 'server')
    ..pPS(10, _omitFieldNames ? '' : 'found')
    ..aOS(11, _omitFieldNames ? '' : 'excerpt')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  ServiceCheckStep clone() => ServiceCheckStep()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  ServiceCheckStep copyWith(void Function(ServiceCheckStep) updates) => super.copyWith((message) => updates(message as ServiceCheckStep)) as ServiceCheckStep;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static ServiceCheckStep create() => ServiceCheckStep._();
  ServiceCheckStep createEmptyInstance() => create();
  static $pb.PbList<ServiceCheckStep> createRepeated() => $pb.PbList<ServiceCheckStep>();
  @$core.pragma('dart2js:noInline')
  static ServiceCheckStep getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ServiceCheckStep>(create);
  static ServiceCheckStep? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get url => $_getSZ(0);
  @$pb.TagNumber(1)
  set url($core.String v) { $_setString(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasUrl() => $_has(0);
  @$pb.TagNumber(1)
  void clearUrl() => clearField(1);

  @$pb.TagNumber(2)
  $core.int get code => $_getIZ(1);
  @$pb.TagNumber(2)
  set code($core.int v) { $_setSignedInt32(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasCode() => $_has(1);
  @$pb.TagNumber(2)
  void clearCode() => clearField(2);

  @$pb.TagNumber(3)
  $core.String get location => $_getSZ(2);
  @$pb.TagNumber(3)
  set location($core.String v) { $_setString(2, v); }
  @$pb.TagNumber(3)
  $core.bool hasLocation() => $_has(2);
  @$pb.TagNumber(3)
  void clearLocation() => clearField(3);

  @$pb.TagNumber(4)
  $core.List<$core.String> get redirects => $_getList(3);

  @$pb.TagNumber(5)
  $fixnum.Int64 get durationMs => $_getI64(4);
  @$pb.TagNumber(5)
  set durationMs($fixnum.Int64 v) { $_setInt64(4, v); }
  @$pb.TagNumber(5)
  $core.bool hasDurationMs() => $_has(4);
  @$pb.TagNumber(5)
  void clearDurationMs() => clearField(5);

  @$pb.TagNumber(6)
  $core.String get error => $_getSZ(5);
  @$pb.TagNumber(6)
  set error($core.String v) { $_setString(5, v); }
  @$pb.TagNumber(6)
  $core.bool hasError() => $_has(5);
  @$pb.TagNumber(6)
  void clearError() => clearField(6);

  @$pb.TagNumber(7)
  $fixnum.Int64 get size => $_getI64(6);
  @$pb.TagNumber(7)
  set size($fixnum.Int64 v) { $_setInt64(6, v); }
  @$pb.TagNumber(7)
  $core.bool hasSize() => $_has(6);
  @$pb.TagNumber(7)
  void clearSize() => clearField(7);

  @$pb.TagNumber(8)
  $core.String get contentType => $_getSZ(7);
  @$pb.TagNumber(8)
  set contentType($core.String v) { $_setString(7, v); }
  @$pb.TagNumber(8)
  $core.bool hasContentType() => $_has(7);
  @$pb.TagNumber(8)
  void clearContentType() => clearField(8);

  @$pb.TagNumber(9)
  $core.String get server => $_getSZ(8);
  @$pb.TagNumber(9)
  set server($core.String v) { $_setString(8, v); }
  @$pb.TagNumber(9)
  $core.bool hasServer() => $_has(8);
  @$pb.TagNumber(9)
  void clearServer() => clearField(9);

  @$pb.TagNumber(10)
  $core.List<$core.String> get found => $_getList(9);

  @$pb.TagNumber(11)
  $core.String get excerpt => $_getSZ(10);
  @$pb.TagNumber(11)
  set excerpt($core.String v) { $_setString(10, v); }
  @$pb.TagNumber(11)
  $core.bool hasExcerpt() => $_has(10);
  @$pb.TagNumber(11)
  void clearExcerpt() => clearField(11);
}

class ServiceCheckReport extends $pb.GeneratedMessage {
  factory ServiceCheckReport({
    $core.String? tag,
    $core.Iterable<ServiceCheckResult>? results,
    $core.bool? done,
    $core.String? ip,
    ServiceCheckAddress? address,
  }) {
    final $result = create();
    if (tag != null) {
      $result.tag = tag;
    }
    if (results != null) {
      $result.results.addAll(results);
    }
    if (done != null) {
      $result.done = done;
    }
    if (ip != null) {
      $result.ip = ip;
    }
    if (address != null) {
      $result.address = address;
    }
    return $result;
  }
  ServiceCheckReport._() : super();
  factory ServiceCheckReport.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory ServiceCheckReport.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'ServiceCheckReport', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'tag')
    ..pc<ServiceCheckResult>(2, _omitFieldNames ? '' : 'results', $pb.PbFieldType.PM, subBuilder: ServiceCheckResult.create)
    ..aOB(3, _omitFieldNames ? '' : 'done')
    ..aOS(4, _omitFieldNames ? '' : 'ip')
    ..aOM<ServiceCheckAddress>(5, _omitFieldNames ? '' : 'address', subBuilder: ServiceCheckAddress.create)
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  ServiceCheckReport clone() => ServiceCheckReport()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  ServiceCheckReport copyWith(void Function(ServiceCheckReport) updates) => super.copyWith((message) => updates(message as ServiceCheckReport)) as ServiceCheckReport;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static ServiceCheckReport create() => ServiceCheckReport._();
  ServiceCheckReport createEmptyInstance() => create();
  static $pb.PbList<ServiceCheckReport> createRepeated() => $pb.PbList<ServiceCheckReport>();
  @$core.pragma('dart2js:noInline')
  static ServiceCheckReport getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ServiceCheckReport>(create);
  static ServiceCheckReport? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get tag => $_getSZ(0);
  @$pb.TagNumber(1)
  set tag($core.String v) { $_setString(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasTag() => $_has(0);
  @$pb.TagNumber(1)
  void clearTag() => clearField(1);

  @$pb.TagNumber(2)
  $core.List<ServiceCheckResult> get results => $_getList(1);

  @$pb.TagNumber(3)
  $core.bool get done => $_getBF(2);
  @$pb.TagNumber(3)
  set done($core.bool v) { $_setBool(2, v); }
  @$pb.TagNumber(3)
  $core.bool hasDone() => $_has(2);
  @$pb.TagNumber(3)
  void clearDone() => clearField(3);

  @$pb.TagNumber(4)
  $core.String get ip => $_getSZ(3);
  @$pb.TagNumber(4)
  set ip($core.String v) { $_setString(3, v); }
  @$pb.TagNumber(4)
  $core.bool hasIp() => $_has(3);
  @$pb.TagNumber(4)
  void clearIp() => clearField(4);

  @$pb.TagNumber(5)
  ServiceCheckAddress get address => $_getN(4);
  @$pb.TagNumber(5)
  set address(ServiceCheckAddress v) { setField(5, v); }
  @$pb.TagNumber(5)
  $core.bool hasAddress() => $_has(4);
  @$pb.TagNumber(5)
  void clearAddress() => clearField(5);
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
    final $result = create();
    if (ip != null) {
      $result.ip = ip;
    }
    if (countryCode != null) {
      $result.countryCode = countryCode;
    }
    if (country != null) {
      $result.country = country;
    }
    if (region != null) {
      $result.region = region;
    }
    if (city != null) {
      $result.city = city;
    }
    if (asn != null) {
      $result.asn = asn;
    }
    if (org != null) {
      $result.org = org;
    }
    if (isp != null) {
      $result.isp = isp;
    }
    if (timezone != null) {
      $result.timezone = timezone;
    }
    if (latitude != null) {
      $result.latitude = latitude;
    }
    if (longitude != null) {
      $result.longitude = longitude;
    }
    if (datacenter != null) {
      $result.datacenter = datacenter;
    }
    if (vpn != null) {
      $result.vpn = vpn;
    }
    if (proxy != null) {
      $result.proxy = proxy;
    }
    if (tor != null) {
      $result.tor = tor;
    }
    if (mobile != null) {
      $result.mobile = mobile;
    }
    if (riskScore != null) {
      $result.riskScore = riskScore;
    }
    if (source != null) {
      $result.source = source;
    }
    return $result;
  }
  ServiceCheckAddress._() : super();
  factory ServiceCheckAddress.fromBuffer($core.List<$core.int> i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromBuffer(i, r);
  factory ServiceCheckAddress.fromJson($core.String i, [$pb.ExtensionRegistry r = $pb.ExtensionRegistry.EMPTY]) => create()..mergeFromJson(i, r);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(_omitMessageNames ? '' : 'ServiceCheckAddress', package: const $pb.PackageName(_omitMessageNames ? '' : 'hcore'), createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'ip')
    ..aOS(2, _omitFieldNames ? '' : 'countryCode')
    ..aOS(3, _omitFieldNames ? '' : 'country')
    ..aOS(4, _omitFieldNames ? '' : 'region')
    ..aOS(5, _omitFieldNames ? '' : 'city')
    ..aOS(6, _omitFieldNames ? '' : 'asn')
    ..aOS(7, _omitFieldNames ? '' : 'org')
    ..aOS(8, _omitFieldNames ? '' : 'isp')
    ..aOS(9, _omitFieldNames ? '' : 'timezone')
    ..a<$core.double>(10, _omitFieldNames ? '' : 'latitude', $pb.PbFieldType.OD)
    ..a<$core.double>(11, _omitFieldNames ? '' : 'longitude', $pb.PbFieldType.OD)
    ..aOB(12, _omitFieldNames ? '' : 'datacenter')
    ..aOB(13, _omitFieldNames ? '' : 'vpn')
    ..aOB(14, _omitFieldNames ? '' : 'proxy')
    ..aOB(15, _omitFieldNames ? '' : 'tor')
    ..aOB(16, _omitFieldNames ? '' : 'mobile')
    ..a<$core.int>(17, _omitFieldNames ? '' : 'riskScore', $pb.PbFieldType.O3)
    ..aOS(18, _omitFieldNames ? '' : 'source')
    ..hasRequiredFields = false
  ;

  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.deepCopy] instead. '
  'Will be removed in next major version')
  ServiceCheckAddress clone() => ServiceCheckAddress()..mergeFromMessage(this);
  @$core.Deprecated(
  'Using this can add significant overhead to your binary. '
  'Use [GeneratedMessageGenericExtensions.rebuild] instead. '
  'Will be removed in next major version')
  ServiceCheckAddress copyWith(void Function(ServiceCheckAddress) updates) => super.copyWith((message) => updates(message as ServiceCheckAddress)) as ServiceCheckAddress;

  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static ServiceCheckAddress create() => ServiceCheckAddress._();
  ServiceCheckAddress createEmptyInstance() => create();
  static $pb.PbList<ServiceCheckAddress> createRepeated() => $pb.PbList<ServiceCheckAddress>();
  @$core.pragma('dart2js:noInline')
  static ServiceCheckAddress getDefault() => _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<ServiceCheckAddress>(create);
  static ServiceCheckAddress? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get ip => $_getSZ(0);
  @$pb.TagNumber(1)
  set ip($core.String v) { $_setString(0, v); }
  @$pb.TagNumber(1)
  $core.bool hasIp() => $_has(0);
  @$pb.TagNumber(1)
  void clearIp() => clearField(1);

  @$pb.TagNumber(2)
  $core.String get countryCode => $_getSZ(1);
  @$pb.TagNumber(2)
  set countryCode($core.String v) { $_setString(1, v); }
  @$pb.TagNumber(2)
  $core.bool hasCountryCode() => $_has(1);
  @$pb.TagNumber(2)
  void clearCountryCode() => clearField(2);

  @$pb.TagNumber(3)
  $core.String get country => $_getSZ(2);
  @$pb.TagNumber(3)
  set country($core.String v) { $_setString(2, v); }
  @$pb.TagNumber(3)
  $core.bool hasCountry() => $_has(2);
  @$pb.TagNumber(3)
  void clearCountry() => clearField(3);

  @$pb.TagNumber(4)
  $core.String get region => $_getSZ(3);
  @$pb.TagNumber(4)
  set region($core.String v) { $_setString(3, v); }
  @$pb.TagNumber(4)
  $core.bool hasRegion() => $_has(3);
  @$pb.TagNumber(4)
  void clearRegion() => clearField(4);

  @$pb.TagNumber(5)
  $core.String get city => $_getSZ(4);
  @$pb.TagNumber(5)
  set city($core.String v) { $_setString(4, v); }
  @$pb.TagNumber(5)
  $core.bool hasCity() => $_has(4);
  @$pb.TagNumber(5)
  void clearCity() => clearField(5);

  @$pb.TagNumber(6)
  $core.String get asn => $_getSZ(5);
  @$pb.TagNumber(6)
  set asn($core.String v) { $_setString(5, v); }
  @$pb.TagNumber(6)
  $core.bool hasAsn() => $_has(5);
  @$pb.TagNumber(6)
  void clearAsn() => clearField(6);

  @$pb.TagNumber(7)
  $core.String get org => $_getSZ(6);
  @$pb.TagNumber(7)
  set org($core.String v) { $_setString(6, v); }
  @$pb.TagNumber(7)
  $core.bool hasOrg() => $_has(6);
  @$pb.TagNumber(7)
  void clearOrg() => clearField(7);

  @$pb.TagNumber(8)
  $core.String get isp => $_getSZ(7);
  @$pb.TagNumber(8)
  set isp($core.String v) { $_setString(7, v); }
  @$pb.TagNumber(8)
  $core.bool hasIsp() => $_has(7);
  @$pb.TagNumber(8)
  void clearIsp() => clearField(8);

  @$pb.TagNumber(9)
  $core.String get timezone => $_getSZ(8);
  @$pb.TagNumber(9)
  set timezone($core.String v) { $_setString(8, v); }
  @$pb.TagNumber(9)
  $core.bool hasTimezone() => $_has(8);
  @$pb.TagNumber(9)
  void clearTimezone() => clearField(9);

  @$pb.TagNumber(10)
  $core.double get latitude => $_getN(9);
  @$pb.TagNumber(10)
  set latitude($core.double v) { $_setDouble(9, v); }
  @$pb.TagNumber(10)
  $core.bool hasLatitude() => $_has(9);
  @$pb.TagNumber(10)
  void clearLatitude() => clearField(10);

  @$pb.TagNumber(11)
  $core.double get longitude => $_getN(10);
  @$pb.TagNumber(11)
  set longitude($core.double v) { $_setDouble(10, v); }
  @$pb.TagNumber(11)
  $core.bool hasLongitude() => $_has(10);
  @$pb.TagNumber(11)
  void clearLongitude() => clearField(11);

  @$pb.TagNumber(12)
  $core.bool get datacenter => $_getBF(11);
  @$pb.TagNumber(12)
  set datacenter($core.bool v) { $_setBool(11, v); }
  @$pb.TagNumber(12)
  $core.bool hasDatacenter() => $_has(11);
  @$pb.TagNumber(12)
  void clearDatacenter() => clearField(12);

  @$pb.TagNumber(13)
  $core.bool get vpn => $_getBF(12);
  @$pb.TagNumber(13)
  set vpn($core.bool v) { $_setBool(12, v); }
  @$pb.TagNumber(13)
  $core.bool hasVpn() => $_has(12);
  @$pb.TagNumber(13)
  void clearVpn() => clearField(13);

  @$pb.TagNumber(14)
  $core.bool get proxy => $_getBF(13);
  @$pb.TagNumber(14)
  set proxy($core.bool v) { $_setBool(13, v); }
  @$pb.TagNumber(14)
  $core.bool hasProxy() => $_has(13);
  @$pb.TagNumber(14)
  void clearProxy() => clearField(14);

  @$pb.TagNumber(15)
  $core.bool get tor => $_getBF(14);
  @$pb.TagNumber(15)
  set tor($core.bool v) { $_setBool(14, v); }
  @$pb.TagNumber(15)
  $core.bool hasTor() => $_has(14);
  @$pb.TagNumber(15)
  void clearTor() => clearField(15);

  @$pb.TagNumber(16)
  $core.bool get mobile => $_getBF(15);
  @$pb.TagNumber(16)
  set mobile($core.bool v) { $_setBool(15, v); }
  @$pb.TagNumber(16)
  $core.bool hasMobile() => $_has(15);
  @$pb.TagNumber(16)
  void clearMobile() => clearField(16);

  @$pb.TagNumber(17)
  $core.int get riskScore => $_getIZ(16);
  @$pb.TagNumber(17)
  set riskScore($core.int v) { $_setSignedInt32(16, v); }
  @$pb.TagNumber(17)
  $core.bool hasRiskScore() => $_has(16);
  @$pb.TagNumber(17)
  void clearRiskScore() => clearField(17);

  @$pb.TagNumber(18)
  $core.String get source => $_getSZ(17);
  @$pb.TagNumber(18)
  set source($core.String v) { $_setString(17, v); }
  @$pb.TagNumber(18)
  $core.bool hasSource() => $_has(17);
  @$pb.TagNumber(18)
  void clearSource() => clearField(18);
}


const _omitFieldNames = $core.bool.fromEnvironment('protobuf.omit_field_names');
const _omitMessageNames = $core.bool.fromEnvironment('protobuf.omit_message_names');
