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

import 'package:protobuf/protobuf.dart' as $pb;

/// The lifecycle is owned by the core: STOPPED -> STARTING -> WAITING -> STARTED, and STOPPING
/// from any running state. A start is accepted only from STOPPED. While the core runs, its
/// monitoring moves it between WAITING, STARTED and NO_AVAILABLE_PROXIES.
class CoreStates extends $pb.ProtobufEnum {
  static const CoreStates STOPPED =
      CoreStates._(0, _omitEnumNames ? '' : 'STOPPED');

  /// the background core is starting up completely
  static const CoreStates STARTING =
      CoreStates._(1, _omitEnumNames ? '' : 'STARTING');

  /// the core is up and at least one proxy has a positive ping; a lost ping moves it back to
  /// WAITING
  static const CoreStates STARTED =
      CoreStates._(2, _omitEnumNames ? '' : 'STARTED');

  /// a stop was requested: reported at once, and every queued start is dropped
  static const CoreStates STOPPING =
      CoreStates._(3, _omitEnumNames ? '' : 'STOPPING');

  /// the running core is applying a new config (HotReload); traffic keeps flowing
  static const CoreStates HOT_RELOADING =
      CoreStates._(4, _omitEnumNames ? '' : 'HOT_RELOADING');

  /// the core is up and no proxy has a ping yet (not tested, or the ping was lost); a positive
  /// ping moves it to STARTED
  static const CoreStates WAITING =
      CoreStates._(5, _omitEnumNames ? '' : 'WAITING');

  /// the core is up and every proxy was tested and timed out; not an error, a positive ping
  /// moves it to STARTED
  static const CoreStates NO_AVAILABLE_PROXIES =
      CoreStates._(6, _omitEnumNames ? '' : 'NO_AVAILABLE_PROXIES');

  static const $core.List<CoreStates> values = <CoreStates>[
    STOPPED,
    STARTING,
    STARTED,
    STOPPING,
    HOT_RELOADING,
    WAITING,
    NO_AVAILABLE_PROXIES,
  ];

  static final $core.List<CoreStates?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 6);
  static CoreStates? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const CoreStates._(super.value, super.name);
}

class MessageType extends $pb.ProtobufEnum {
  static const MessageType EMPTY =
      MessageType._(0, _omitEnumNames ? '' : 'EMPTY');
  static const MessageType EMPTY_CONFIGURATION =
      MessageType._(1, _omitEnumNames ? '' : 'EMPTY_CONFIGURATION');
  static const MessageType START_COMMAND_SERVER =
      MessageType._(2, _omitEnumNames ? '' : 'START_COMMAND_SERVER');
  static const MessageType CREATE_SERVICE =
      MessageType._(3, _omitEnumNames ? '' : 'CREATE_SERVICE');
  static const MessageType START_SERVICE =
      MessageType._(4, _omitEnumNames ? '' : 'START_SERVICE');
  static const MessageType UNEXPECTED_ERROR =
      MessageType._(5, _omitEnumNames ? '' : 'UNEXPECTED_ERROR');
  static const MessageType ALREADY_STARTED =
      MessageType._(6, _omitEnumNames ? '' : 'ALREADY_STARTED');
  static const MessageType ALREADY_STOPPED =
      MessageType._(7, _omitEnumNames ? '' : 'ALREADY_STOPPED');
  static const MessageType INSTANCE_NOT_FOUND =
      MessageType._(8, _omitEnumNames ? '' : 'INSTANCE_NOT_FOUND');
  static const MessageType INSTANCE_NOT_STOPPED =
      MessageType._(9, _omitEnumNames ? '' : 'INSTANCE_NOT_STOPPED');
  static const MessageType INSTANCE_NOT_STARTED =
      MessageType._(10, _omitEnumNames ? '' : 'INSTANCE_NOT_STARTED');
  static const MessageType ERROR_BUILDING_CONFIG =
      MessageType._(11, _omitEnumNames ? '' : 'ERROR_BUILDING_CONFIG');
  static const MessageType ERROR_PARSING_CONFIG =
      MessageType._(12, _omitEnumNames ? '' : 'ERROR_PARSING_CONFIG');
  static const MessageType ERROR_READING_CONFIG =
      MessageType._(13, _omitEnumNames ? '' : 'ERROR_READING_CONFIG');
  static const MessageType ERROR_EXTENSION =
      MessageType._(14, _omitEnumNames ? '' : 'ERROR_EXTENSION');

  /// HotReload could not apply the config (e.g. the TUN inbound changed); the running core is
  /// unchanged, restart it to apply the config
  static const MessageType HOT_RELOAD_FAILED =
      MessageType._(15, _omitEnumNames ? '' : 'HOT_RELOAD_FAILED');

  /// With NO_AVAILABLE_PROXIES, on Windows in VPN mode: IPv4 forwarding is on for the network adapter
  /// the core's connections leave by (its name is the message), so Windows sends them back into the
  /// VPN. DisableEgressForwarding turns it off.
  static const MessageType EGRESS_FORWARDING_ON =
      MessageType._(16, _omitEnumNames ? '' : 'EGRESS_FORWARDING_ON');

  static const $core.List<MessageType> values = <MessageType>[
    EMPTY,
    EMPTY_CONFIGURATION,
    START_COMMAND_SERVER,
    CREATE_SERVICE,
    START_SERVICE,
    UNEXPECTED_ERROR,
    ALREADY_STARTED,
    ALREADY_STOPPED,
    INSTANCE_NOT_FOUND,
    INSTANCE_NOT_STOPPED,
    INSTANCE_NOT_STARTED,
    ERROR_BUILDING_CONFIG,
    ERROR_PARSING_CONFIG,
    ERROR_READING_CONFIG,
    ERROR_EXTENSION,
    HOT_RELOAD_FAILED,
    EGRESS_FORWARDING_ON,
  ];

  static final $core.List<MessageType?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 16);
  static MessageType? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const MessageType._(super.value, super.name);
}

class SetupMode extends $pb.ProtobufEnum {
  static const SetupMode OLD = SetupMode._(0, _omitEnumNames ? '' : 'OLD');
  static const SetupMode GRPC_NORMAL =
      SetupMode._(1, _omitEnumNames ? '' : 'GRPC_NORMAL');
  static const SetupMode GRPC_BACKGROUND =
      SetupMode._(2, _omitEnumNames ? '' : 'GRPC_BACKGROUND');
  static const SetupMode GRPC_NORMAL_INSECURE =
      SetupMode._(3, _omitEnumNames ? '' : 'GRPC_NORMAL_INSECURE');
  static const SetupMode GRPC_BACKGROUND_INSECURE =
      SetupMode._(4, _omitEnumNames ? '' : 'GRPC_BACKGROUND_INSECURE');

  static const $core.List<SetupMode> values = <SetupMode>[
    OLD,
    GRPC_NORMAL,
    GRPC_BACKGROUND,
    GRPC_NORMAL_INSECURE,
    GRPC_BACKGROUND_INSECURE,
  ];

  static final $core.List<SetupMode?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 4);
  static SetupMode? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const SetupMode._(super.value, super.name);
}

/// Connection state of an outbound or endpoint (mirrors adapter.Status).
class Status extends $pb.ProtobufEnum {
  static const Status READY = Status._(0, _omitEnumNames ? '' : 'READY');
  static const Status CONNECTING =
      Status._(1, _omitEnumNames ? '' : 'CONNECTING');
  static const Status RECONNECTING =
      Status._(2, _omitEnumNames ? '' : 'RECONNECTING');
  static const Status SEARCHING =
      Status._(3, _omitEnumNames ? '' : 'SEARCHING');
  static const Status FAILED = Status._(4, _omitEnumNames ? '' : 'FAILED');
  static const Status REGISTERING =
      Status._(5, _omitEnumNames ? '' : 'REGISTERING');

  static const $core.List<Status> values = <Status>[
    READY,
    CONNECTING,
    RECONNECTING,
    SEARCHING,
    FAILED,
    REGISTERING,
  ];

  static final $core.List<Status?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 5);
  static Status? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const Status._(super.value, super.name);
}

/// How a profile's content is protected (config encryption with the app key).
class Protection extends $pb.ProtobufEnum {
  static const Protection PROTECTION_NONE =
      Protection._(0, _omitEnumNames ? '' : 'PROTECTION_NONE');

  /// sensitive values are "enc:..." strings; the rest is readable and editable
  static const Protection PROTECTION_FIELDS =
      Protection._(1, _omitEnumNames ? '' : 'PROTECTION_FIELDS');

  /// the whole content is encrypted: no edit, no share, not written in plain anywhere
  static const Protection PROTECTION_FULL =
      Protection._(2, _omitEnumNames ? '' : 'PROTECTION_FULL');

  static const $core.List<Protection> values = <Protection>[
    PROTECTION_NONE,
    PROTECTION_FIELDS,
    PROTECTION_FULL,
  ];

  static final $core.List<Protection?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static Protection? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const Protection._(super.value, super.name);
}

class EncodifyStatus extends $pb.ProtobufEnum {
  static const EncodifyStatus ENCODIFY_NOT_ENCODED =
      EncodifyStatus._(0, _omitEnumNames ? '' : 'ENCODIFY_NOT_ENCODED');
  static const EncodifyStatus ENCODIFY_DECODED =
      EncodifyStatus._(1, _omitEnumNames ? '' : 'ENCODIFY_DECODED');
  static const EncodifyStatus ENCODIFY_NEED_PASSWORD =
      EncodifyStatus._(2, _omitEnumNames ? '' : 'ENCODIFY_NEED_PASSWORD');

  static const $core.List<EncodifyStatus> values = <EncodifyStatus>[
    ENCODIFY_NOT_ENCODED,
    ENCODIFY_DECODED,
    ENCODIFY_NEED_PASSWORD,
  ];

  static final $core.List<EncodifyStatus?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static EncodifyStatus? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const EncodifyStatus._(super.value, super.name);
}

class LogLevel extends $pb.ProtobufEnum {
  static const LogLevel TRACE = LogLevel._(0, _omitEnumNames ? '' : 'TRACE');
  static const LogLevel DEBUG = LogLevel._(1, _omitEnumNames ? '' : 'DEBUG');
  static const LogLevel INFO = LogLevel._(2, _omitEnumNames ? '' : 'INFO');
  static const LogLevel WARNING =
      LogLevel._(3, _omitEnumNames ? '' : 'WARNING');
  static const LogLevel ERROR = LogLevel._(4, _omitEnumNames ? '' : 'ERROR');
  static const LogLevel FATAL = LogLevel._(5, _omitEnumNames ? '' : 'FATAL');

  static const $core.List<LogLevel> values = <LogLevel>[
    TRACE,
    DEBUG,
    INFO,
    WARNING,
    ERROR,
    FATAL,
  ];

  static final $core.List<LogLevel?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 5);
  static LogLevel? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const LogLevel._(super.value, super.name);
}

class LogType extends $pb.ProtobufEnum {
  static const LogType CORE = LogType._(0, _omitEnumNames ? '' : 'CORE');
  static const LogType SERVICE = LogType._(1, _omitEnumNames ? '' : 'SERVICE');
  static const LogType CONFIG = LogType._(2, _omitEnumNames ? '' : 'CONFIG');
  static const LogType SINGBOX = LogType._(3, _omitEnumNames ? '' : 'SINGBOX');

  static const $core.List<LogType> values = <LogType>[
    CORE,
    SERVICE,
    CONFIG,
    SINGBOX,
  ];

  static final $core.List<LogType?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 3);
  static LogType? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const LogType._(super.value, super.name);
}

class AdminPreference extends $pb.ProtobufEnum {
  static const AdminPreference ADMIN_PREFERENCE_UNSET =
      AdminPreference._(0, _omitEnumNames ? '' : 'ADMIN_PREFERENCE_UNSET');
  static const AdminPreference ADMIN_PREFERENCE_PREFER_ADMIN =
      AdminPreference._(
          1, _omitEnumNames ? '' : 'ADMIN_PREFERENCE_PREFER_ADMIN');
  static const AdminPreference ADMIN_PREFERENCE_PREFER_NO_ADMIN =
      AdminPreference._(
          2, _omitEnumNames ? '' : 'ADMIN_PREFERENCE_PREFER_NO_ADMIN');

  static const $core.List<AdminPreference> values = <AdminPreference>[
    ADMIN_PREFERENCE_UNSET,
    ADMIN_PREFERENCE_PREFER_ADMIN,
    ADMIN_PREFERENCE_PREFER_NO_ADMIN,
  ];

  static final $core.List<AdminPreference?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static AdminPreference? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const AdminPreference._(super.value, super.name);
}

class AdminBgServiceDecision extends $pb.ProtobufEnum {
  static const AdminBgServiceDecision ADMIN_BG_SERVICE_NO =
      AdminBgServiceDecision._(0, _omitEnumNames ? '' : 'ADMIN_BG_SERVICE_NO');
  static const AdminBgServiceDecision ADMIN_BG_SERVICE_ALREADY_CONNECTED =
      AdminBgServiceDecision._(
          1, _omitEnumNames ? '' : 'ADMIN_BG_SERVICE_ALREADY_CONNECTED');
  static const AdminBgServiceDecision ADMIN_BG_SERVICE_NEEDS_ADMIN =
      AdminBgServiceDecision._(
          2, _omitEnumNames ? '' : 'ADMIN_BG_SERVICE_NEEDS_ADMIN');
  static const AdminBgServiceDecision
      ADMIN_BG_SERVICE_OPTIONAL_PROXY_NEED_ADMIN = AdminBgServiceDecision._(3,
          _omitEnumNames ? '' : 'ADMIN_BG_SERVICE_OPTIONAL_PROXY_NEED_ADMIN');

  static const $core.List<AdminBgServiceDecision> values =
      <AdminBgServiceDecision>[
    ADMIN_BG_SERVICE_NO,
    ADMIN_BG_SERVICE_ALREADY_CONNECTED,
    ADMIN_BG_SERVICE_NEEDS_ADMIN,
    ADMIN_BG_SERVICE_OPTIONAL_PROXY_NEED_ADMIN,
  ];

  static final $core.List<AdminBgServiceDecision?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 3);
  static AdminBgServiceDecision? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const AdminBgServiceDecision._(super.value, super.name);
}

class EnsureAdminBgServiceProgress extends $pb.ProtobufEnum {
  static const EnsureAdminBgServiceProgress
      ENSURE_ADMIN_BG_WAITING_FOR_ELEVATION = EnsureAdminBgServiceProgress._(
          0, _omitEnumNames ? '' : 'ENSURE_ADMIN_BG_WAITING_FOR_ELEVATION');
  static const EnsureAdminBgServiceProgress ENSURE_ADMIN_BG_SERVICE_STARTING =
      EnsureAdminBgServiceProgress._(
          1, _omitEnumNames ? '' : 'ENSURE_ADMIN_BG_SERVICE_STARTING');
  static const EnsureAdminBgServiceProgress ENSURE_ADMIN_BG_SERVICE_CONNECTED =
      EnsureAdminBgServiceProgress._(
          2, _omitEnumNames ? '' : 'ENSURE_ADMIN_BG_SERVICE_CONNECTED');
  static const EnsureAdminBgServiceProgress
      ENSURE_ADMIN_BG_FAILED_PERMISSION_DENIED = EnsureAdminBgServiceProgress._(
          3, _omitEnumNames ? '' : 'ENSURE_ADMIN_BG_FAILED_PERMISSION_DENIED');
  static const EnsureAdminBgServiceProgress ENSURE_ADMIN_BG_FAILED_OTHER =
      EnsureAdminBgServiceProgress._(
          4, _omitEnumNames ? '' : 'ENSURE_ADMIN_BG_FAILED_OTHER');

  static const $core.List<EnsureAdminBgServiceProgress> values =
      <EnsureAdminBgServiceProgress>[
    ENSURE_ADMIN_BG_WAITING_FOR_ELEVATION,
    ENSURE_ADMIN_BG_SERVICE_STARTING,
    ENSURE_ADMIN_BG_SERVICE_CONNECTED,
    ENSURE_ADMIN_BG_FAILED_PERMISSION_DENIED,
    ENSURE_ADMIN_BG_FAILED_OTHER,
  ];

  static final $core.List<EnsureAdminBgServiceProgress?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 4);
  static EnsureAdminBgServiceProgress? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const EnsureAdminBgServiceProgress._(super.value, super.name);
}

/// Why a download got no answer from the server, for the app to tell the user what to try.
class FetchUrlError extends $pb.ProtobufEnum {
  static const FetchUrlError FETCH_URL_ERROR_NONE =
      FetchUrlError._(0, _omitEnumNames ? '' : 'FETCH_URL_ERROR_NONE');

  /// no answer in time: the server is down, or the network drops its packets
  static const FetchUrlError FETCH_URL_ERROR_TIMEOUT =
      FetchUrlError._(1, _omitEnumNames ? '' : 'FETCH_URL_ERROR_TIMEOUT');

  /// the server's name was not found
  static const FetchUrlError FETCH_URL_ERROR_DNS =
      FetchUrlError._(2, _omitEnumNames ? '' : 'FETCH_URL_ERROR_DNS');

  /// nothing listens at the server's address and port
  static const FetchUrlError FETCH_URL_ERROR_REFUSED =
      FetchUrlError._(3, _omitEnumNames ? '' : 'FETCH_URL_ERROR_REFUSED');

  /// the connection was cut while it was set up, often by a filter
  static const FetchUrlError FETCH_URL_ERROR_RESET =
      FetchUrlError._(4, _omitEnumNames ? '' : 'FETCH_URL_ERROR_RESET');

  /// the device has no route to the server: it is offline
  static const FetchUrlError FETCH_URL_ERROR_UNREACHABLE =
      FetchUrlError._(5, _omitEnumNames ? '' : 'FETCH_URL_ERROR_UNREACHABLE');

  /// the TLS handshake failed
  static const FetchUrlError FETCH_URL_ERROR_TLS =
      FetchUrlError._(6, _omitEnumNames ? '' : 'FETCH_URL_ERROR_TLS');

  /// the server's certificate is not valid for it
  static const FetchUrlError FETCH_URL_ERROR_CERTIFICATE =
      FetchUrlError._(7, _omitEnumNames ? '' : 'FETCH_URL_ERROR_CERTIFICATE');
  static const FetchUrlError FETCH_URL_ERROR_OTHER =
      FetchUrlError._(8, _omitEnumNames ? '' : 'FETCH_URL_ERROR_OTHER');

  /// the body is over the 16 MiB limit
  static const FetchUrlError FETCH_URL_ERROR_TOO_LARGE =
      FetchUrlError._(9, _omitEnumNames ? '' : 'FETCH_URL_ERROR_TOO_LARGE');

  static const $core.List<FetchUrlError> values = <FetchUrlError>[
    FETCH_URL_ERROR_NONE,
    FETCH_URL_ERROR_TIMEOUT,
    FETCH_URL_ERROR_DNS,
    FETCH_URL_ERROR_REFUSED,
    FETCH_URL_ERROR_RESET,
    FETCH_URL_ERROR_UNREACHABLE,
    FETCH_URL_ERROR_TLS,
    FETCH_URL_ERROR_CERTIFICATE,
    FETCH_URL_ERROR_OTHER,
    FETCH_URL_ERROR_TOO_LARGE,
  ];

  static final $core.List<FetchUrlError?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 9);
  static FetchUrlError? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const FetchUrlError._(super.value, super.name);
}

class ServiceCategory extends $pb.ProtobufEnum {
  static const ServiceCategory SERVICE_CATEGORY_AI =
      ServiceCategory._(0, _omitEnumNames ? '' : 'SERVICE_CATEGORY_AI');
  static const ServiceCategory SERVICE_CATEGORY_STREAMING =
      ServiceCategory._(1, _omitEnumNames ? '' : 'SERVICE_CATEGORY_STREAMING');
  static const ServiceCategory SERVICE_CATEGORY_SOCIAL =
      ServiceCategory._(2, _omitEnumNames ? '' : 'SERVICE_CATEGORY_SOCIAL');

  /// whether sites take the proxy's address for a bot or a proxy
  static const ServiceCategory SERVICE_CATEGORY_IP_REPUTATION =
      ServiceCategory._(
          3, _omitEnumNames ? '' : 'SERVICE_CATEGORY_IP_REPUTATION');

  static const $core.List<ServiceCategory> values = <ServiceCategory>[
    SERVICE_CATEGORY_AI,
    SERVICE_CATEGORY_STREAMING,
    SERVICE_CATEGORY_SOCIAL,
    SERVICE_CATEGORY_IP_REPUTATION,
  ];

  static final $core.List<ServiceCategory?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 3);
  static ServiceCategory? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const ServiceCategory._(super.value, super.name);
}

class ServiceStatus extends $pb.ProtobufEnum {
  static const ServiceStatus SERVICE_STATUS_CHECKING =
      ServiceStatus._(0, _omitEnumNames ? '' : 'SERVICE_STATUS_CHECKING');
  static const ServiceStatus SERVICE_STATUS_AVAILABLE =
      ServiceStatus._(1, _omitEnumNames ? '' : 'SERVICE_STATUS_AVAILABLE');

  /// works in part: Netflix originals only, a datacenter address
  static const ServiceStatus SERVICE_STATUS_PARTIAL =
      ServiceStatus._(2, _omitEnumNames ? '' : 'SERVICE_STATUS_PARTIAL');

  /// the service refuses the proxy's region or address
  static const ServiceStatus SERVICE_STATUS_BLOCKED =
      ServiceStatus._(3, _omitEnumNames ? '' : 'SERVICE_STATUS_BLOCKED');

  /// it answered in a way the check does not know
  static const ServiceStatus SERVICE_STATUS_UNKNOWN =
      ServiceStatus._(4, _omitEnumNames ? '' : 'SERVICE_STATUS_UNKNOWN');

  /// no answer through the proxy
  static const ServiceStatus SERVICE_STATUS_FAILED =
      ServiceStatus._(5, _omitEnumNames ? '' : 'SERVICE_STATUS_FAILED');

  static const $core.List<ServiceStatus> values = <ServiceStatus>[
    SERVICE_STATUS_CHECKING,
    SERVICE_STATUS_AVAILABLE,
    SERVICE_STATUS_PARTIAL,
    SERVICE_STATUS_BLOCKED,
    SERVICE_STATUS_UNKNOWN,
    SERVICE_STATUS_FAILED,
  ];

  static final $core.List<ServiceStatus?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 5);
  static ServiceStatus? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const ServiceStatus._(super.value, super.name);
}

/// One check of NetworkCheck.
class NetworkCheckId extends $pb.ProtobufEnum {
  /// a plain HTTP request that the server answers with 204; another answer is a login page or a filter
  static const NetworkCheckId NETWORK_CHECK_HTTP =
      NetworkCheckId._(0, _omitEnumNames ? '' : 'NETWORK_CHECK_HTTP');

  /// a name looked up with the device's own DNS servers, the way DNS tunnels reach their server
  static const NetworkCheckId NETWORK_CHECK_SYSTEM_DNS =
      NetworkCheckId._(1, _omitEnumNames ? '' : 'NETWORK_CHECK_SYSTEM_DNS');

  /// a name looked up over UDP port 53 at public resolvers; an answer in 10.10.34.0/24 was injected
  static const NetworkCheckId NETWORK_CHECK_UDP_DNS =
      NetworkCheckId._(2, _omitEnumNames ? '' : 'NETWORK_CHECK_UDP_DNS');

  /// a TLS handshake, with the ClientHello of Chrome, to a few well known sites
  static const NetworkCheckId NETWORK_CHECK_TLS =
      NetworkCheckId._(3, _omitEnumNames ? '' : 'NETWORK_CHECK_TLS');

  /// a QUIC handshake (UDP) to a few well known sites
  static const NetworkCheckId NETWORK_CHECK_QUIC =
      NetworkCheckId._(4, _omitEnumNames ? '' : 'NETWORK_CHECK_QUIC');

  /// a TCP connection to public IPv6 addresses
  static const NetworkCheckId NETWORK_CHECK_IPV6 =
      NetworkCheckId._(5, _omitEnumNames ? '' : 'NETWORK_CHECK_IPV6');

  static const $core.List<NetworkCheckId> values = <NetworkCheckId>[
    NETWORK_CHECK_HTTP,
    NETWORK_CHECK_SYSTEM_DNS,
    NETWORK_CHECK_UDP_DNS,
    NETWORK_CHECK_TLS,
    NETWORK_CHECK_QUIC,
    NETWORK_CHECK_IPV6,
  ];

  static final $core.List<NetworkCheckId?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 5);
  static NetworkCheckId? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const NetworkCheckId._(super.value, super.name);
}

class NetworkCheckStatus extends $pb.ProtobufEnum {
  static const NetworkCheckStatus NETWORK_CHECK_STATUS_CHECKING =
      NetworkCheckStatus._(
          0, _omitEnumNames ? '' : 'NETWORK_CHECK_STATUS_CHECKING');

  /// every target answered as it should
  static const NetworkCheckStatus NETWORK_CHECK_STATUS_OK =
      NetworkCheckStatus._(1, _omitEnumNames ? '' : 'NETWORK_CHECK_STATUS_OK');

  /// some targets answered as they should, or some answered in a wrong way (a login page, an
  /// injected DNS answer, a certificate that is not the site's)
  static const NetworkCheckStatus NETWORK_CHECK_STATUS_PARTIAL =
      NetworkCheckStatus._(
          2, _omitEnumNames ? '' : 'NETWORK_CHECK_STATUS_PARTIAL');

  /// no target answered
  static const NetworkCheckStatus NETWORK_CHECK_STATUS_FAILED =
      NetworkCheckStatus._(
          3, _omitEnumNames ? '' : 'NETWORK_CHECK_STATUS_FAILED');

  static const $core.List<NetworkCheckStatus> values = <NetworkCheckStatus>[
    NETWORK_CHECK_STATUS_CHECKING,
    NETWORK_CHECK_STATUS_OK,
    NETWORK_CHECK_STATUS_PARTIAL,
    NETWORK_CHECK_STATUS_FAILED,
  ];

  static final $core.List<NetworkCheckStatus?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 3);
  static NetworkCheckStatus? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const NetworkCheckStatus._(super.value, super.name);
}

/// What NetworkCheck found can get out, from the checks that passed.
class NetworkSuggestion extends $pb.ProtobufEnum {
  /// the checks are still running
  static const NetworkSuggestion NETWORK_SUGGESTION_UNKNOWN =
      NetworkSuggestion._(
          0, _omitEnumNames ? '' : 'NETWORK_SUGGESTION_UNKNOWN');

  /// TLS reaches every site: the network does not look filtered, any protocol should work
  static const NetworkSuggestion NETWORK_SUGGESTION_OPEN =
      NetworkSuggestion._(1, _omitEnumNames ? '' : 'NETWORK_SUGGESTION_OPEN');

  /// TLS reaches some sites: proxies over TLS (REALITY, a CDN, a fragmented ClientHello) should work
  static const NetworkSuggestion NETWORK_SUGGESTION_TLS =
      NetworkSuggestion._(2, _omitEnumNames ? '' : 'NETWORK_SUGGESTION_TLS');

  /// no TLS, but QUIC passes: protocols over UDP (Hysteria2, TUIC, WireGuard, WARP) may work
  static const NetworkSuggestion NETWORK_SUGGESTION_UDP =
      NetworkSuggestion._(3, _omitEnumNames ? '' : 'NETWORK_SUGGESTION_UDP');

  /// only DNS gets out: a DNS tunnel (DNSTT, MasterDNS, Soar) is what is left
  static const NetworkSuggestion NETWORK_SUGGESTION_DNS_TUNNEL =
      NetworkSuggestion._(
          4, _omitEnumNames ? '' : 'NETWORK_SUGGESTION_DNS_TUNNEL');

  /// plain HTTP gets a page of the network instead: sign in to the network (a hotel's Wi-Fi) first
  static const NetworkSuggestion NETWORK_SUGGESTION_CAPTIVE =
      NetworkSuggestion._(
          5, _omitEnumNames ? '' : 'NETWORK_SUGGESTION_CAPTIVE');

  /// nothing got through: the device is offline, or the network blocks everything
  static const NetworkSuggestion NETWORK_SUGGESTION_OFFLINE =
      NetworkSuggestion._(
          6, _omitEnumNames ? '' : 'NETWORK_SUGGESTION_OFFLINE');

  /// plain HTTP passes but TLS and QUIC do not: proxies without TLS (VMess or VLESS over WebSocket
  /// or HTTP on port 80, maybe behind a CDN) may work
  static const NetworkSuggestion NETWORK_SUGGESTION_PLAIN =
      NetworkSuggestion._(7, _omitEnumNames ? '' : 'NETWORK_SUGGESTION_PLAIN');

  static const $core.List<NetworkSuggestion> values = <NetworkSuggestion>[
    NETWORK_SUGGESTION_UNKNOWN,
    NETWORK_SUGGESTION_OPEN,
    NETWORK_SUGGESTION_TLS,
    NETWORK_SUGGESTION_UDP,
    NETWORK_SUGGESTION_DNS_TUNNEL,
    NETWORK_SUGGESTION_CAPTIVE,
    NETWORK_SUGGESTION_OFFLINE,
    NETWORK_SUGGESTION_PLAIN,
  ];

  static final $core.List<NetworkSuggestion?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 7);
  static NetworkSuggestion? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const NetworkSuggestion._(super.value, super.name);
}

const $core.bool _omitEnumNames =
    $core.bool.fromEnvironment('protobuf.omit_enum_names');
