// This is a generated file - do not edit.
//
// Generated from v2/hcore/hcore.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, unused_import

import 'dart:convert' as $convert;
import 'dart:core' as $core;
import 'dart:typed_data' as $typed_data;

@$core.Deprecated('Use coreStatesDescriptor instead')
const CoreStates$json = {
  '1': 'CoreStates',
  '2': [
    {'1': 'STOPPED', '2': 0},
    {'1': 'STARTING', '2': 1},
    {'1': 'STARTED', '2': 2},
    {'1': 'STOPPING', '2': 3},
    {'1': 'HOT_RELOADING', '2': 4},
    {'1': 'WAITING', '2': 5},
    {'1': 'NO_AVAILABLE_PROXIES', '2': 6},
  ],
};

/// Descriptor for `CoreStates`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List coreStatesDescriptor = $convert.base64Decode(
    'CgpDb3JlU3RhdGVzEgsKB1NUT1BQRUQQABIMCghTVEFSVElORxABEgsKB1NUQVJURUQQAhIMCg'
    'hTVE9QUElORxADEhEKDUhPVF9SRUxPQURJTkcQBBILCgdXQUlUSU5HEAUSGAoUTk9fQVZBSUxB'
    'QkxFX1BST1hJRVMQBg==');

@$core.Deprecated('Use messageTypeDescriptor instead')
const MessageType$json = {
  '1': 'MessageType',
  '2': [
    {'1': 'EMPTY', '2': 0},
    {'1': 'EMPTY_CONFIGURATION', '2': 1},
    {'1': 'START_COMMAND_SERVER', '2': 2},
    {'1': 'CREATE_SERVICE', '2': 3},
    {'1': 'START_SERVICE', '2': 4},
    {'1': 'UNEXPECTED_ERROR', '2': 5},
    {'1': 'ALREADY_STARTED', '2': 6},
    {'1': 'ALREADY_STOPPED', '2': 7},
    {'1': 'INSTANCE_NOT_FOUND', '2': 8},
    {'1': 'INSTANCE_NOT_STOPPED', '2': 9},
    {'1': 'INSTANCE_NOT_STARTED', '2': 10},
    {'1': 'ERROR_BUILDING_CONFIG', '2': 11},
    {'1': 'ERROR_PARSING_CONFIG', '2': 12},
    {'1': 'ERROR_READING_CONFIG', '2': 13},
    {'1': 'ERROR_EXTENSION', '2': 14},
    {'1': 'HOT_RELOAD_FAILED', '2': 15},
    {'1': 'EGRESS_FORWARDING_ON', '2': 16},
  ],
};

/// Descriptor for `MessageType`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List messageTypeDescriptor = $convert.base64Decode(
    'CgtNZXNzYWdlVHlwZRIJCgVFTVBUWRAAEhcKE0VNUFRZX0NPTkZJR1VSQVRJT04QARIYChRTVE'
    'FSVF9DT01NQU5EX1NFUlZFUhACEhIKDkNSRUFURV9TRVJWSUNFEAMSEQoNU1RBUlRfU0VSVklD'
    'RRAEEhQKEFVORVhQRUNURURfRVJST1IQBRITCg9BTFJFQURZX1NUQVJURUQQBhITCg9BTFJFQU'
    'RZX1NUT1BQRUQQBxIWChJJTlNUQU5DRV9OT1RfRk9VTkQQCBIYChRJTlNUQU5DRV9OT1RfU1RP'
    'UFBFRBAJEhgKFElOU1RBTkNFX05PVF9TVEFSVEVEEAoSGQoVRVJST1JfQlVJTERJTkdfQ09ORk'
    'lHEAsSGAoURVJST1JfUEFSU0lOR19DT05GSUcQDBIYChRFUlJPUl9SRUFESU5HX0NPTkZJRxAN'
    'EhMKD0VSUk9SX0VYVEVOU0lPThAOEhUKEUhPVF9SRUxPQURfRkFJTEVEEA8SGAoURUdSRVNTX0'
    'ZPUldBUkRJTkdfT04QEA==');

@$core.Deprecated('Use setupModeDescriptor instead')
const SetupMode$json = {
  '1': 'SetupMode',
  '2': [
    {'1': 'OLD', '2': 0},
    {'1': 'GRPC_NORMAL', '2': 1},
    {'1': 'GRPC_BACKGROUND', '2': 2},
    {'1': 'GRPC_NORMAL_INSECURE', '2': 3},
    {'1': 'GRPC_BACKGROUND_INSECURE', '2': 4},
  ],
};

/// Descriptor for `SetupMode`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List setupModeDescriptor = $convert.base64Decode(
    'CglTZXR1cE1vZGUSBwoDT0xEEAASDwoLR1JQQ19OT1JNQUwQARITCg9HUlBDX0JBQ0tHUk9VTk'
    'QQAhIYChRHUlBDX05PUk1BTF9JTlNFQ1VSRRADEhwKGEdSUENfQkFDS0dST1VORF9JTlNFQ1VS'
    'RRAE');

@$core.Deprecated('Use statusDescriptor instead')
const Status$json = {
  '1': 'Status',
  '2': [
    {'1': 'READY', '2': 0},
    {'1': 'CONNECTING', '2': 1},
    {'1': 'RECONNECTING', '2': 2},
    {'1': 'SEARCHING', '2': 3},
    {'1': 'FAILED', '2': 4},
    {'1': 'REGISTERING', '2': 5},
  ],
};

/// Descriptor for `Status`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List statusDescriptor = $convert.base64Decode(
    'CgZTdGF0dXMSCQoFUkVBRFkQABIOCgpDT05ORUNUSU5HEAESEAoMUkVDT05ORUNUSU5HEAISDQ'
    'oJU0VBUkNISU5HEAMSCgoGRkFJTEVEEAQSDwoLUkVHSVNURVJJTkcQBQ==');

@$core.Deprecated('Use protectionDescriptor instead')
const Protection$json = {
  '1': 'Protection',
  '2': [
    {'1': 'PROTECTION_NONE', '2': 0},
    {'1': 'PROTECTION_FIELDS', '2': 1},
    {'1': 'PROTECTION_FULL', '2': 2},
  ],
};

/// Descriptor for `Protection`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List protectionDescriptor = $convert.base64Decode(
    'CgpQcm90ZWN0aW9uEhMKD1BST1RFQ1RJT05fTk9ORRAAEhUKEVBST1RFQ1RJT05fRklFTERTEA'
    'ESEwoPUFJPVEVDVElPTl9GVUxMEAI=');

@$core.Deprecated('Use encodifyStatusDescriptor instead')
const EncodifyStatus$json = {
  '1': 'EncodifyStatus',
  '2': [
    {'1': 'ENCODIFY_NOT_ENCODED', '2': 0},
    {'1': 'ENCODIFY_DECODED', '2': 1},
    {'1': 'ENCODIFY_NEED_PASSWORD', '2': 2},
  ],
};

/// Descriptor for `EncodifyStatus`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List encodifyStatusDescriptor = $convert.base64Decode(
    'Cg5FbmNvZGlmeVN0YXR1cxIYChRFTkNPRElGWV9OT1RfRU5DT0RFRBAAEhQKEEVOQ09ESUZZX0'
    'RFQ09ERUQQARIaChZFTkNPRElGWV9ORUVEX1BBU1NXT1JEEAI=');

@$core.Deprecated('Use logLevelDescriptor instead')
const LogLevel$json = {
  '1': 'LogLevel',
  '2': [
    {'1': 'TRACE', '2': 0},
    {'1': 'DEBUG', '2': 1},
    {'1': 'INFO', '2': 2},
    {'1': 'WARNING', '2': 3},
    {'1': 'ERROR', '2': 4},
    {'1': 'FATAL', '2': 5},
  ],
};

/// Descriptor for `LogLevel`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List logLevelDescriptor = $convert.base64Decode(
    'CghMb2dMZXZlbBIJCgVUUkFDRRAAEgkKBURFQlVHEAESCAoESU5GTxACEgsKB1dBUk5JTkcQAx'
    'IJCgVFUlJPUhAEEgkKBUZBVEFMEAU=');

@$core.Deprecated('Use logTypeDescriptor instead')
const LogType$json = {
  '1': 'LogType',
  '2': [
    {'1': 'CORE', '2': 0},
    {'1': 'SERVICE', '2': 1},
    {'1': 'CONFIG', '2': 2},
    {'1': 'SINGBOX', '2': 3},
  ],
};

/// Descriptor for `LogType`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List logTypeDescriptor = $convert.base64Decode(
    'CgdMb2dUeXBlEggKBENPUkUQABILCgdTRVJWSUNFEAESCgoGQ09ORklHEAISCwoHU0lOR0JPWB'
    'AD');

@$core.Deprecated('Use adminPreferenceDescriptor instead')
const AdminPreference$json = {
  '1': 'AdminPreference',
  '2': [
    {'1': 'ADMIN_PREFERENCE_UNSET', '2': 0},
    {'1': 'ADMIN_PREFERENCE_PREFER_ADMIN', '2': 1},
    {'1': 'ADMIN_PREFERENCE_PREFER_NO_ADMIN', '2': 2},
  ],
};

/// Descriptor for `AdminPreference`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List adminPreferenceDescriptor = $convert.base64Decode(
    'Cg9BZG1pblByZWZlcmVuY2USGgoWQURNSU5fUFJFRkVSRU5DRV9VTlNFVBAAEiEKHUFETUlOX1'
    'BSRUZFUkVOQ0VfUFJFRkVSX0FETUlOEAESJAogQURNSU5fUFJFRkVSRU5DRV9QUkVGRVJfTk9f'
    'QURNSU4QAg==');

@$core.Deprecated('Use adminBgServiceDecisionDescriptor instead')
const AdminBgServiceDecision$json = {
  '1': 'AdminBgServiceDecision',
  '2': [
    {'1': 'ADMIN_BG_SERVICE_NO', '2': 0},
    {'1': 'ADMIN_BG_SERVICE_ALREADY_CONNECTED', '2': 1},
    {'1': 'ADMIN_BG_SERVICE_NEEDS_ADMIN', '2': 2},
    {'1': 'ADMIN_BG_SERVICE_OPTIONAL_PROXY_NEED_ADMIN', '2': 3},
  ],
};

/// Descriptor for `AdminBgServiceDecision`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List adminBgServiceDecisionDescriptor = $convert.base64Decode(
    'ChZBZG1pbkJnU2VydmljZURlY2lzaW9uEhcKE0FETUlOX0JHX1NFUlZJQ0VfTk8QABImCiJBRE'
    '1JTl9CR19TRVJWSUNFX0FMUkVBRFlfQ09OTkVDVEVEEAESIAocQURNSU5fQkdfU0VSVklDRV9O'
    'RUVEU19BRE1JThACEi4KKkFETUlOX0JHX1NFUlZJQ0VfT1BUSU9OQUxfUFJPWFlfTkVFRF9BRE'
    '1JThAD');

@$core.Deprecated('Use ensureAdminBgServiceProgressDescriptor instead')
const EnsureAdminBgServiceProgress$json = {
  '1': 'EnsureAdminBgServiceProgress',
  '2': [
    {'1': 'ENSURE_ADMIN_BG_WAITING_FOR_ELEVATION', '2': 0},
    {'1': 'ENSURE_ADMIN_BG_SERVICE_STARTING', '2': 1},
    {'1': 'ENSURE_ADMIN_BG_SERVICE_CONNECTED', '2': 2},
    {'1': 'ENSURE_ADMIN_BG_FAILED_PERMISSION_DENIED', '2': 3},
    {'1': 'ENSURE_ADMIN_BG_FAILED_OTHER', '2': 4},
  ],
};

/// Descriptor for `EnsureAdminBgServiceProgress`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List ensureAdminBgServiceProgressDescriptor = $convert.base64Decode(
    'ChxFbnN1cmVBZG1pbkJnU2VydmljZVByb2dyZXNzEikKJUVOU1VSRV9BRE1JTl9CR19XQUlUSU'
    '5HX0ZPUl9FTEVWQVRJT04QABIkCiBFTlNVUkVfQURNSU5fQkdfU0VSVklDRV9TVEFSVElORxAB'
    'EiUKIUVOU1VSRV9BRE1JTl9CR19TRVJWSUNFX0NPTk5FQ1RFRBACEiwKKEVOU1VSRV9BRE1JTl'
    '9CR19GQUlMRURfUEVSTUlTU0lPTl9ERU5JRUQQAxIgChxFTlNVUkVfQURNSU5fQkdfRkFJTEVE'
    'X09USEVSEAQ=');

@$core.Deprecated('Use fetchUrlErrorDescriptor instead')
const FetchUrlError$json = {
  '1': 'FetchUrlError',
  '2': [
    {'1': 'FETCH_URL_ERROR_NONE', '2': 0},
    {'1': 'FETCH_URL_ERROR_TIMEOUT', '2': 1},
    {'1': 'FETCH_URL_ERROR_DNS', '2': 2},
    {'1': 'FETCH_URL_ERROR_REFUSED', '2': 3},
    {'1': 'FETCH_URL_ERROR_RESET', '2': 4},
    {'1': 'FETCH_URL_ERROR_UNREACHABLE', '2': 5},
    {'1': 'FETCH_URL_ERROR_TLS', '2': 6},
    {'1': 'FETCH_URL_ERROR_CERTIFICATE', '2': 7},
    {'1': 'FETCH_URL_ERROR_OTHER', '2': 8},
    {'1': 'FETCH_URL_ERROR_TOO_LARGE', '2': 9},
  ],
};

/// Descriptor for `FetchUrlError`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List fetchUrlErrorDescriptor = $convert.base64Decode(
    'Cg1GZXRjaFVybEVycm9yEhgKFEZFVENIX1VSTF9FUlJPUl9OT05FEAASGwoXRkVUQ0hfVVJMX0'
    'VSUk9SX1RJTUVPVVQQARIXChNGRVRDSF9VUkxfRVJST1JfRE5TEAISGwoXRkVUQ0hfVVJMX0VS'
    'Uk9SX1JFRlVTRUQQAxIZChVGRVRDSF9VUkxfRVJST1JfUkVTRVQQBBIfChtGRVRDSF9VUkxfRV'
    'JST1JfVU5SRUFDSEFCTEUQBRIXChNGRVRDSF9VUkxfRVJST1JfVExTEAYSHwobRkVUQ0hfVVJM'
    'X0VSUk9SX0NFUlRJRklDQVRFEAcSGQoVRkVUQ0hfVVJMX0VSUk9SX09USEVSEAgSHQoZRkVUQ0'
    'hfVVJMX0VSUk9SX1RPT19MQVJHRRAJ');

@$core.Deprecated('Use serviceCategoryDescriptor instead')
const ServiceCategory$json = {
  '1': 'ServiceCategory',
  '2': [
    {'1': 'SERVICE_CATEGORY_AI', '2': 0},
    {'1': 'SERVICE_CATEGORY_STREAMING', '2': 1},
    {'1': 'SERVICE_CATEGORY_SOCIAL', '2': 2},
    {'1': 'SERVICE_CATEGORY_IP_REPUTATION', '2': 3},
  ],
};

/// Descriptor for `ServiceCategory`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List serviceCategoryDescriptor = $convert.base64Decode(
    'Cg9TZXJ2aWNlQ2F0ZWdvcnkSFwoTU0VSVklDRV9DQVRFR09SWV9BSRAAEh4KGlNFUlZJQ0VfQ0'
    'FURUdPUllfU1RSRUFNSU5HEAESGwoXU0VSVklDRV9DQVRFR09SWV9TT0NJQUwQAhIiCh5TRVJW'
    'SUNFX0NBVEVHT1JZX0lQX1JFUFVUQVRJT04QAw==');

@$core.Deprecated('Use serviceStatusDescriptor instead')
const ServiceStatus$json = {
  '1': 'ServiceStatus',
  '2': [
    {'1': 'SERVICE_STATUS_CHECKING', '2': 0},
    {'1': 'SERVICE_STATUS_AVAILABLE', '2': 1},
    {'1': 'SERVICE_STATUS_PARTIAL', '2': 2},
    {'1': 'SERVICE_STATUS_BLOCKED', '2': 3},
    {'1': 'SERVICE_STATUS_UNKNOWN', '2': 4},
    {'1': 'SERVICE_STATUS_FAILED', '2': 5},
  ],
};

/// Descriptor for `ServiceStatus`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List serviceStatusDescriptor = $convert.base64Decode(
    'Cg1TZXJ2aWNlU3RhdHVzEhsKF1NFUlZJQ0VfU1RBVFVTX0NIRUNLSU5HEAASHAoYU0VSVklDRV'
    '9TVEFUVVNfQVZBSUxBQkxFEAESGgoWU0VSVklDRV9TVEFUVVNfUEFSVElBTBACEhoKFlNFUlZJ'
    'Q0VfU1RBVFVTX0JMT0NLRUQQAxIaChZTRVJWSUNFX1NUQVRVU19VTktOT1dOEAQSGQoVU0VSVk'
    'lDRV9TVEFUVVNfRkFJTEVEEAU=');

@$core.Deprecated('Use networkCheckIdDescriptor instead')
const NetworkCheckId$json = {
  '1': 'NetworkCheckId',
  '2': [
    {'1': 'NETWORK_CHECK_HTTP', '2': 0},
    {'1': 'NETWORK_CHECK_SYSTEM_DNS', '2': 1},
    {'1': 'NETWORK_CHECK_UDP_DNS', '2': 2},
    {'1': 'NETWORK_CHECK_TLS', '2': 3},
    {'1': 'NETWORK_CHECK_QUIC', '2': 4},
    {'1': 'NETWORK_CHECK_IPV6', '2': 5},
  ],
};

/// Descriptor for `NetworkCheckId`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List networkCheckIdDescriptor = $convert.base64Decode(
    'Cg5OZXR3b3JrQ2hlY2tJZBIWChJORVRXT1JLX0NIRUNLX0hUVFAQABIcChhORVRXT1JLX0NIRU'
    'NLX1NZU1RFTV9ETlMQARIZChVORVRXT1JLX0NIRUNLX1VEUF9ETlMQAhIVChFORVRXT1JLX0NI'
    'RUNLX1RMUxADEhYKEk5FVFdPUktfQ0hFQ0tfUVVJQxAEEhYKEk5FVFdPUktfQ0hFQ0tfSVBWNh'
    'AF');

@$core.Deprecated('Use networkCheckStatusDescriptor instead')
const NetworkCheckStatus$json = {
  '1': 'NetworkCheckStatus',
  '2': [
    {'1': 'NETWORK_CHECK_STATUS_CHECKING', '2': 0},
    {'1': 'NETWORK_CHECK_STATUS_OK', '2': 1},
    {'1': 'NETWORK_CHECK_STATUS_PARTIAL', '2': 2},
    {'1': 'NETWORK_CHECK_STATUS_FAILED', '2': 3},
  ],
};

/// Descriptor for `NetworkCheckStatus`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List networkCheckStatusDescriptor = $convert.base64Decode(
    'ChJOZXR3b3JrQ2hlY2tTdGF0dXMSIQodTkVUV09SS19DSEVDS19TVEFUVVNfQ0hFQ0tJTkcQAB'
    'IbChdORVRXT1JLX0NIRUNLX1NUQVRVU19PSxABEiAKHE5FVFdPUktfQ0hFQ0tfU1RBVFVTX1BB'
    'UlRJQUwQAhIfChtORVRXT1JLX0NIRUNLX1NUQVRVU19GQUlMRUQQAw==');

@$core.Deprecated('Use networkSuggestionDescriptor instead')
const NetworkSuggestion$json = {
  '1': 'NetworkSuggestion',
  '2': [
    {'1': 'NETWORK_SUGGESTION_UNKNOWN', '2': 0},
    {'1': 'NETWORK_SUGGESTION_OPEN', '2': 1},
    {'1': 'NETWORK_SUGGESTION_TLS', '2': 2},
    {'1': 'NETWORK_SUGGESTION_UDP', '2': 3},
    {'1': 'NETWORK_SUGGESTION_DNS_TUNNEL', '2': 4},
    {'1': 'NETWORK_SUGGESTION_CAPTIVE', '2': 5},
    {'1': 'NETWORK_SUGGESTION_OFFLINE', '2': 6},
    {'1': 'NETWORK_SUGGESTION_PLAIN', '2': 7},
  ],
};

/// Descriptor for `NetworkSuggestion`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List networkSuggestionDescriptor = $convert.base64Decode(
    'ChFOZXR3b3JrU3VnZ2VzdGlvbhIeChpORVRXT1JLX1NVR0dFU1RJT05fVU5LTk9XThAAEhsKF0'
    '5FVFdPUktfU1VHR0VTVElPTl9PUEVOEAESGgoWTkVUV09SS19TVUdHRVNUSU9OX1RMUxACEhoK'
    'Fk5FVFdPUktfU1VHR0VTVElPTl9VRFAQAxIhCh1ORVRXT1JLX1NVR0dFU1RJT05fRE5TX1RVTk'
    '5FTBAEEh4KGk5FVFdPUktfU1VHR0VTVElPTl9DQVBUSVZFEAUSHgoaTkVUV09SS19TVUdHRVNU'
    'SU9OX09GRkxJTkUQBhIcChhORVRXT1JLX1NVR0dFU1RJT05fUExBSU4QBw==');

@$core.Deprecated('Use coreInfoResponseDescriptor instead')
const CoreInfoResponse$json = {
  '1': 'CoreInfoResponse',
  '2': [
    {
      '1': 'core_state',
      '3': 1,
      '4': 1,
      '5': 14,
      '6': '.hcore.CoreStates',
      '10': 'coreState'
    },
    {
      '1': 'message_type',
      '3': 2,
      '4': 1,
      '5': 14,
      '6': '.hcore.MessageType',
      '10': 'messageType'
    },
    {'1': 'message', '3': 3, '4': 1, '5': 9, '10': 'message'},
  ],
};

/// Descriptor for `CoreInfoResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List coreInfoResponseDescriptor = $convert.base64Decode(
    'ChBDb3JlSW5mb1Jlc3BvbnNlEjAKCmNvcmVfc3RhdGUYASABKA4yES5oY29yZS5Db3JlU3RhdG'
    'VzUgljb3JlU3RhdGUSNQoMbWVzc2FnZV90eXBlGAIgASgOMhIuaGNvcmUuTWVzc2FnZVR5cGVS'
    'C21lc3NhZ2VUeXBlEhgKB21lc3NhZ2UYAyABKAlSB21lc3NhZ2U=');

@$core.Deprecated('Use startRequestDescriptor instead')
const StartRequest$json = {
  '1': 'StartRequest',
  '2': [
    {'1': 'config_path', '3': 1, '4': 1, '5': 9, '10': 'configPath'},
    {'1': 'config_content', '3': 2, '4': 1, '5': 9, '10': 'configContent'},
    {
      '1': 'disable_memory_limit',
      '3': 3,
      '4': 1,
      '5': 8,
      '10': 'disableMemoryLimit'
    },
    {'1': 'delay_start', '3': 4, '4': 1, '5': 8, '10': 'delayStart'},
    {
      '1': 'enable_old_command_server',
      '3': 5,
      '4': 1,
      '5': 8,
      '10': 'enableOldCommandServer'
    },
    {'1': 'enable_raw_config', '3': 6, '4': 1, '5': 8, '10': 'enableRawConfig'},
    {'1': 'config_name', '3': 7, '4': 1, '5': 9, '10': 'configName'},
  ],
};

/// Descriptor for `StartRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List startRequestDescriptor = $convert.base64Decode(
    'CgxTdGFydFJlcXVlc3QSHwoLY29uZmlnX3BhdGgYASABKAlSCmNvbmZpZ1BhdGgSJQoOY29uZm'
    'lnX2NvbnRlbnQYAiABKAlSDWNvbmZpZ0NvbnRlbnQSMAoUZGlzYWJsZV9tZW1vcnlfbGltaXQY'
    'AyABKAhSEmRpc2FibGVNZW1vcnlMaW1pdBIfCgtkZWxheV9zdGFydBgEIAEoCFIKZGVsYXlTdG'
    'FydBI5ChllbmFibGVfb2xkX2NvbW1hbmRfc2VydmVyGAUgASgIUhZlbmFibGVPbGRDb21tYW5k'
    'U2VydmVyEioKEWVuYWJsZV9yYXdfY29uZmlnGAYgASgIUg9lbmFibGVSYXdDb25maWcSHwoLY2'
    '9uZmlnX25hbWUYByABKAlSCmNvbmZpZ05hbWU=');

@$core.Deprecated('Use closeRequestDescriptor instead')
const CloseRequest$json = {
  '1': 'CloseRequest',
  '2': [
    {
      '1': 'mode',
      '3': 1,
      '4': 1,
      '5': 14,
      '6': '.hcore.SetupMode',
      '10': 'mode'
    },
  ],
};

/// Descriptor for `CloseRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List closeRequestDescriptor = $convert.base64Decode(
    'CgxDbG9zZVJlcXVlc3QSJAoEbW9kZRgBIAEoDjIQLmhjb3JlLlNldHVwTW9kZVIEbW9kZQ==');

@$core.Deprecated('Use setupRequestDescriptor instead')
const SetupRequest$json = {
  '1': 'SetupRequest',
  '2': [
    {'1': 'base_path', '3': 1, '4': 1, '5': 9, '10': 'basePath'},
    {'1': 'working_dir', '3': 2, '4': 1, '5': 9, '10': 'workingDir'},
    {'1': 'temp_dir', '3': 3, '4': 1, '5': 9, '10': 'tempDir'},
    {
      '1': 'flutter_status_port',
      '3': 4,
      '4': 1,
      '5': 3,
      '10': 'flutterStatusPort'
    },
    {'1': 'listen', '3': 5, '4': 1, '5': 9, '10': 'listen'},
    {'1': 'secret', '3': 6, '4': 1, '5': 9, '10': 'secret'},
    {'1': 'debug', '3': 7, '4': 1, '5': 8, '10': 'debug'},
    {
      '1': 'mode',
      '3': 8,
      '4': 1,
      '5': 14,
      '6': '.hcore.SetupMode',
      '10': 'mode'
    },
    {'1': 'fix_android_stack', '3': 9, '4': 1, '5': 8, '10': 'fixAndroidStack'},
  ],
};

/// Descriptor for `SetupRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List setupRequestDescriptor = $convert.base64Decode(
    'CgxTZXR1cFJlcXVlc3QSGwoJYmFzZV9wYXRoGAEgASgJUghiYXNlUGF0aBIfCgt3b3JraW5nX2'
    'RpchgCIAEoCVIKd29ya2luZ0RpchIZCgh0ZW1wX2RpchgDIAEoCVIHdGVtcERpchIuChNmbHV0'
    'dGVyX3N0YXR1c19wb3J0GAQgASgDUhFmbHV0dGVyU3RhdHVzUG9ydBIWCgZsaXN0ZW4YBSABKA'
    'lSBmxpc3RlbhIWCgZzZWNyZXQYBiABKAlSBnNlY3JldBIUCgVkZWJ1ZxgHIAEoCFIFZGVidWcS'
    'JAoEbW9kZRgIIAEoDjIQLmhjb3JlLlNldHVwTW9kZVIEbW9kZRIqChFmaXhfYW5kcm9pZF9zdG'
    'FjaxgJIAEoCFIPZml4QW5kcm9pZFN0YWNr');

@$core.Deprecated('Use systemInfoDescriptor instead')
const SystemInfo$json = {
  '1': 'SystemInfo',
  '2': [
    {'1': 'memory', '3': 1, '4': 1, '5': 3, '10': 'memory'},
    {'1': 'goroutines', '3': 2, '4': 1, '5': 5, '10': 'goroutines'},
    {'1': 'connections_in', '3': 3, '4': 1, '5': 5, '10': 'connectionsIn'},
    {'1': 'connections_out', '3': 4, '4': 1, '5': 5, '10': 'connectionsOut'},
    {
      '1': 'traffic_available',
      '3': 5,
      '4': 1,
      '5': 8,
      '10': 'trafficAvailable'
    },
    {'1': 'uplink', '3': 6, '4': 1, '5': 3, '10': 'uplink'},
    {'1': 'downlink', '3': 7, '4': 1, '5': 3, '10': 'downlink'},
    {'1': 'uplink_total', '3': 8, '4': 1, '5': 3, '10': 'uplinkTotal'},
    {'1': 'downlink_total', '3': 9, '4': 1, '5': 3, '10': 'downlinkTotal'},
    {'1': 'current_outbound', '3': 10, '4': 1, '5': 9, '10': 'currentOutbound'},
    {'1': 'current_profile', '3': 11, '4': 1, '5': 9, '10': 'currentProfile'},
  ],
};

/// Descriptor for `SystemInfo`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List systemInfoDescriptor = $convert.base64Decode(
    'CgpTeXN0ZW1JbmZvEhYKBm1lbW9yeRgBIAEoA1IGbWVtb3J5Eh4KCmdvcm91dGluZXMYAiABKA'
    'VSCmdvcm91dGluZXMSJQoOY29ubmVjdGlvbnNfaW4YAyABKAVSDWNvbm5lY3Rpb25zSW4SJwoP'
    'Y29ubmVjdGlvbnNfb3V0GAQgASgFUg5jb25uZWN0aW9uc091dBIrChF0cmFmZmljX2F2YWlsYW'
    'JsZRgFIAEoCFIQdHJhZmZpY0F2YWlsYWJsZRIWCgZ1cGxpbmsYBiABKANSBnVwbGluaxIaCghk'
    'b3dubGluaxgHIAEoA1IIZG93bmxpbmsSIQoMdXBsaW5rX3RvdGFsGAggASgDUgt1cGxpbmtUb3'
    'RhbBIlCg5kb3dubGlua190b3RhbBgJIAEoA1INZG93bmxpbmtUb3RhbBIpChBjdXJyZW50X291'
    'dGJvdW5kGAogASgJUg9jdXJyZW50T3V0Ym91bmQSJwoPY3VycmVudF9wcm9maWxlGAsgASgJUg'
    '5jdXJyZW50UHJvZmlsZQ==');

@$core.Deprecated('Use outboundInfoDescriptor instead')
const OutboundInfo$json = {
  '1': 'OutboundInfo',
  '2': [
    {'1': 'tag', '3': 1, '4': 1, '5': 9, '10': 'tag'},
    {'1': 'type', '3': 2, '4': 1, '5': 9, '10': 'type'},
    {
      '1': 'url_test_time',
      '3': 3,
      '4': 1,
      '5': 11,
      '6': '.google.protobuf.Timestamp',
      '10': 'urlTestTime'
    },
    {'1': 'url_test_delay', '3': 4, '4': 1, '5': 5, '10': 'urlTestDelay'},
    {
      '1': 'ipinfo',
      '3': 5,
      '4': 1,
      '5': 11,
      '6': '.hcore.IpInfo',
      '9': 0,
      '10': 'ipinfo',
      '17': true
    },
    {'1': 'is_selected', '3': 6, '4': 1, '5': 8, '10': 'isSelected'},
    {'1': 'is_group', '3': 7, '4': 1, '5': 8, '10': 'isGroup'},
    {
      '1': 'group_selected_tag',
      '3': 13,
      '4': 1,
      '5': 9,
      '9': 1,
      '10': 'groupSelectedTag',
      '17': true
    },
    {
      '1': 'group_selected_tag_display',
      '3': 14,
      '4': 1,
      '5': 9,
      '9': 2,
      '10': 'groupSelectedTagDisplay',
      '17': true
    },
    {'1': 'is_secure', '3': 8, '4': 1, '5': 8, '10': 'isSecure'},
    {'1': 'is_visible', '3': 9, '4': 1, '5': 8, '10': 'isVisible'},
    {'1': 'port', '3': 10, '4': 1, '5': 13, '10': 'port'},
    {'1': 'host', '3': 11, '4': 1, '5': 9, '10': 'host'},
    {'1': 'tag_display', '3': 12, '4': 1, '5': 9, '10': 'tagDisplay'},
    {'1': 'upload', '3': 15, '4': 1, '5': 3, '10': 'upload'},
    {'1': 'download', '3': 16, '4': 1, '5': 3, '10': 'download'},
    {'1': 'detour', '3': 17, '4': 1, '5': 9, '10': 'detour'},
    {
      '1': 'status',
      '3': 18,
      '4': 1,
      '5': 14,
      '6': '.hcore.Status',
      '10': 'status'
    },
    {'1': 'upload_speed', '3': 19, '4': 1, '5': 3, '10': 'uploadSpeed'},
    {'1': 'upload_testing', '3': 20, '4': 1, '5': 8, '10': 'uploadTesting'},
    {'1': 'download_speed', '3': 21, '4': 1, '5': 3, '10': 'downloadSpeed'},
    {'1': 'download_testing', '3': 22, '4': 1, '5': 8, '10': 'downloadTesting'},
    {
      '1': 'upload_speed_cached',
      '3': 23,
      '4': 1,
      '5': 8,
      '10': 'uploadSpeedCached'
    },
    {
      '1': 'download_speed_cached',
      '3': 24,
      '4': 1,
      '5': 8,
      '10': 'downloadSpeedCached'
    },
    {'1': 'error', '3': 25, '4': 1, '5': 9, '10': 'error'},
    {'1': 'sort_delay', '3': 26, '4': 1, '5': 5, '10': 'sortDelay'},
    {'1': 'resting', '3': 27, '4': 1, '5': 8, '10': 'resting'},
    {'1': 'insecure_reason', '3': 28, '4': 1, '5': 9, '10': 'insecureReason'},
    {
      '1': 'deep_search_available',
      '3': 29,
      '4': 1,
      '5': 8,
      '10': 'deepSearchAvailable'
    },
    {
      '1': 'needs_upgrade',
      '3': 30,
      '4': 3,
      '5': 11,
      '6': '.hcore.ServerUpgrade',
      '10': 'needsUpgrade'
    },
    {'1': 'last_use', '3': 31, '4': 1, '5': 3, '10': 'lastUse'},
    {
      '1': 'server_ipinfo',
      '3': 32,
      '4': 1,
      '5': 11,
      '6': '.hcore.IpInfo',
      '9': 3,
      '10': 'serverIpinfo',
      '17': true
    },
    {'1': 'upload_queued', '3': 33, '4': 1, '5': 8, '10': 'uploadQueued'},
    {'1': 'download_queued', '3': 34, '4': 1, '5': 8, '10': 'downloadQueued'},
    {
      '1': 'auth_challenge',
      '3': 35,
      '4': 1,
      '5': 11,
      '6': '.hcore.AuthChallenge',
      '9': 4,
      '10': 'authChallenge',
      '17': true
    },
    {
      '1': 'transfer_check',
      '3': 36,
      '4': 1,
      '5': 11,
      '6': '.hcore.TransferCheck',
      '9': 5,
      '10': 'transferCheck',
      '17': true
    },
    {
      '1': 'field_errors',
      '3': 37,
      '4': 3,
      '5': 11,
      '6': '.hcore.FieldError',
      '10': 'fieldErrors'
    },
  ],
  '8': [
    {'1': '_ipinfo'},
    {'1': '_group_selected_tag'},
    {'1': '_group_selected_tag_display'},
    {'1': '_server_ipinfo'},
    {'1': '_auth_challenge'},
    {'1': '_transfer_check'},
  ],
};

/// Descriptor for `OutboundInfo`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List outboundInfoDescriptor = $convert.base64Decode(
    'CgxPdXRib3VuZEluZm8SEAoDdGFnGAEgASgJUgN0YWcSEgoEdHlwZRgCIAEoCVIEdHlwZRI+Cg'
    '11cmxfdGVzdF90aW1lGAMgASgLMhouZ29vZ2xlLnByb3RvYnVmLlRpbWVzdGFtcFILdXJsVGVz'
    'dFRpbWUSJAoOdXJsX3Rlc3RfZGVsYXkYBCABKAVSDHVybFRlc3REZWxheRIqCgZpcGluZm8YBS'
    'ABKAsyDS5oY29yZS5JcEluZm9IAFIGaXBpbmZviAEBEh8KC2lzX3NlbGVjdGVkGAYgASgIUgpp'
    'c1NlbGVjdGVkEhkKCGlzX2dyb3VwGAcgASgIUgdpc0dyb3VwEjEKEmdyb3VwX3NlbGVjdGVkX3'
    'RhZxgNIAEoCUgBUhBncm91cFNlbGVjdGVkVGFniAEBEkAKGmdyb3VwX3NlbGVjdGVkX3RhZ19k'
    'aXNwbGF5GA4gASgJSAJSF2dyb3VwU2VsZWN0ZWRUYWdEaXNwbGF5iAEBEhsKCWlzX3NlY3VyZR'
    'gIIAEoCFIIaXNTZWN1cmUSHQoKaXNfdmlzaWJsZRgJIAEoCFIJaXNWaXNpYmxlEhIKBHBvcnQY'
    'CiABKA1SBHBvcnQSEgoEaG9zdBgLIAEoCVIEaG9zdBIfCgt0YWdfZGlzcGxheRgMIAEoCVIKdG'
    'FnRGlzcGxheRIWCgZ1cGxvYWQYDyABKANSBnVwbG9hZBIaCghkb3dubG9hZBgQIAEoA1IIZG93'
    'bmxvYWQSFgoGZGV0b3VyGBEgASgJUgZkZXRvdXISJQoGc3RhdHVzGBIgASgOMg0uaGNvcmUuU3'
    'RhdHVzUgZzdGF0dXMSIQoMdXBsb2FkX3NwZWVkGBMgASgDUgt1cGxvYWRTcGVlZBIlCg51cGxv'
    'YWRfdGVzdGluZxgUIAEoCFINdXBsb2FkVGVzdGluZxIlCg5kb3dubG9hZF9zcGVlZBgVIAEoA1'
    'INZG93bmxvYWRTcGVlZBIpChBkb3dubG9hZF90ZXN0aW5nGBYgASgIUg9kb3dubG9hZFRlc3Rp'
    'bmcSLgoTdXBsb2FkX3NwZWVkX2NhY2hlZBgXIAEoCFIRdXBsb2FkU3BlZWRDYWNoZWQSMgoVZG'
    '93bmxvYWRfc3BlZWRfY2FjaGVkGBggASgIUhNkb3dubG9hZFNwZWVkQ2FjaGVkEhQKBWVycm9y'
    'GBkgASgJUgVlcnJvchIdCgpzb3J0X2RlbGF5GBogASgFUglzb3J0RGVsYXkSGAoHcmVzdGluZx'
    'gbIAEoCFIHcmVzdGluZxInCg9pbnNlY3VyZV9yZWFzb24YHCABKAlSDmluc2VjdXJlUmVhc29u'
    'EjIKFWRlZXBfc2VhcmNoX2F2YWlsYWJsZRgdIAEoCFITZGVlcFNlYXJjaEF2YWlsYWJsZRI5Cg'
    '1uZWVkc191cGdyYWRlGB4gAygLMhQuaGNvcmUuU2VydmVyVXBncmFkZVIMbmVlZHNVcGdyYWRl'
    'EhkKCGxhc3RfdXNlGB8gASgDUgdsYXN0VXNlEjcKDXNlcnZlcl9pcGluZm8YICABKAsyDS5oY2'
    '9yZS5JcEluZm9IA1IMc2VydmVySXBpbmZviAEBEiMKDXVwbG9hZF9xdWV1ZWQYISABKAhSDHVw'
    'bG9hZFF1ZXVlZBInCg9kb3dubG9hZF9xdWV1ZWQYIiABKAhSDmRvd25sb2FkUXVldWVkEkAKDm'
    'F1dGhfY2hhbGxlbmdlGCMgASgLMhQuaGNvcmUuQXV0aENoYWxsZW5nZUgEUg1hdXRoQ2hhbGxl'
    'bmdliAEBEkAKDnRyYW5zZmVyX2NoZWNrGCQgASgLMhQuaGNvcmUuVHJhbnNmZXJDaGVja0gFUg'
    '10cmFuc2ZlckNoZWNriAEBEjQKDGZpZWxkX2Vycm9ycxglIAMoCzIRLmhjb3JlLkZpZWxkRXJy'
    'b3JSC2ZpZWxkRXJyb3JzQgkKB19pcGluZm9CFQoTX2dyb3VwX3NlbGVjdGVkX3RhZ0IdChtfZ3'
    'JvdXBfc2VsZWN0ZWRfdGFnX2Rpc3BsYXlCEAoOX3NlcnZlcl9pcGluZm9CEQoPX2F1dGhfY2hh'
    'bGxlbmdlQhEKD190cmFuc2Zlcl9jaGVjaw==');

@$core.Deprecated('Use fieldErrorDescriptor instead')
const FieldError$json = {
  '1': 'FieldError',
  '2': [
    {'1': 'name', '3': 1, '4': 1, '5': 9, '10': 'name'},
    {'1': 'reason', '3': 2, '4': 1, '5': 9, '10': 'reason'},
  ],
};

/// Descriptor for `FieldError`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List fieldErrorDescriptor = $convert.base64Decode(
    'CgpGaWVsZEVycm9yEhIKBG5hbWUYASABKAlSBG5hbWUSFgoGcmVhc29uGAIgASgJUgZyZWFzb2'
    '4=');

@$core.Deprecated('Use authChallengeDescriptor instead')
const AuthChallenge$json = {
  '1': 'AuthChallenge',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
    {'1': 'message', '3': 2, '4': 1, '5': 9, '10': 'message'},
    {'1': 'error', '3': 3, '4': 1, '5': 9, '10': 'error'},
    {
      '1': 'fields',
      '3': 4,
      '4': 3,
      '5': 11,
      '6': '.hcore.AuthField',
      '10': 'fields'
    },
    {
      '1': 'browser',
      '3': 5,
      '4': 1,
      '5': 11,
      '6': '.hcore.AuthBrowser',
      '9': 0,
      '10': 'browser',
      '17': true
    },
  ],
  '8': [
    {'1': '_browser'},
  ],
};

/// Descriptor for `AuthChallenge`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List authChallengeDescriptor = $convert.base64Decode(
    'Cg1BdXRoQ2hhbGxlbmdlEg4KAmlkGAEgASgJUgJpZBIYCgdtZXNzYWdlGAIgASgJUgdtZXNzYW'
    'dlEhQKBWVycm9yGAMgASgJUgVlcnJvchIoCgZmaWVsZHMYBCADKAsyEC5oY29yZS5BdXRoRmll'
    'bGRSBmZpZWxkcxIxCgdicm93c2VyGAUgASgLMhIuaGNvcmUuQXV0aEJyb3dzZXJIAFIHYnJvd3'
    'NlcogBAUIKCghfYnJvd3Nlcg==');

@$core.Deprecated('Use authBrowserDescriptor instead')
const AuthBrowser$json = {
  '1': 'AuthBrowser',
  '2': [
    {'1': 'url', '3': 1, '4': 1, '5': 9, '10': 'url'},
    {
      '1': 'callback_prefixes',
      '3': 2,
      '4': 3,
      '5': 9,
      '10': 'callbackPrefixes'
    },
    {'1': 'final_url', '3': 3, '4': 1, '5': 9, '10': 'finalUrl'},
    {'1': 'cookies', '3': 4, '4': 3, '5': 9, '10': 'cookies'},
    {'1': 'early_cookies', '3': 5, '4': 3, '5': 9, '10': 'earlyCookies'},
    {'1': 'headers', '3': 6, '4': 3, '5': 9, '10': 'headers'},
    {
      '1': 'alternative_headers',
      '3': 7,
      '4': 3,
      '5': 9,
      '10': 'alternativeHeaders'
    },
  ],
};

/// Descriptor for `AuthBrowser`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List authBrowserDescriptor = $convert.base64Decode(
    'CgtBdXRoQnJvd3NlchIQCgN1cmwYASABKAlSA3VybBIrChFjYWxsYmFja19wcmVmaXhlcxgCIA'
    'MoCVIQY2FsbGJhY2tQcmVmaXhlcxIbCglmaW5hbF91cmwYAyABKAlSCGZpbmFsVXJsEhgKB2Nv'
    'b2tpZXMYBCADKAlSB2Nvb2tpZXMSIwoNZWFybHlfY29va2llcxgFIAMoCVIMZWFybHlDb29raW'
    'VzEhgKB2hlYWRlcnMYBiADKAlSB2hlYWRlcnMSLwoTYWx0ZXJuYXRpdmVfaGVhZGVycxgHIAMo'
    'CVISYWx0ZXJuYXRpdmVIZWFkZXJz');

@$core.Deprecated('Use authFieldDescriptor instead')
const AuthField$json = {
  '1': 'AuthField',
  '2': [
    {'1': 'key', '3': 1, '4': 1, '5': 9, '10': 'key'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
    {'1': 'label', '3': 3, '4': 1, '5': 9, '10': 'label'},
    {'1': 'kind', '3': 4, '4': 1, '5': 9, '10': 'kind'},
    {'1': 'value', '3': 5, '4': 1, '5': 9, '10': 'value'},
    {
      '1': 'options',
      '3': 6,
      '4': 3,
      '5': 11,
      '6': '.hcore.AuthChoice',
      '10': 'options'
    },
  ],
};

/// Descriptor for `AuthField`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List authFieldDescriptor = $convert.base64Decode(
    'CglBdXRoRmllbGQSEAoDa2V5GAEgASgJUgNrZXkSEgoEbmFtZRgCIAEoCVIEbmFtZRIUCgVsYW'
    'JlbBgDIAEoCVIFbGFiZWwSEgoEa2luZBgEIAEoCVIEa2luZBIUCgV2YWx1ZRgFIAEoCVIFdmFs'
    'dWUSKwoHb3B0aW9ucxgGIAMoCzIRLmhjb3JlLkF1dGhDaG9pY2VSB29wdGlvbnM=');

@$core.Deprecated('Use authChoiceDescriptor instead')
const AuthChoice$json = {
  '1': 'AuthChoice',
  '2': [
    {'1': 'value', '3': 1, '4': 1, '5': 9, '10': 'value'},
    {'1': 'label', '3': 2, '4': 1, '5': 9, '10': 'label'},
  ],
};

/// Descriptor for `AuthChoice`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List authChoiceDescriptor = $convert.base64Decode(
    'CgpBdXRoQ2hvaWNlEhQKBXZhbHVlGAEgASgJUgV2YWx1ZRIUCgVsYWJlbBgCIAEoCVIFbGFiZW'
    'w=');

@$core.Deprecated('Use answerAuthChallengeRequestDescriptor instead')
const AnswerAuthChallengeRequest$json = {
  '1': 'AnswerAuthChallengeRequest',
  '2': [
    {'1': 'tag', '3': 1, '4': 1, '5': 9, '10': 'tag'},
    {'1': 'id', '3': 2, '4': 1, '5': 9, '10': 'id'},
    {
      '1': 'values',
      '3': 3,
      '4': 3,
      '5': 11,
      '6': '.hcore.AnswerAuthChallengeRequest.ValuesEntry',
      '10': 'values'
    },
    {
      '1': 'browser',
      '3': 4,
      '4': 1,
      '5': 11,
      '6': '.hcore.AuthBrowserResult',
      '9': 0,
      '10': 'browser',
      '17': true
    },
  ],
  '3': [AnswerAuthChallengeRequest_ValuesEntry$json],
  '8': [
    {'1': '_browser'},
  ],
};

@$core.Deprecated('Use answerAuthChallengeRequestDescriptor instead')
const AnswerAuthChallengeRequest_ValuesEntry$json = {
  '1': 'ValuesEntry',
  '2': [
    {'1': 'key', '3': 1, '4': 1, '5': 9, '10': 'key'},
    {'1': 'value', '3': 2, '4': 1, '5': 9, '10': 'value'},
  ],
  '7': {'7': true},
};

/// Descriptor for `AnswerAuthChallengeRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List answerAuthChallengeRequestDescriptor = $convert.base64Decode(
    'ChpBbnN3ZXJBdXRoQ2hhbGxlbmdlUmVxdWVzdBIQCgN0YWcYASABKAlSA3RhZxIOCgJpZBgCIA'
    'EoCVICaWQSRQoGdmFsdWVzGAMgAygLMi0uaGNvcmUuQW5zd2VyQXV0aENoYWxsZW5nZVJlcXVl'
    'c3QuVmFsdWVzRW50cnlSBnZhbHVlcxI3Cgdicm93c2VyGAQgASgLMhguaGNvcmUuQXV0aEJyb3'
    'dzZXJSZXN1bHRIAFIHYnJvd3NlcogBARo5CgtWYWx1ZXNFbnRyeRIQCgNrZXkYASABKAlSA2tl'
    'eRIUCgV2YWx1ZRgCIAEoCVIFdmFsdWU6AjgBQgoKCF9icm93c2Vy');

@$core.Deprecated('Use authBrowserResultDescriptor instead')
const AuthBrowserResult$json = {
  '1': 'AuthBrowserResult',
  '2': [
    {'1': 'final_url', '3': 1, '4': 1, '5': 9, '10': 'finalUrl'},
    {
      '1': 'cookies',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.hcore.AuthBrowserResult.CookiesEntry',
      '10': 'cookies'
    },
    {
      '1': 'headers',
      '3': 3,
      '4': 3,
      '5': 11,
      '6': '.hcore.AuthBrowserResult.HeadersEntry',
      '10': 'headers'
    },
  ],
  '3': [
    AuthBrowserResult_CookiesEntry$json,
    AuthBrowserResult_HeadersEntry$json
  ],
};

@$core.Deprecated('Use authBrowserResultDescriptor instead')
const AuthBrowserResult_CookiesEntry$json = {
  '1': 'CookiesEntry',
  '2': [
    {'1': 'key', '3': 1, '4': 1, '5': 9, '10': 'key'},
    {'1': 'value', '3': 2, '4': 1, '5': 9, '10': 'value'},
  ],
  '7': {'7': true},
};

@$core.Deprecated('Use authBrowserResultDescriptor instead')
const AuthBrowserResult_HeadersEntry$json = {
  '1': 'HeadersEntry',
  '2': [
    {'1': 'key', '3': 1, '4': 1, '5': 9, '10': 'key'},
    {'1': 'value', '3': 2, '4': 1, '5': 9, '10': 'value'},
  ],
  '7': {'7': true},
};

/// Descriptor for `AuthBrowserResult`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List authBrowserResultDescriptor = $convert.base64Decode(
    'ChFBdXRoQnJvd3NlclJlc3VsdBIbCglmaW5hbF91cmwYASABKAlSCGZpbmFsVXJsEj8KB2Nvb2'
    'tpZXMYAiADKAsyJS5oY29yZS5BdXRoQnJvd3NlclJlc3VsdC5Db29raWVzRW50cnlSB2Nvb2tp'
    'ZXMSPwoHaGVhZGVycxgDIAMoCzIlLmhjb3JlLkF1dGhCcm93c2VyUmVzdWx0LkhlYWRlcnNFbn'
    'RyeVIHaGVhZGVycxo6CgxDb29raWVzRW50cnkSEAoDa2V5GAEgASgJUgNrZXkSFAoFdmFsdWUY'
    'AiABKAlSBXZhbHVlOgI4ARo6CgxIZWFkZXJzRW50cnkSEAoDa2V5GAEgASgJUgNrZXkSFAoFdm'
    'FsdWUYAiABKAlSBXZhbHVlOgI4AQ==');

@$core.Deprecated('Use signInProxyRequestDescriptor instead')
const SignInProxyRequest$json = {
  '1': 'SignInProxyRequest',
  '2': [
    {'1': 'tag', '3': 1, '4': 1, '5': 9, '10': 'tag'},
    {'1': 'id', '3': 2, '4': 1, '5': 9, '10': 'id'},
  ],
};

/// Descriptor for `SignInProxyRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List signInProxyRequestDescriptor = $convert.base64Decode(
    'ChJTaWduSW5Qcm94eVJlcXVlc3QSEAoDdGFnGAEgASgJUgN0YWcSDgoCaWQYAiABKAlSAmlk');

@$core.Deprecated('Use signInProxyInfoDescriptor instead')
const SignInProxyInfo$json = {
  '1': 'SignInProxyInfo',
  '2': [
    {'1': 'port', '3': 1, '4': 1, '5': 5, '10': 'port'},
  ],
};

/// Descriptor for `SignInProxyInfo`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List signInProxyInfoDescriptor = $convert
    .base64Decode('Cg9TaWduSW5Qcm94eUluZm8SEgoEcG9ydBgBIAEoBVIEcG9ydA==');

@$core.Deprecated('Use serverUpgradeDescriptor instead')
const ServerUpgrade$json = {
  '1': 'ServerUpgrade',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
    {
      '1': 'warn_from',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.google.protobuf.Timestamp',
      '10': 'warnFrom'
    },
    {
      '1': 'remove_at',
      '3': 3,
      '4': 1,
      '5': 11,
      '6': '.google.protobuf.Timestamp',
      '10': 'removeAt'
    },
  ],
};

/// Descriptor for `ServerUpgrade`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List serverUpgradeDescriptor = $convert.base64Decode(
    'Cg1TZXJ2ZXJVcGdyYWRlEg4KAmlkGAEgASgJUgJpZBI3Cgl3YXJuX2Zyb20YAiABKAsyGi5nb2'
    '9nbGUucHJvdG9idWYuVGltZXN0YW1wUgh3YXJuRnJvbRI3CglyZW1vdmVfYXQYAyABKAsyGi5n'
    'b29nbGUucHJvdG9idWYuVGltZXN0YW1wUghyZW1vdmVBdA==');

@$core.Deprecated('Use ipInfoDescriptor instead')
const IpInfo$json = {
  '1': 'IpInfo',
  '2': [
    {'1': 'ip', '3': 1, '4': 1, '5': 9, '10': 'ip'},
    {'1': 'country_code', '3': 2, '4': 1, '5': 9, '10': 'country_code'},
    {'1': 'region', '3': 3, '4': 1, '5': 9, '10': 'region'},
    {'1': 'city', '3': 4, '4': 1, '5': 9, '10': 'city'},
    {'1': 'asn', '3': 5, '4': 1, '5': 5, '10': 'asn'},
    {'1': 'org', '3': 6, '4': 1, '5': 9, '10': 'org'},
    {'1': 'latitude', '3': 7, '4': 1, '5': 1, '10': 'latitude'},
    {'1': 'longitude', '3': 8, '4': 1, '5': 1, '10': 'longitude'},
    {'1': 'postal_code', '3': 9, '4': 1, '5': 9, '10': 'postal_code'},
    {'1': 'from_cache', '3': 10, '4': 1, '5': 8, '10': 'from_cache'},
  ],
};

/// Descriptor for `IpInfo`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List ipInfoDescriptor = $convert.base64Decode(
    'CgZJcEluZm8SDgoCaXAYASABKAlSAmlwEiIKDGNvdW50cnlfY29kZRgCIAEoCVIMY291bnRyeV'
    '9jb2RlEhYKBnJlZ2lvbhgDIAEoCVIGcmVnaW9uEhIKBGNpdHkYBCABKAlSBGNpdHkSEAoDYXNu'
    'GAUgASgFUgNhc24SEAoDb3JnGAYgASgJUgNvcmcSGgoIbGF0aXR1ZGUYByABKAFSCGxhdGl0dW'
    'RlEhwKCWxvbmdpdHVkZRgIIAEoAVIJbG9uZ2l0dWRlEiAKC3Bvc3RhbF9jb2RlGAkgASgJUgtw'
    'b3N0YWxfY29kZRIeCgpmcm9tX2NhY2hlGAogASgIUgpmcm9tX2NhY2hl');

@$core.Deprecated('Use outboundGroupDescriptor instead')
const OutboundGroup$json = {
  '1': 'OutboundGroup',
  '2': [
    {'1': 'tag', '3': 1, '4': 1, '5': 9, '10': 'tag'},
    {'1': 'type', '3': 2, '4': 1, '5': 9, '10': 'type'},
    {'1': 'selected', '3': 3, '4': 1, '5': 9, '10': 'selected'},
    {'1': 'selectable', '3': 4, '4': 1, '5': 8, '10': 'selectable'},
    {'1': 'Is_expand', '3': 5, '4': 1, '5': 8, '10': 'IsExpand'},
    {
      '1': 'items',
      '3': 6,
      '4': 3,
      '5': 11,
      '6': '.hcore.OutboundInfo',
      '10': 'items'
    },
    {'1': 'keep_top_picking', '3': 7, '4': 1, '5': 8, '10': 'keepTopPicking'},
    {'1': 'in_use', '3': 8, '4': 3, '5': 9, '10': 'inUse'},
  ],
};

/// Descriptor for `OutboundGroup`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List outboundGroupDescriptor = $convert.base64Decode(
    'Cg1PdXRib3VuZEdyb3VwEhAKA3RhZxgBIAEoCVIDdGFnEhIKBHR5cGUYAiABKAlSBHR5cGUSGg'
    'oIc2VsZWN0ZWQYAyABKAlSCHNlbGVjdGVkEh4KCnNlbGVjdGFibGUYBCABKAhSCnNlbGVjdGFi'
    'bGUSGwoJSXNfZXhwYW5kGAUgASgIUghJc0V4cGFuZBIpCgVpdGVtcxgGIAMoCzITLmhjb3JlLk'
    '91dGJvdW5kSW5mb1IFaXRlbXMSKAoQa2VlcF90b3BfcGlja2luZxgHIAEoCFIOa2VlcFRvcFBp'
    'Y2tpbmcSFQoGaW5fdXNlGAggAygJUgVpblVzZQ==');

@$core.Deprecated('Use outboundGroupListDescriptor instead')
const OutboundGroupList$json = {
  '1': 'OutboundGroupList',
  '2': [
    {
      '1': 'items',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.hcore.OutboundGroup',
      '10': 'items'
    },
    {
      '1': 'chain_hop',
      '3': 2,
      '4': 1,
      '5': 11,
      '6': '.hcore.OutboundInfo',
      '9': 0,
      '10': 'chainHop',
      '17': true
    },
    {
      '1': 'detours',
      '3': 3,
      '4': 3,
      '5': 11,
      '6': '.hcore.OutboundInfo',
      '10': 'detours'
    },
  ],
  '8': [
    {'1': '_chain_hop'},
  ],
};

/// Descriptor for `OutboundGroupList`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List outboundGroupListDescriptor = $convert.base64Decode(
    'ChFPdXRib3VuZEdyb3VwTGlzdBIqCgVpdGVtcxgBIAMoCzIULmhjb3JlLk91dGJvdW5kR3JvdX'
    'BSBWl0ZW1zEjUKCWNoYWluX2hvcBgCIAEoCzITLmhjb3JlLk91dGJvdW5kSW5mb0gAUghjaGFp'
    'bkhvcIgBARItCgdkZXRvdXJzGAMgAygLMhMuaGNvcmUuT3V0Ym91bmRJbmZvUgdkZXRvdXJzQg'
    'wKCl9jaGFpbl9ob3A=');

@$core.Deprecated('Use warpAccountDescriptor instead')
const WarpAccount$json = {
  '1': 'WarpAccount',
  '2': [
    {'1': 'account_id', '3': 1, '4': 1, '5': 9, '10': 'accountId'},
    {'1': 'access_token', '3': 2, '4': 1, '5': 9, '10': 'accessToken'},
  ],
};

/// Descriptor for `WarpAccount`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List warpAccountDescriptor = $convert.base64Decode(
    'CgtXYXJwQWNjb3VudBIdCgphY2NvdW50X2lkGAEgASgJUglhY2NvdW50SWQSIQoMYWNjZXNzX3'
    'Rva2VuGAIgASgJUgthY2Nlc3NUb2tlbg==');

@$core.Deprecated('Use warpWireguardConfigDescriptor instead')
const WarpWireguardConfig$json = {
  '1': 'WarpWireguardConfig',
  '2': [
    {'1': 'private_key', '3': 1, '4': 1, '5': 9, '10': 'private-key'},
    {
      '1': 'local_address_ipv4',
      '3': 2,
      '4': 1,
      '5': 9,
      '10': 'local-address-ipv4'
    },
    {
      '1': 'local_address_ipv6',
      '3': 3,
      '4': 1,
      '5': 9,
      '10': 'local-address-ipv6'
    },
    {'1': 'peer_public_key', '3': 4, '4': 1, '5': 9, '10': 'peer-public-key'},
    {'1': 'client_id', '3': 5, '4': 1, '5': 9, '10': 'client-id'},
  ],
};

/// Descriptor for `WarpWireguardConfig`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List warpWireguardConfigDescriptor = $convert.base64Decode(
    'ChNXYXJwV2lyZWd1YXJkQ29uZmlnEiAKC3ByaXZhdGVfa2V5GAEgASgJUgtwcml2YXRlLWtleR'
    'IuChJsb2NhbF9hZGRyZXNzX2lwdjQYAiABKAlSEmxvY2FsLWFkZHJlc3MtaXB2NBIuChJsb2Nh'
    'bF9hZGRyZXNzX2lwdjYYAyABKAlSEmxvY2FsLWFkZHJlc3MtaXB2NhIoCg9wZWVyX3B1YmxpY1'
    '9rZXkYBCABKAlSD3BlZXItcHVibGljLWtleRIcCgljbGllbnRfaWQYBSABKAlSCWNsaWVudC1p'
    'ZA==');

@$core.Deprecated('Use warpGenerationResponseDescriptor instead')
const WarpGenerationResponse$json = {
  '1': 'WarpGenerationResponse',
  '2': [
    {
      '1': 'account',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.hcore.WarpAccount',
      '10': 'account'
    },
    {'1': 'log', '3': 2, '4': 1, '5': 9, '10': 'log'},
    {
      '1': 'config',
      '3': 3,
      '4': 1,
      '5': 11,
      '6': '.hcore.WarpWireguardConfig',
      '10': 'config'
    },
  ],
};

/// Descriptor for `WarpGenerationResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List warpGenerationResponseDescriptor = $convert.base64Decode(
    'ChZXYXJwR2VuZXJhdGlvblJlc3BvbnNlEiwKB2FjY291bnQYASABKAsyEi5oY29yZS5XYXJwQW'
    'Njb3VudFIHYWNjb3VudBIQCgNsb2cYAiABKAlSA2xvZxIyCgZjb25maWcYAyABKAsyGi5oY29y'
    'ZS5XYXJwV2lyZWd1YXJkQ29uZmlnUgZjb25maWc=');

@$core.Deprecated('Use systemProxyStatusDescriptor instead')
const SystemProxyStatus$json = {
  '1': 'SystemProxyStatus',
  '2': [
    {'1': 'available', '3': 1, '4': 1, '5': 8, '10': 'available'},
    {'1': 'enabled', '3': 2, '4': 1, '5': 8, '10': 'enabled'},
  ],
};

/// Descriptor for `SystemProxyStatus`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List systemProxyStatusDescriptor = $convert.base64Decode(
    'ChFTeXN0ZW1Qcm94eVN0YXR1cxIcCglhdmFpbGFibGUYASABKAhSCWF2YWlsYWJsZRIYCgdlbm'
    'FibGVkGAIgASgIUgdlbmFibGVk');

@$core.Deprecated('Use parseRequestDescriptor instead')
const ParseRequest$json = {
  '1': 'ParseRequest',
  '2': [
    {'1': 'content', '3': 1, '4': 1, '5': 9, '10': 'content'},
    {'1': 'config_path', '3': 2, '4': 1, '5': 9, '10': 'configPath'},
    {'1': 'temp_path', '3': 3, '4': 1, '5': 9, '10': 'tempPath'},
    {'1': 'debug', '3': 4, '4': 1, '5': 8, '10': 'debug'},
    {'1': 'hwid', '3': 5, '4': 1, '5': 9, '10': 'hwid'},
    {'1': 'password', '3': 6, '4': 1, '5': 9, '10': 'password'},
    {'1': 'unlock', '3': 7, '4': 1, '5': 8, '10': 'unlock'},
  ],
};

/// Descriptor for `ParseRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List parseRequestDescriptor = $convert.base64Decode(
    'CgxQYXJzZVJlcXVlc3QSGAoHY29udGVudBgBIAEoCVIHY29udGVudBIfCgtjb25maWdfcGF0aB'
    'gCIAEoCVIKY29uZmlnUGF0aBIbCgl0ZW1wX3BhdGgYAyABKAlSCHRlbXBQYXRoEhQKBWRlYnVn'
    'GAQgASgIUgVkZWJ1ZxISCgRod2lkGAUgASgJUgRod2lkEhoKCHBhc3N3b3JkGAYgASgJUghwYX'
    'Nzd29yZBIWCgZ1bmxvY2sYByABKAhSBnVubG9jaw==');

@$core.Deprecated('Use parseResponseDescriptor instead')
const ParseResponse$json = {
  '1': 'ParseResponse',
  '2': [
    {
      '1': 'response_code',
      '3': 1,
      '4': 1,
      '5': 14,
      '6': '.hcommon.ResponseCode',
      '10': 'responseCode'
    },
    {'1': 'content', '3': 2, '4': 1, '5': 9, '10': 'content'},
    {'1': 'message', '3': 3, '4': 1, '5': 9, '10': 'message'},
    {
      '1': 'protection',
      '3': 4,
      '4': 1,
      '5': 14,
      '6': '.hcore.Protection',
      '10': 'protection'
    },
    {'1': 'has_password', '3': 5, '4': 1, '5': 8, '10': 'hasPassword'},
    {'1': 'need_password', '3': 6, '4': 1, '5': 8, '10': 'needPassword'},
    {'1': 'skipped_links', '3': 7, '4': 1, '5': 5, '10': 'skippedLinks'},
    {'1': 'skipped_reason', '3': 8, '4': 1, '5': 9, '10': 'skippedReason'},
    {
      '1': 'skipped',
      '3': 9,
      '4': 3,
      '5': 11,
      '6': '.hcore.SkippedLink',
      '10': 'skipped'
    },
  ],
};

/// Descriptor for `ParseResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List parseResponseDescriptor = $convert.base64Decode(
    'Cg1QYXJzZVJlc3BvbnNlEjoKDXJlc3BvbnNlX2NvZGUYASABKA4yFS5oY29tbW9uLlJlc3Bvbn'
    'NlQ29kZVIMcmVzcG9uc2VDb2RlEhgKB2NvbnRlbnQYAiABKAlSB2NvbnRlbnQSGAoHbWVzc2Fn'
    'ZRgDIAEoCVIHbWVzc2FnZRIxCgpwcm90ZWN0aW9uGAQgASgOMhEuaGNvcmUuUHJvdGVjdGlvbl'
    'IKcHJvdGVjdGlvbhIhCgxoYXNfcGFzc3dvcmQYBSABKAhSC2hhc1Bhc3N3b3JkEiMKDW5lZWRf'
    'cGFzc3dvcmQYBiABKAhSDG5lZWRQYXNzd29yZBIjCg1za2lwcGVkX2xpbmtzGAcgASgFUgxza2'
    'lwcGVkTGlua3MSJQoOc2tpcHBlZF9yZWFzb24YCCABKAlSDXNraXBwZWRSZWFzb24SLAoHc2tp'
    'cHBlZBgJIAMoCzISLmhjb3JlLlNraXBwZWRMaW5rUgdza2lwcGVk');

@$core.Deprecated('Use skippedLinkDescriptor instead')
const SkippedLink$json = {
  '1': 'SkippedLink',
  '2': [
    {'1': 'number', '3': 1, '4': 1, '5': 5, '10': 'number'},
    {'1': 'reason', '3': 2, '4': 1, '5': 9, '10': 'reason'},
    {'1': 'name', '3': 3, '4': 1, '5': 9, '10': 'name'},
  ],
};

/// Descriptor for `SkippedLink`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List skippedLinkDescriptor = $convert.base64Decode(
    'CgtTa2lwcGVkTGluaxIWCgZudW1iZXIYASABKAVSBm51bWJlchIWCgZyZWFzb24YAiABKAlSBn'
    'JlYXNvbhISCgRuYW1lGAMgASgJUgRuYW1l');

@$core.Deprecated('Use encodifyEncodeRequestDescriptor instead')
const EncodifyEncodeRequest$json = {
  '1': 'EncodifyEncodeRequest',
  '2': [
    {'1': 'content', '3': 1, '4': 1, '5': 12, '10': 'content'},
    {'1': 'method', '3': 2, '4': 1, '5': 9, '10': 'method'},
    {'1': 'lang', '3': 3, '4': 1, '5': 9, '10': 'lang'},
    {'1': 'secret', '3': 4, '4': 1, '5': 9, '10': 'secret'},
    {'1': 'carrier', '3': 5, '4': 1, '5': 9, '10': 'carrier'},
  ],
};

/// Descriptor for `EncodifyEncodeRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List encodifyEncodeRequestDescriptor = $convert.base64Decode(
    'ChVFbmNvZGlmeUVuY29kZVJlcXVlc3QSGAoHY29udGVudBgBIAEoDFIHY29udGVudBIWCgZtZX'
    'Rob2QYAiABKAlSBm1ldGhvZBISCgRsYW5nGAMgASgJUgRsYW5nEhYKBnNlY3JldBgEIAEoCVIG'
    'c2VjcmV0EhgKB2NhcnJpZXIYBSABKAlSB2NhcnJpZXI=');

@$core.Deprecated('Use encodifyEncodeResponseDescriptor instead')
const EncodifyEncodeResponse$json = {
  '1': 'EncodifyEncodeResponse',
  '2': [
    {'1': 'text', '3': 1, '4': 1, '5': 9, '10': 'text'},
    {'1': 'error', '3': 2, '4': 1, '5': 9, '10': 'error'},
  ],
};

/// Descriptor for `EncodifyEncodeResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List encodifyEncodeResponseDescriptor =
    $convert.base64Decode(
        'ChZFbmNvZGlmeUVuY29kZVJlc3BvbnNlEhIKBHRleHQYASABKAlSBHRleHQSFAoFZXJyb3IYAi'
        'ABKAlSBWVycm9y');

@$core.Deprecated('Use encodifyDecodeRequestDescriptor instead')
const EncodifyDecodeRequest$json = {
  '1': 'EncodifyDecodeRequest',
  '2': [
    {'1': 'text', '3': 1, '4': 1, '5': 9, '10': 'text'},
    {'1': 'secrets', '3': 2, '4': 3, '5': 9, '10': 'secrets'},
  ],
};

/// Descriptor for `EncodifyDecodeRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List encodifyDecodeRequestDescriptor = $convert.base64Decode(
    'ChVFbmNvZGlmeURlY29kZVJlcXVlc3QSEgoEdGV4dBgBIAEoCVIEdGV4dBIYCgdzZWNyZXRzGA'
    'IgAygJUgdzZWNyZXRz');

@$core.Deprecated('Use encodifyDecodeResponseDescriptor instead')
const EncodifyDecodeResponse$json = {
  '1': 'EncodifyDecodeResponse',
  '2': [
    {
      '1': 'status',
      '3': 1,
      '4': 1,
      '5': 14,
      '6': '.hcore.EncodifyStatus',
      '10': 'status'
    },
    {'1': 'content', '3': 2, '4': 1, '5': 12, '10': 'content'},
    {'1': 'method', '3': 3, '4': 1, '5': 9, '10': 'method'},
    {'1': 'lang', '3': 4, '4': 1, '5': 9, '10': 'lang'},
    {'1': 'locked', '3': 5, '4': 1, '5': 8, '10': 'locked'},
  ],
};

/// Descriptor for `EncodifyDecodeResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List encodifyDecodeResponseDescriptor = $convert.base64Decode(
    'ChZFbmNvZGlmeURlY29kZVJlc3BvbnNlEi0KBnN0YXR1cxgBIAEoDjIVLmhjb3JlLkVuY29kaW'
    'Z5U3RhdHVzUgZzdGF0dXMSGAoHY29udGVudBgCIAEoDFIHY29udGVudBIWCgZtZXRob2QYAyAB'
    'KAlSBm1ldGhvZBISCgRsYW5nGAQgASgJUgRsYW5nEhYKBmxvY2tlZBgFIAEoCFIGbG9ja2Vk');

@$core.Deprecated('Use configEncryptRequestDescriptor instead')
const ConfigEncryptRequest$json = {
  '1': 'ConfigEncryptRequest',
  '2': [
    {'1': 'content', '3': 1, '4': 1, '5': 12, '10': 'content'},
    {'1': 'mode', '3': 2, '4': 1, '5': 9, '10': 'mode'},
    {'1': 'password', '3': 3, '4': 1, '5': 9, '10': 'password'},
    {'1': 'public_key', '3': 4, '4': 1, '5': 9, '10': 'publicKey'},
  ],
};

/// Descriptor for `ConfigEncryptRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List configEncryptRequestDescriptor = $convert.base64Decode(
    'ChRDb25maWdFbmNyeXB0UmVxdWVzdBIYCgdjb250ZW50GAEgASgMUgdjb250ZW50EhIKBG1vZG'
    'UYAiABKAlSBG1vZGUSGgoIcGFzc3dvcmQYAyABKAlSCHBhc3N3b3JkEh0KCnB1YmxpY19rZXkY'
    'BCABKAlSCXB1YmxpY0tleQ==');

@$core.Deprecated('Use configEncryptResponseDescriptor instead')
const ConfigEncryptResponse$json = {
  '1': 'ConfigEncryptResponse',
  '2': [
    {'1': 'content', '3': 1, '4': 1, '5': 9, '10': 'content'},
    {'1': 'error', '3': 2, '4': 1, '5': 9, '10': 'error'},
  ],
};

/// Descriptor for `ConfigEncryptResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List configEncryptResponseDescriptor = $convert.base64Decode(
    'ChVDb25maWdFbmNyeXB0UmVzcG9uc2USGAoHY29udGVudBgBIAEoCVIHY29udGVudBIUCgVlcn'
    'JvchgCIAEoCVIFZXJyb3I=');

@$core.Deprecated('Use configInspectRequestDescriptor instead')
const ConfigInspectRequest$json = {
  '1': 'ConfigInspectRequest',
  '2': [
    {'1': 'content', '3': 1, '4': 1, '5': 12, '10': 'content'},
  ],
};

/// Descriptor for `ConfigInspectRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List configInspectRequestDescriptor =
    $convert.base64Decode(
        'ChRDb25maWdJbnNwZWN0UmVxdWVzdBIYCgdjb250ZW50GAEgASgMUgdjb250ZW50');

@$core.Deprecated('Use configInspectResponseDescriptor instead')
const ConfigInspectResponse$json = {
  '1': 'ConfigInspectResponse',
  '2': [
    {
      '1': 'protection',
      '3': 1,
      '4': 1,
      '5': 14,
      '6': '.hcore.Protection',
      '10': 'protection'
    },
    {'1': 'has_password', '3': 2, '4': 1, '5': 8, '10': 'hasPassword'},
    {'1': 'can_open', '3': 3, '4': 1, '5': 8, '10': 'canOpen'},
    {'1': 'is_link', '3': 4, '4': 1, '5': 8, '10': 'isLink'},
    {'1': 'public_key', '3': 5, '4': 1, '5': 9, '10': 'publicKey'},
    {'1': 'error', '3': 6, '4': 1, '5': 9, '10': 'error'},
  ],
};

/// Descriptor for `ConfigInspectResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List configInspectResponseDescriptor = $convert.base64Decode(
    'ChVDb25maWdJbnNwZWN0UmVzcG9uc2USMQoKcHJvdGVjdGlvbhgBIAEoDjIRLmhjb3JlLlByb3'
    'RlY3Rpb25SCnByb3RlY3Rpb24SIQoMaGFzX3Bhc3N3b3JkGAIgASgIUgtoYXNQYXNzd29yZBIZ'
    'CghjYW5fb3BlbhgDIAEoCFIHY2FuT3BlbhIXCgdpc19saW5rGAQgASgIUgZpc0xpbmsSHQoKcH'
    'VibGljX2tleRgFIAEoCVIJcHVibGljS2V5EhQKBWVycm9yGAYgASgJUgVlcnJvcg==');

@$core.Deprecated('Use exportLinksRequestDescriptor instead')
const ExportLinksRequest$json = {
  '1': 'ExportLinksRequest',
  '2': [
    {'1': 'content', '3': 1, '4': 1, '5': 12, '10': 'content'},
  ],
};

/// Descriptor for `ExportLinksRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List exportLinksRequestDescriptor =
    $convert.base64Decode(
        'ChJFeHBvcnRMaW5rc1JlcXVlc3QSGAoHY29udGVudBgBIAEoDFIHY29udGVudA==');

@$core.Deprecated('Use exportLinksResponseDescriptor instead')
const ExportLinksResponse$json = {
  '1': 'ExportLinksResponse',
  '2': [
    {
      '1': 'links',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.hcore.ExportedLink',
      '10': 'links'
    },
    {
      '1': 'skipped',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.hcore.SkippedLink',
      '10': 'skipped'
    },
    {'1': 'skipped_links', '3': 3, '4': 1, '5': 5, '10': 'skippedLinks'},
    {'1': 'error', '3': 4, '4': 1, '5': 9, '10': 'error'},
  ],
};

/// Descriptor for `ExportLinksResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List exportLinksResponseDescriptor = $convert.base64Decode(
    'ChNFeHBvcnRMaW5rc1Jlc3BvbnNlEikKBWxpbmtzGAEgAygLMhMuaGNvcmUuRXhwb3J0ZWRMaW'
    '5rUgVsaW5rcxIsCgdza2lwcGVkGAIgAygLMhIuaGNvcmUuU2tpcHBlZExpbmtSB3NraXBwZWQS'
    'IwoNc2tpcHBlZF9saW5rcxgDIAEoBVIMc2tpcHBlZExpbmtzEhQKBWVycm9yGAQgASgJUgVlcn'
    'Jvcg==');

@$core.Deprecated('Use exportedLinkDescriptor instead')
const ExportedLink$json = {
  '1': 'ExportedLink',
  '2': [
    {'1': 'name', '3': 1, '4': 1, '5': 9, '10': 'name'},
    {'1': 'link', '3': 2, '4': 1, '5': 9, '10': 'link'},
    {'1': 'lost', '3': 3, '4': 3, '5': 9, '10': 'lost'},
  ],
};

/// Descriptor for `ExportedLink`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List exportedLinkDescriptor = $convert.base64Decode(
    'CgxFeHBvcnRlZExpbmsSEgoEbmFtZRgBIAEoCVIEbmFtZRISCgRsaW5rGAIgASgJUgRsaW5rEh'
    'IKBGxvc3QYAyADKAlSBGxvc3Q=');

@$core.Deprecated('Use changeHiddifySettingsRequestDescriptor instead')
const ChangeHiddifySettingsRequest$json = {
  '1': 'ChangeHiddifySettingsRequest',
  '2': [
    {
      '1': 'hiddify_settings_json',
      '3': 1,
      '4': 1,
      '5': 9,
      '10': 'hiddifySettingsJson'
    },
  ],
};

/// Descriptor for `ChangeHiddifySettingsRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List changeHiddifySettingsRequestDescriptor =
    $convert.base64Decode(
        'ChxDaGFuZ2VIaWRkaWZ5U2V0dGluZ3NSZXF1ZXN0EjIKFWhpZGRpZnlfc2V0dGluZ3NfanNvbh'
        'gBIAEoCVITaGlkZGlmeVNldHRpbmdzSnNvbg==');

@$core.Deprecated('Use generateConfigRequestDescriptor instead')
const GenerateConfigRequest$json = {
  '1': 'GenerateConfigRequest',
  '2': [
    {'1': 'path', '3': 1, '4': 1, '5': 9, '10': 'path'},
    {'1': 'temp_path', '3': 2, '4': 1, '5': 9, '10': 'tempPath'},
    {'1': 'debug', '3': 3, '4': 1, '5': 8, '10': 'debug'},
  ],
};

/// Descriptor for `GenerateConfigRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List generateConfigRequestDescriptor = $convert.base64Decode(
    'ChVHZW5lcmF0ZUNvbmZpZ1JlcXVlc3QSEgoEcGF0aBgBIAEoCVIEcGF0aBIbCgl0ZW1wX3BhdG'
    'gYAiABKAlSCHRlbXBQYXRoEhQKBWRlYnVnGAMgASgIUgVkZWJ1Zw==');

@$core.Deprecated('Use generateConfigResponseDescriptor instead')
const GenerateConfigResponse$json = {
  '1': 'GenerateConfigResponse',
  '2': [
    {'1': 'config_content', '3': 1, '4': 1, '5': 9, '10': 'configContent'},
  ],
};

/// Descriptor for `GenerateConfigResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List generateConfigResponseDescriptor =
    $convert.base64Decode(
        'ChZHZW5lcmF0ZUNvbmZpZ1Jlc3BvbnNlEiUKDmNvbmZpZ19jb250ZW50GAEgASgJUg1jb25maW'
        'dDb250ZW50');

@$core.Deprecated('Use selectOutboundRequestDescriptor instead')
const SelectOutboundRequest$json = {
  '1': 'SelectOutboundRequest',
  '2': [
    {'1': 'group_tag', '3': 1, '4': 1, '5': 9, '10': 'groupTag'},
    {'1': 'outbound_tag', '3': 2, '4': 1, '5': 9, '10': 'outboundTag'},
  ],
};

/// Descriptor for `SelectOutboundRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List selectOutboundRequestDescriptor = $convert.base64Decode(
    'ChVTZWxlY3RPdXRib3VuZFJlcXVlc3QSGwoJZ3JvdXBfdGFnGAEgASgJUghncm91cFRhZxIhCg'
    'xvdXRib3VuZF90YWcYAiABKAlSC291dGJvdW5kVGFn');

@$core.Deprecated('Use deepSearchRequestDescriptor instead')
const DeepSearchRequest$json = {
  '1': 'DeepSearchRequest',
  '2': [
    {'1': 'tag', '3': 1, '4': 1, '5': 9, '10': 'tag'},
  ],
};

/// Descriptor for `DeepSearchRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List deepSearchRequestDescriptor = $convert
    .base64Decode('ChFEZWVwU2VhcmNoUmVxdWVzdBIQCgN0YWcYASABKAlSA3RhZw==');

@$core.Deprecated('Use urlTestRequestDescriptor instead')
const UrlTestRequest$json = {
  '1': 'UrlTestRequest',
  '2': [
    {'1': 'tag', '3': 1, '4': 1, '5': 9, '10': 'tag'},
    {'1': 'tags', '3': 2, '4': 3, '5': 9, '10': 'tags'},
  ],
};

/// Descriptor for `UrlTestRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List urlTestRequestDescriptor = $convert.base64Decode(
    'Cg5VcmxUZXN0UmVxdWVzdBIQCgN0YWcYASABKAlSA3RhZxISCgR0YWdzGAIgAygJUgR0YWdz');

@$core.Deprecated('Use speedTestRequestDescriptor instead')
const SpeedTestRequest$json = {
  '1': 'SpeedTestRequest',
  '2': [
    {'1': 'tag', '3': 1, '4': 1, '5': 9, '10': 'tag'},
    {'1': 'size', '3': 2, '4': 1, '5': 3, '10': 'size'},
    {'1': 'parallel', '3': 3, '4': 1, '5': 5, '10': 'parallel'},
  ],
};

/// Descriptor for `SpeedTestRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List speedTestRequestDescriptor = $convert.base64Decode(
    'ChBTcGVlZFRlc3RSZXF1ZXN0EhAKA3RhZxgBIAEoCVIDdGFnEhIKBHNpemUYAiABKANSBHNpem'
    'USGgoIcGFyYWxsZWwYAyABKAVSCHBhcmFsbGVs');

@$core.Deprecated('Use generateWarpConfigRequestDescriptor instead')
const GenerateWarpConfigRequest$json = {
  '1': 'GenerateWarpConfigRequest',
  '2': [
    {'1': 'license_key', '3': 1, '4': 1, '5': 9, '10': 'licenseKey'},
    {'1': 'account_id', '3': 2, '4': 1, '5': 9, '10': 'accountId'},
    {'1': 'access_token', '3': 3, '4': 1, '5': 9, '10': 'accessToken'},
  ],
};

/// Descriptor for `GenerateWarpConfigRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List generateWarpConfigRequestDescriptor = $convert.base64Decode(
    'ChlHZW5lcmF0ZVdhcnBDb25maWdSZXF1ZXN0Eh8KC2xpY2Vuc2Vfa2V5GAEgASgJUgpsaWNlbn'
    'NlS2V5Eh0KCmFjY291bnRfaWQYAiABKAlSCWFjY291bnRJZBIhCgxhY2Nlc3NfdG9rZW4YAyAB'
    'KAlSC2FjY2Vzc1Rva2Vu');

@$core.Deprecated('Use setSystemProxyEnabledRequestDescriptor instead')
const SetSystemProxyEnabledRequest$json = {
  '1': 'SetSystemProxyEnabledRequest',
  '2': [
    {'1': 'is_enabled', '3': 1, '4': 1, '5': 8, '10': 'isEnabled'},
    {'1': 'address', '3': 2, '4': 1, '5': 9, '10': 'address'},
    {'1': 'support_socks', '3': 3, '4': 1, '5': 8, '10': 'supportSocks'},
  ],
};

/// Descriptor for `SetSystemProxyEnabledRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List setSystemProxyEnabledRequestDescriptor =
    $convert.base64Decode(
        'ChxTZXRTeXN0ZW1Qcm94eUVuYWJsZWRSZXF1ZXN0Eh0KCmlzX2VuYWJsZWQYASABKAhSCWlzRW'
        '5hYmxlZBIYCgdhZGRyZXNzGAIgASgJUgdhZGRyZXNzEiMKDXN1cHBvcnRfc29ja3MYAyABKAhS'
        'DHN1cHBvcnRTb2Nrcw==');

@$core.Deprecated('Use logMessageDescriptor instead')
const LogMessage$json = {
  '1': 'LogMessage',
  '2': [
    {
      '1': 'level',
      '3': 1,
      '4': 1,
      '5': 14,
      '6': '.hcore.LogLevel',
      '10': 'level'
    },
    {'1': 'type', '3': 2, '4': 1, '5': 14, '6': '.hcore.LogType', '10': 'type'},
    {'1': 'message', '3': 3, '4': 1, '5': 9, '10': 'message'},
    {
      '1': 'time',
      '3': 4,
      '4': 1,
      '5': 11,
      '6': '.google.protobuf.Timestamp',
      '10': 'time'
    },
  ],
};

/// Descriptor for `LogMessage`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List logMessageDescriptor = $convert.base64Decode(
    'CgpMb2dNZXNzYWdlEiUKBWxldmVsGAEgASgOMg8uaGNvcmUuTG9nTGV2ZWxSBWxldmVsEiIKBH'
    'R5cGUYAiABKA4yDi5oY29yZS5Mb2dUeXBlUgR0eXBlEhgKB21lc3NhZ2UYAyABKAlSB21lc3Nh'
    'Z2USLgoEdGltZRgEIAEoCzIaLmdvb2dsZS5wcm90b2J1Zi5UaW1lc3RhbXBSBHRpbWU=');

@$core.Deprecated('Use logRequestDescriptor instead')
const LogRequest$json = {
  '1': 'LogRequest',
  '2': [
    {
      '1': 'level',
      '3': 1,
      '4': 1,
      '5': 14,
      '6': '.hcore.LogLevel',
      '10': 'level'
    },
  ],
};

/// Descriptor for `LogRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List logRequestDescriptor = $convert.base64Decode(
    'CgpMb2dSZXF1ZXN0EiUKBWxldmVsGAEgASgOMg8uaGNvcmUuTG9nTGV2ZWxSBWxldmVs');

@$core.Deprecated('Use stopRequestDescriptor instead')
const StopRequest$json = {
  '1': 'StopRequest',
};

/// Descriptor for `StopRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List stopRequestDescriptor =
    $convert.base64Decode('CgtTdG9wUmVxdWVzdA==');

@$core.Deprecated('Use crashReportDescriptor instead')
const CrashReport$json = {
  '1': 'CrashReport',
  '2': [
    {'1': 'name', '3': 1, '4': 1, '5': 9, '10': 'name'},
    {'1': 'crashed_at', '3': 2, '4': 1, '5': 9, '10': 'crashedAt'},
    {'1': 'source', '3': 3, '4': 1, '5': 9, '10': 'source'},
    {'1': 'is_crash', '3': 4, '4': 1, '5': 8, '10': 'isCrash'},
  ],
};

/// Descriptor for `CrashReport`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List crashReportDescriptor = $convert.base64Decode(
    'CgtDcmFzaFJlcG9ydBISCgRuYW1lGAEgASgJUgRuYW1lEh0KCmNyYXNoZWRfYXQYAiABKAlSCW'
    'NyYXNoZWRBdBIWCgZzb3VyY2UYAyABKAlSBnNvdXJjZRIZCghpc19jcmFzaBgEIAEoCFIHaXND'
    'cmFzaA==');

@$core.Deprecated('Use crashReportListDescriptor instead')
const CrashReportList$json = {
  '1': 'CrashReportList',
  '2': [
    {
      '1': 'reports',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.hcore.CrashReport',
      '10': 'reports'
    },
  ],
};

/// Descriptor for `CrashReportList`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List crashReportListDescriptor = $convert.base64Decode(
    'Cg9DcmFzaFJlcG9ydExpc3QSLAoHcmVwb3J0cxgBIAMoCzISLmhjb3JlLkNyYXNoUmVwb3J0Ug'
    'dyZXBvcnRz');

@$core.Deprecated('Use exportDiagnosticsRequestDescriptor instead')
const ExportDiagnosticsRequest$json = {
  '1': 'ExportDiagnosticsRequest',
  '2': [
    {'1': 'destination_path', '3': 1, '4': 1, '5': 9, '10': 'destinationPath'},
    {
      '1': 'extra_files',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.hcore.ExportDiagnosticsRequest.ExtraFilesEntry',
      '10': 'extraFiles'
    },
    {'1': 'inline', '3': 3, '4': 1, '5': 8, '10': 'inline'},
    {'1': 'unencrypted', '3': 4, '4': 1, '5': 8, '10': 'unencrypted'},
    {
      '1': 'generic_files',
      '3': 5,
      '4': 3,
      '5': 11,
      '6': '.hcore.ExportDiagnosticsRequest.GenericFilesEntry',
      '10': 'genericFiles'
    },
  ],
  '3': [
    ExportDiagnosticsRequest_ExtraFilesEntry$json,
    ExportDiagnosticsRequest_GenericFilesEntry$json
  ],
};

@$core.Deprecated('Use exportDiagnosticsRequestDescriptor instead')
const ExportDiagnosticsRequest_ExtraFilesEntry$json = {
  '1': 'ExtraFilesEntry',
  '2': [
    {'1': 'key', '3': 1, '4': 1, '5': 9, '10': 'key'},
    {'1': 'value', '3': 2, '4': 1, '5': 12, '10': 'value'},
  ],
  '7': {'7': true},
};

@$core.Deprecated('Use exportDiagnosticsRequestDescriptor instead')
const ExportDiagnosticsRequest_GenericFilesEntry$json = {
  '1': 'GenericFilesEntry',
  '2': [
    {'1': 'key', '3': 1, '4': 1, '5': 9, '10': 'key'},
    {'1': 'value', '3': 2, '4': 1, '5': 12, '10': 'value'},
  ],
  '7': {'7': true},
};

/// Descriptor for `ExportDiagnosticsRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List exportDiagnosticsRequestDescriptor = $convert.base64Decode(
    'ChhFeHBvcnREaWFnbm9zdGljc1JlcXVlc3QSKQoQZGVzdGluYXRpb25fcGF0aBgBIAEoCVIPZG'
    'VzdGluYXRpb25QYXRoElAKC2V4dHJhX2ZpbGVzGAIgAygLMi8uaGNvcmUuRXhwb3J0RGlhZ25v'
    'c3RpY3NSZXF1ZXN0LkV4dHJhRmlsZXNFbnRyeVIKZXh0cmFGaWxlcxIWCgZpbmxpbmUYAyABKA'
    'hSBmlubGluZRIgCgt1bmVuY3J5cHRlZBgEIAEoCFILdW5lbmNyeXB0ZWQSVgoNZ2VuZXJpY19m'
    'aWxlcxgFIAMoCzIxLmhjb3JlLkV4cG9ydERpYWdub3N0aWNzUmVxdWVzdC5HZW5lcmljRmlsZX'
    'NFbnRyeVIMZ2VuZXJpY0ZpbGVzGj0KD0V4dHJhRmlsZXNFbnRyeRIQCgNrZXkYASABKAlSA2tl'
    'eRIUCgV2YWx1ZRgCIAEoDFIFdmFsdWU6AjgBGj8KEUdlbmVyaWNGaWxlc0VudHJ5EhAKA2tleR'
    'gBIAEoCVIDa2V5EhQKBXZhbHVlGAIgASgMUgV2YWx1ZToCOAE=');

@$core.Deprecated('Use exportDiagnosticsResponseDescriptor instead')
const ExportDiagnosticsResponse$json = {
  '1': 'ExportDiagnosticsResponse',
  '2': [
    {'1': 'path', '3': 1, '4': 1, '5': 9, '10': 'path'},
    {'1': 'content', '3': 2, '4': 1, '5': 12, '10': 'content'},
    {'1': 'encrypted', '3': 3, '4': 1, '5': 8, '10': 'encrypted'},
  ],
};

/// Descriptor for `ExportDiagnosticsResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List exportDiagnosticsResponseDescriptor =
    $convert.base64Decode(
        'ChlFeHBvcnREaWFnbm9zdGljc1Jlc3BvbnNlEhIKBHBhdGgYASABKAlSBHBhdGgSGAoHY29udG'
        'VudBgCIAEoDFIHY29udGVudBIcCgllbmNyeXB0ZWQYAyABKAhSCWVuY3J5cHRlZA==');

@$core.Deprecated('Use lANIPResponseDescriptor instead')
const LANIPResponse$json = {
  '1': 'LANIPResponse',
  '2': [
    {'1': 'ip', '3': 1, '4': 1, '5': 9, '10': 'ip'},
  ],
};

/// Descriptor for `LANIPResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List lANIPResponseDescriptor =
    $convert.base64Decode('Cg1MQU5JUFJlc3BvbnNlEg4KAmlwGAEgASgJUgJpcA==');

@$core.Deprecated('Use isAdminResponseDescriptor instead')
const IsAdminResponse$json = {
  '1': 'IsAdminResponse',
  '2': [
    {'1': 'is_admin', '3': 1, '4': 1, '5': 8, '10': 'isAdmin'},
  ],
};

/// Descriptor for `IsAdminResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List isAdminResponseDescriptor = $convert.base64Decode(
    'Cg9Jc0FkbWluUmVzcG9uc2USGQoIaXNfYWRtaW4YASABKAhSB2lzQWRtaW4=');

@$core.Deprecated('Use coreVersionResponseDescriptor instead')
const CoreVersionResponse$json = {
  '1': 'CoreVersionResponse',
  '2': [
    {'1': 'version', '3': 1, '4': 1, '5': 9, '10': 'version'},
    {'1': 'commit', '3': 2, '4': 1, '5': 9, '10': 'commit'},
  ],
};

/// Descriptor for `CoreVersionResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List coreVersionResponseDescriptor = $convert.base64Decode(
    'ChNDb3JlVmVyc2lvblJlc3BvbnNlEhgKB3ZlcnNpb24YASABKAlSB3ZlcnNpb24SFgoGY29tbW'
    'l0GAIgASgJUgZjb21taXQ=');

@$core.Deprecated('Use adminNeededProxyDescriptor instead')
const AdminNeededProxy$json = {
  '1': 'AdminNeededProxy',
  '2': [
    {'1': 'tag', '3': 1, '4': 1, '5': 9, '10': 'tag'},
    {'1': 'summary', '3': 2, '4': 1, '5': 9, '10': 'summary'},
    {'1': 'detail', '3': 3, '4': 1, '5': 9, '10': 'detail'},
  ],
};

/// Descriptor for `AdminNeededProxy`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List adminNeededProxyDescriptor = $convert.base64Decode(
    'ChBBZG1pbk5lZWRlZFByb3h5EhAKA3RhZxgBIAEoCVIDdGFnEhgKB3N1bW1hcnkYAiABKAlSB3'
    'N1bW1hcnkSFgoGZGV0YWlsGAMgASgJUgZkZXRhaWw=');

@$core.Deprecated('Use needAdminBgServiceRequestDescriptor instead')
const NeedAdminBgServiceRequest$json = {
  '1': 'NeedAdminBgServiceRequest',
  '2': [
    {'1': 'service_mode', '3': 1, '4': 1, '5': 9, '10': 'serviceMode'},
    {
      '1': 'hiddify_settings_json',
      '3': 2,
      '4': 1,
      '5': 9,
      '10': 'hiddifySettingsJson'
    },
    {
      '1': 'admin_preference',
      '3': 3,
      '4': 1,
      '5': 14,
      '6': '.hcore.AdminPreference',
      '10': 'adminPreference'
    },
    {
      '1': 'privilege_error_remembered',
      '3': 4,
      '4': 1,
      '5': 8,
      '10': 'privilegeErrorRemembered'
    },
  ],
};

/// Descriptor for `NeedAdminBgServiceRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List needAdminBgServiceRequestDescriptor = $convert.base64Decode(
    'ChlOZWVkQWRtaW5CZ1NlcnZpY2VSZXF1ZXN0EiEKDHNlcnZpY2VfbW9kZRgBIAEoCVILc2Vydm'
    'ljZU1vZGUSMgoVaGlkZGlmeV9zZXR0aW5nc19qc29uGAIgASgJUhNoaWRkaWZ5U2V0dGluZ3NK'
    'c29uEkEKEGFkbWluX3ByZWZlcmVuY2UYAyABKA4yFi5oY29yZS5BZG1pblByZWZlcmVuY2VSD2'
    'FkbWluUHJlZmVyZW5jZRI8Chpwcml2aWxlZ2VfZXJyb3JfcmVtZW1iZXJlZBgEIAEoCFIYcHJp'
    'dmlsZWdlRXJyb3JSZW1lbWJlcmVk');

@$core.Deprecated('Use needAdminBgServiceResponseDescriptor instead')
const NeedAdminBgServiceResponse$json = {
  '1': 'NeedAdminBgServiceResponse',
  '2': [
    {
      '1': 'decision',
      '3': 1,
      '4': 1,
      '5': 14,
      '6': '.hcore.AdminBgServiceDecision',
      '10': 'decision'
    },
    {
      '1': 'admin_needed_proxies',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.hcore.AdminNeededProxy',
      '10': 'adminNeededProxies'
    },
  ],
};

/// Descriptor for `NeedAdminBgServiceResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List needAdminBgServiceResponseDescriptor =
    $convert.base64Decode(
        'ChpOZWVkQWRtaW5CZ1NlcnZpY2VSZXNwb25zZRI5CghkZWNpc2lvbhgBIAEoDjIdLmhjb3JlLk'
        'FkbWluQmdTZXJ2aWNlRGVjaXNpb25SCGRlY2lzaW9uEkkKFGFkbWluX25lZWRlZF9wcm94aWVz'
        'GAIgAygLMhcuaGNvcmUuQWRtaW5OZWVkZWRQcm94eVISYWRtaW5OZWVkZWRQcm94aWVz');

@$core.Deprecated('Use ensureAdminBgServiceRequestDescriptor instead')
const EnsureAdminBgServiceRequest$json = {
  '1': 'EnsureAdminBgServiceRequest',
  '2': [
    {'1': 'config_content', '3': 1, '4': 1, '5': 9, '10': 'configContent'},
    {'1': 'config_name', '3': 2, '4': 1, '5': 9, '10': 'configName'},
    {'1': 'settings_json', '3': 3, '4': 1, '5': 9, '10': 'settingsJson'},
    {
      '1': 'resources',
      '3': 4,
      '4': 3,
      '5': 11,
      '6': '.hcore.EnsureAdminBgServiceRequest.ResourcesEntry',
      '10': 'resources'
    },
    {
      '1': 'disable_memory_limit',
      '3': 5,
      '4': 1,
      '5': 8,
      '10': 'disableMemoryLimit'
    },
    {'1': 'owner_pid', '3': 6, '4': 1, '5': 5, '10': 'ownerPid'},
    {'1': 'cli_path', '3': 7, '4': 1, '5': 9, '10': 'cliPath'},
    {'1': 'owner_user', '3': 8, '4': 1, '5': 9, '10': 'ownerUser'},
    {'1': 'proxy_only', '3': 9, '4': 1, '5': 8, '10': 'proxyOnly'},
  ],
  '3': [EnsureAdminBgServiceRequest_ResourcesEntry$json],
};

@$core.Deprecated('Use ensureAdminBgServiceRequestDescriptor instead')
const EnsureAdminBgServiceRequest_ResourcesEntry$json = {
  '1': 'ResourcesEntry',
  '2': [
    {'1': 'key', '3': 1, '4': 1, '5': 9, '10': 'key'},
    {'1': 'value', '3': 2, '4': 1, '5': 12, '10': 'value'},
  ],
  '7': {'7': true},
};

/// Descriptor for `EnsureAdminBgServiceRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List ensureAdminBgServiceRequestDescriptor = $convert.base64Decode(
    'ChtFbnN1cmVBZG1pbkJnU2VydmljZVJlcXVlc3QSJQoOY29uZmlnX2NvbnRlbnQYASABKAlSDW'
    'NvbmZpZ0NvbnRlbnQSHwoLY29uZmlnX25hbWUYAiABKAlSCmNvbmZpZ05hbWUSIwoNc2V0dGlu'
    'Z3NfanNvbhgDIAEoCVIMc2V0dGluZ3NKc29uEk8KCXJlc291cmNlcxgEIAMoCzIxLmhjb3JlLk'
    'Vuc3VyZUFkbWluQmdTZXJ2aWNlUmVxdWVzdC5SZXNvdXJjZXNFbnRyeVIJcmVzb3VyY2VzEjAK'
    'FGRpc2FibGVfbWVtb3J5X2xpbWl0GAUgASgIUhJkaXNhYmxlTWVtb3J5TGltaXQSGwoJb3duZX'
    'JfcGlkGAYgASgFUghvd25lclBpZBIZCghjbGlfcGF0aBgHIAEoCVIHY2xpUGF0aBIdCgpvd25l'
    'cl91c2VyGAggASgJUglvd25lclVzZXISHQoKcHJveHlfb25seRgJIAEoCFIJcHJveHlPbmx5Gj'
    'wKDlJlc291cmNlc0VudHJ5EhAKA2tleRgBIAEoCVIDa2V5EhQKBXZhbHVlGAIgASgMUgV2YWx1'
    'ZToCOAE=');

@$core.Deprecated('Use ensureAdminBgServiceEventDescriptor instead')
const EnsureAdminBgServiceEvent$json = {
  '1': 'EnsureAdminBgServiceEvent',
  '2': [
    {
      '1': 'progress',
      '3': 1,
      '4': 1,
      '5': 14,
      '6': '.hcore.EnsureAdminBgServiceProgress',
      '10': 'progress'
    },
    {'1': 'message', '3': 2, '4': 1, '5': 9, '10': 'message'},
    {'1': 'service_port', '3': 3, '4': 1, '5': 13, '10': 'servicePort'},
  ],
};

/// Descriptor for `EnsureAdminBgServiceEvent`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List ensureAdminBgServiceEventDescriptor = $convert.base64Decode(
    'ChlFbnN1cmVBZG1pbkJnU2VydmljZUV2ZW50Ej8KCHByb2dyZXNzGAEgASgOMiMuaGNvcmUuRW'
    '5zdXJlQWRtaW5CZ1NlcnZpY2VQcm9ncmVzc1IIcHJvZ3Jlc3MSGAoHbWVzc2FnZRgCIAEoCVIH'
    'bWVzc2FnZRIhCgxzZXJ2aWNlX3BvcnQYAyABKA1SC3NlcnZpY2VQb3J0');

@$core.Deprecated('Use fetchUrlRequestDescriptor instead')
const FetchUrlRequest$json = {
  '1': 'FetchUrlRequest',
  '2': [
    {'1': 'url', '3': 1, '4': 1, '5': 9, '10': 'url'},
    {'1': 'user_agent', '3': 2, '4': 1, '5': 9, '10': 'userAgent'},
    {'1': 'timeout_ms', '3': 3, '4': 1, '5': 5, '10': 'timeoutMs'},
    {
      '1': 'headers',
      '3': 4,
      '4': 3,
      '5': 11,
      '6': '.hcore.HttpHeader',
      '10': 'headers'
    },
    {'1': 'github_proxy', '3': 5, '4': 1, '5': 9, '10': 'githubProxy'},
    {'1': 'proxy', '3': 6, '4': 1, '5': 9, '10': 'proxy'},
    {'1': 'vpn', '3': 7, '4': 1, '5': 8, '10': 'vpn'},
    {'1': 'other_user_agents', '3': 8, '4': 3, '5': 9, '10': 'otherUserAgents'},
    {'1': 'trusted_key', '3': 9, '4': 1, '5': 9, '10': 'trustedKey'},
  ],
};

/// Descriptor for `FetchUrlRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List fetchUrlRequestDescriptor = $convert.base64Decode(
    'Cg9GZXRjaFVybFJlcXVlc3QSEAoDdXJsGAEgASgJUgN1cmwSHQoKdXNlcl9hZ2VudBgCIAEoCV'
    'IJdXNlckFnZW50Eh0KCnRpbWVvdXRfbXMYAyABKAVSCXRpbWVvdXRNcxIrCgdoZWFkZXJzGAQg'
    'AygLMhEuaGNvcmUuSHR0cEhlYWRlclIHaGVhZGVycxIhCgxnaXRodWJfcHJveHkYBSABKAlSC2'
    'dpdGh1YlByb3h5EhQKBXByb3h5GAYgASgJUgVwcm94eRIQCgN2cG4YByABKAhSA3ZwbhIqChFv'
    'dGhlcl91c2VyX2FnZW50cxgIIAMoCVIPb3RoZXJVc2VyQWdlbnRzEh8KC3RydXN0ZWRfa2V5GA'
    'kgASgJUgp0cnVzdGVkS2V5');

@$core.Deprecated('Use httpHeaderDescriptor instead')
const HttpHeader$json = {
  '1': 'HttpHeader',
  '2': [
    {'1': 'name', '3': 1, '4': 1, '5': 9, '10': 'name'},
    {'1': 'value', '3': 2, '4': 1, '5': 9, '10': 'value'},
  ],
};

/// Descriptor for `HttpHeader`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List httpHeaderDescriptor = $convert.base64Decode(
    'CgpIdHRwSGVhZGVyEhIKBG5hbWUYASABKAlSBG5hbWUSFAoFdmFsdWUYAiABKAlSBXZhbHVl');

@$core.Deprecated('Use fetchUrlResponseDescriptor instead')
const FetchUrlResponse$json = {
  '1': 'FetchUrlResponse',
  '2': [
    {'1': 'status_code', '3': 1, '4': 1, '5': 5, '10': 'statusCode'},
    {
      '1': 'headers',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.hcore.HttpHeader',
      '10': 'headers'
    },
    {'1': 'body', '3': 3, '4': 1, '5': 12, '10': 'body'},
    {
      '1': 'error',
      '3': 4,
      '4': 1,
      '5': 14,
      '6': '.hcore.FetchUrlError',
      '10': 'error'
    },
    {'1': 'error_detail', '3': 5, '4': 1, '5': 9, '10': 'errorDetail'},
    {'1': 'via', '3': 6, '4': 1, '5': 9, '10': 'via'},
    {'1': 'certificate_key', '3': 7, '4': 1, '5': 9, '10': 'certificateKey'},
  ],
};

/// Descriptor for `FetchUrlResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List fetchUrlResponseDescriptor = $convert.base64Decode(
    'ChBGZXRjaFVybFJlc3BvbnNlEh8KC3N0YXR1c19jb2RlGAEgASgFUgpzdGF0dXNDb2RlEisKB2'
    'hlYWRlcnMYAiADKAsyES5oY29yZS5IdHRwSGVhZGVyUgdoZWFkZXJzEhIKBGJvZHkYAyABKAxS'
    'BGJvZHkSKgoFZXJyb3IYBCABKA4yFC5oY29yZS5GZXRjaFVybEVycm9yUgVlcnJvchIhCgxlcn'
    'Jvcl9kZXRhaWwYBSABKAlSC2Vycm9yRGV0YWlsEhAKA3ZpYRgGIAEoCVIDdmlhEicKD2NlcnRp'
    'ZmljYXRlX2tleRgHIAEoCVIOY2VydGlmaWNhdGVLZXk=');

@$core.Deprecated('Use serviceCheckRequestDescriptor instead')
const ServiceCheckRequest$json = {
  '1': 'ServiceCheckRequest',
  '2': [
    {'1': 'tag', '3': 1, '4': 1, '5': 9, '10': 'tag'},
  ],
};

/// Descriptor for `ServiceCheckRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List serviceCheckRequestDescriptor = $convert
    .base64Decode('ChNTZXJ2aWNlQ2hlY2tSZXF1ZXN0EhAKA3RhZxgBIAEoCVIDdGFn');

@$core.Deprecated('Use serviceCheckResultDescriptor instead')
const ServiceCheckResult$json = {
  '1': 'ServiceCheckResult',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
    {
      '1': 'category',
      '3': 2,
      '4': 1,
      '5': 14,
      '6': '.hcore.ServiceCategory',
      '10': 'category'
    },
    {
      '1': 'status',
      '3': 3,
      '4': 1,
      '5': 14,
      '6': '.hcore.ServiceStatus',
      '10': 'status'
    },
    {'1': 'region', '3': 4, '4': 1, '5': 9, '10': 'region'},
    {'1': 'detail', '3': 5, '4': 1, '5': 9, '10': 'detail'},
    {'1': 'about', '3': 6, '4': 1, '5': 9, '10': 'about'},
    {
      '1': 'steps',
      '3': 7,
      '4': 3,
      '5': 11,
      '6': '.hcore.ServiceCheckStep',
      '10': 'steps'
    },
  ],
};

/// Descriptor for `ServiceCheckResult`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List serviceCheckResultDescriptor = $convert.base64Decode(
    'ChJTZXJ2aWNlQ2hlY2tSZXN1bHQSDgoCaWQYASABKAlSAmlkEjIKCGNhdGVnb3J5GAIgASgOMh'
    'YuaGNvcmUuU2VydmljZUNhdGVnb3J5UghjYXRlZ29yeRIsCgZzdGF0dXMYAyABKA4yFC5oY29y'
    'ZS5TZXJ2aWNlU3RhdHVzUgZzdGF0dXMSFgoGcmVnaW9uGAQgASgJUgZyZWdpb24SFgoGZGV0YW'
    'lsGAUgASgJUgZkZXRhaWwSFAoFYWJvdXQYBiABKAlSBWFib3V0Ei0KBXN0ZXBzGAcgAygLMhcu'
    'aGNvcmUuU2VydmljZUNoZWNrU3RlcFIFc3RlcHM=');

@$core.Deprecated('Use serviceCheckStepDescriptor instead')
const ServiceCheckStep$json = {
  '1': 'ServiceCheckStep',
  '2': [
    {'1': 'url', '3': 1, '4': 1, '5': 9, '10': 'url'},
    {'1': 'code', '3': 2, '4': 1, '5': 5, '10': 'code'},
    {'1': 'location', '3': 3, '4': 1, '5': 9, '10': 'location'},
    {'1': 'redirects', '3': 4, '4': 3, '5': 9, '10': 'redirects'},
    {'1': 'duration_ms', '3': 5, '4': 1, '5': 3, '10': 'durationMs'},
    {'1': 'error', '3': 6, '4': 1, '5': 9, '10': 'error'},
    {'1': 'size', '3': 7, '4': 1, '5': 3, '10': 'size'},
    {'1': 'content_type', '3': 8, '4': 1, '5': 9, '10': 'contentType'},
    {'1': 'server', '3': 9, '4': 1, '5': 9, '10': 'server'},
    {'1': 'found', '3': 10, '4': 3, '5': 9, '10': 'found'},
    {'1': 'excerpt', '3': 11, '4': 1, '5': 9, '10': 'excerpt'},
    {'1': 'method', '3': 12, '4': 1, '5': 9, '10': 'method'},
  ],
};

/// Descriptor for `ServiceCheckStep`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List serviceCheckStepDescriptor = $convert.base64Decode(
    'ChBTZXJ2aWNlQ2hlY2tTdGVwEhAKA3VybBgBIAEoCVIDdXJsEhIKBGNvZGUYAiABKAVSBGNvZG'
    'USGgoIbG9jYXRpb24YAyABKAlSCGxvY2F0aW9uEhwKCXJlZGlyZWN0cxgEIAMoCVIJcmVkaXJl'
    'Y3RzEh8KC2R1cmF0aW9uX21zGAUgASgDUgpkdXJhdGlvbk1zEhQKBWVycm9yGAYgASgJUgVlcn'
    'JvchISCgRzaXplGAcgASgDUgRzaXplEiEKDGNvbnRlbnRfdHlwZRgIIAEoCVILY29udGVudFR5'
    'cGUSFgoGc2VydmVyGAkgASgJUgZzZXJ2ZXISFAoFZm91bmQYCiADKAlSBWZvdW5kEhgKB2V4Y2'
    'VycHQYCyABKAlSB2V4Y2VycHQSFgoGbWV0aG9kGAwgASgJUgZtZXRob2Q=');

@$core.Deprecated('Use serviceCheckReportDescriptor instead')
const ServiceCheckReport$json = {
  '1': 'ServiceCheckReport',
  '2': [
    {'1': 'tag', '3': 1, '4': 1, '5': 9, '10': 'tag'},
    {
      '1': 'results',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.hcore.ServiceCheckResult',
      '10': 'results'
    },
    {'1': 'done', '3': 3, '4': 1, '5': 8, '10': 'done'},
    {'1': 'ip', '3': 4, '4': 1, '5': 9, '10': 'ip'},
    {
      '1': 'address',
      '3': 5,
      '4': 1,
      '5': 11,
      '6': '.hcore.ServiceCheckAddress',
      '10': 'address'
    },
  ],
};

/// Descriptor for `ServiceCheckReport`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List serviceCheckReportDescriptor = $convert.base64Decode(
    'ChJTZXJ2aWNlQ2hlY2tSZXBvcnQSEAoDdGFnGAEgASgJUgN0YWcSMwoHcmVzdWx0cxgCIAMoCz'
    'IZLmhjb3JlLlNlcnZpY2VDaGVja1Jlc3VsdFIHcmVzdWx0cxISCgRkb25lGAMgASgIUgRkb25l'
    'Eg4KAmlwGAQgASgJUgJpcBI0CgdhZGRyZXNzGAUgASgLMhouaGNvcmUuU2VydmljZUNoZWNrQW'
    'RkcmVzc1IHYWRkcmVzcw==');

@$core.Deprecated('Use serviceCheckAddressDescriptor instead')
const ServiceCheckAddress$json = {
  '1': 'ServiceCheckAddress',
  '2': [
    {'1': 'ip', '3': 1, '4': 1, '5': 9, '10': 'ip'},
    {'1': 'country_code', '3': 2, '4': 1, '5': 9, '10': 'countryCode'},
    {'1': 'country', '3': 3, '4': 1, '5': 9, '10': 'country'},
    {'1': 'region', '3': 4, '4': 1, '5': 9, '10': 'region'},
    {'1': 'city', '3': 5, '4': 1, '5': 9, '10': 'city'},
    {'1': 'asn', '3': 6, '4': 1, '5': 9, '10': 'asn'},
    {'1': 'org', '3': 7, '4': 1, '5': 9, '10': 'org'},
    {'1': 'isp', '3': 8, '4': 1, '5': 9, '10': 'isp'},
    {'1': 'timezone', '3': 9, '4': 1, '5': 9, '10': 'timezone'},
    {'1': 'latitude', '3': 10, '4': 1, '5': 1, '10': 'latitude'},
    {'1': 'longitude', '3': 11, '4': 1, '5': 1, '10': 'longitude'},
    {'1': 'datacenter', '3': 12, '4': 1, '5': 8, '10': 'datacenter'},
    {'1': 'vpn', '3': 13, '4': 1, '5': 8, '10': 'vpn'},
    {'1': 'proxy', '3': 14, '4': 1, '5': 8, '10': 'proxy'},
    {'1': 'tor', '3': 15, '4': 1, '5': 8, '10': 'tor'},
    {'1': 'mobile', '3': 16, '4': 1, '5': 8, '10': 'mobile'},
    {'1': 'risk_score', '3': 17, '4': 1, '5': 5, '10': 'riskScore'},
    {'1': 'source', '3': 18, '4': 1, '5': 9, '10': 'source'},
  ],
};

/// Descriptor for `ServiceCheckAddress`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List serviceCheckAddressDescriptor = $convert.base64Decode(
    'ChNTZXJ2aWNlQ2hlY2tBZGRyZXNzEg4KAmlwGAEgASgJUgJpcBIhCgxjb3VudHJ5X2NvZGUYAi'
    'ABKAlSC2NvdW50cnlDb2RlEhgKB2NvdW50cnkYAyABKAlSB2NvdW50cnkSFgoGcmVnaW9uGAQg'
    'ASgJUgZyZWdpb24SEgoEY2l0eRgFIAEoCVIEY2l0eRIQCgNhc24YBiABKAlSA2FzbhIQCgNvcm'
    'cYByABKAlSA29yZxIQCgNpc3AYCCABKAlSA2lzcBIaCgh0aW1lem9uZRgJIAEoCVIIdGltZXpv'
    'bmUSGgoIbGF0aXR1ZGUYCiABKAFSCGxhdGl0dWRlEhwKCWxvbmdpdHVkZRgLIAEoAVIJbG9uZ2'
    'l0dWRlEh4KCmRhdGFjZW50ZXIYDCABKAhSCmRhdGFjZW50ZXISEAoDdnBuGA0gASgIUgN2cG4S'
    'FAoFcHJveHkYDiABKAhSBXByb3h5EhAKA3RvchgPIAEoCFIDdG9yEhYKBm1vYmlsZRgQIAEoCF'
    'IGbW9iaWxlEh0KCnJpc2tfc2NvcmUYESABKAVSCXJpc2tTY29yZRIWCgZzb3VyY2UYEiABKAlS'
    'BnNvdXJjZQ==');

@$core.Deprecated('Use networkCheckTargetDescriptor instead')
const NetworkCheckTarget$json = {
  '1': 'NetworkCheckTarget',
  '2': [
    {'1': 'name', '3': 1, '4': 1, '5': 9, '10': 'name'},
    {
      '1': 'status',
      '3': 2,
      '4': 1,
      '5': 14,
      '6': '.hcore.NetworkCheckStatus',
      '10': 'status'
    },
    {'1': 'duration_ms', '3': 3, '4': 1, '5': 3, '10': 'durationMs'},
    {'1': 'detail', '3': 4, '4': 1, '5': 9, '10': 'detail'},
  ],
};

/// Descriptor for `NetworkCheckTarget`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List networkCheckTargetDescriptor = $convert.base64Decode(
    'ChJOZXR3b3JrQ2hlY2tUYXJnZXQSEgoEbmFtZRgBIAEoCVIEbmFtZRIxCgZzdGF0dXMYAiABKA'
    '4yGS5oY29yZS5OZXR3b3JrQ2hlY2tTdGF0dXNSBnN0YXR1cxIfCgtkdXJhdGlvbl9tcxgDIAEo'
    'A1IKZHVyYXRpb25NcxIWCgZkZXRhaWwYBCABKAlSBmRldGFpbA==');

@$core.Deprecated('Use networkCheckResultDescriptor instead')
const NetworkCheckResult$json = {
  '1': 'NetworkCheckResult',
  '2': [
    {
      '1': 'id',
      '3': 1,
      '4': 1,
      '5': 14,
      '6': '.hcore.NetworkCheckId',
      '10': 'id'
    },
    {
      '1': 'status',
      '3': 2,
      '4': 1,
      '5': 14,
      '6': '.hcore.NetworkCheckStatus',
      '10': 'status'
    },
    {
      '1': 'targets',
      '3': 3,
      '4': 3,
      '5': 11,
      '6': '.hcore.NetworkCheckTarget',
      '10': 'targets'
    },
  ],
};

/// Descriptor for `NetworkCheckResult`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List networkCheckResultDescriptor = $convert.base64Decode(
    'ChJOZXR3b3JrQ2hlY2tSZXN1bHQSJQoCaWQYASABKA4yFS5oY29yZS5OZXR3b3JrQ2hlY2tJZF'
    'ICaWQSMQoGc3RhdHVzGAIgASgOMhkuaGNvcmUuTmV0d29ya0NoZWNrU3RhdHVzUgZzdGF0dXMS'
    'MwoHdGFyZ2V0cxgDIAMoCzIZLmhjb3JlLk5ldHdvcmtDaGVja1RhcmdldFIHdGFyZ2V0cw==');

@$core.Deprecated('Use networkCheckReportDescriptor instead')
const NetworkCheckReport$json = {
  '1': 'NetworkCheckReport',
  '2': [
    {
      '1': 'results',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.hcore.NetworkCheckResult',
      '10': 'results'
    },
    {'1': 'done', '3': 2, '4': 1, '5': 8, '10': 'done'},
    {
      '1': 'suggestion',
      '3': 3,
      '4': 1,
      '5': 14,
      '6': '.hcore.NetworkSuggestion',
      '10': 'suggestion'
    },
  ],
};

/// Descriptor for `NetworkCheckReport`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List networkCheckReportDescriptor = $convert.base64Decode(
    'ChJOZXR3b3JrQ2hlY2tSZXBvcnQSMwoHcmVzdWx0cxgBIAMoCzIZLmhjb3JlLk5ldHdvcmtDaG'
    'Vja1Jlc3VsdFIHcmVzdWx0cxISCgRkb25lGAIgASgIUgRkb25lEjgKCnN1Z2dlc3Rpb24YAyAB'
    'KA4yGC5oY29yZS5OZXR3b3JrU3VnZ2VzdGlvblIKc3VnZ2VzdGlvbg==');

@$core.Deprecated('Use filternetReportRequestDescriptor instead')
const FilternetReportRequest$json = {
  '1': 'FilternetReportRequest',
  '2': [
    {'1': 'lang', '3': 1, '4': 1, '5': 9, '10': 'lang'},
    {'1': 'region', '3': 2, '4': 1, '5': 9, '10': 'region'},
    {'1': 'quick', '3': 3, '4': 1, '5': 8, '10': 'quick'},
  ],
};

/// Descriptor for `FilternetReportRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List filternetReportRequestDescriptor =
    $convert.base64Decode(
        'ChZGaWx0ZXJuZXRSZXBvcnRSZXF1ZXN0EhIKBGxhbmcYASABKAlSBGxhbmcSFgoGcmVnaW9uGA'
        'IgASgJUgZyZWdpb24SFAoFcXVpY2sYAyABKAhSBXF1aWNr');

@$core.Deprecated('Use filternetReportEventDescriptor instead')
const FilternetReportEvent$json = {
  '1': 'FilternetReportEvent',
  '2': [
    {'1': 'stage', '3': 1, '4': 1, '5': 9, '10': 'stage'},
    {'1': 'percent', '3': 2, '4': 1, '5': 5, '10': 'percent'},
    {'1': 'detail', '3': 3, '4': 1, '5': 9, '10': 'detail'},
    {'1': 'done', '3': 4, '4': 1, '5': 8, '10': 'done'},
    {'1': 'html', '3': 5, '4': 1, '5': 12, '10': 'html'},
  ],
};

/// Descriptor for `FilternetReportEvent`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List filternetReportEventDescriptor = $convert.base64Decode(
    'ChRGaWx0ZXJuZXRSZXBvcnRFdmVudBIUCgVzdGFnZRgBIAEoCVIFc3RhZ2USGAoHcGVyY2VudB'
    'gCIAEoBVIHcGVyY2VudBIWCgZkZXRhaWwYAyABKAlSBmRldGFpbBISCgRkb25lGAQgASgIUgRk'
    'b25lEhIKBGh0bWwYBSABKAxSBGh0bWw=');

@$core.Deprecated('Use connectionDescriptor instead')
const Connection$json = {
  '1': 'Connection',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
    {'1': 'network', '3': 2, '4': 1, '5': 9, '10': 'network'},
    {'1': 'inbound', '3': 3, '4': 1, '5': 9, '10': 'inbound'},
    {'1': 'inbound_type', '3': 4, '4': 1, '5': 9, '10': 'inboundType'},
    {'1': 'source', '3': 5, '4': 1, '5': 9, '10': 'source'},
    {'1': 'destination', '3': 6, '4': 1, '5': 9, '10': 'destination'},
    {'1': 'host', '3': 7, '4': 1, '5': 9, '10': 'host'},
    {'1': 'protocol', '3': 8, '4': 1, '5': 9, '10': 'protocol'},
    {'1': 'process', '3': 9, '4': 1, '5': 9, '10': 'process'},
    {'1': 'rule', '3': 10, '4': 1, '5': 9, '10': 'rule'},
    {'1': 'chain', '3': 11, '4': 3, '5': 9, '10': 'chain'},
    {'1': 'upload', '3': 12, '4': 1, '5': 3, '10': 'upload'},
    {'1': 'download', '3': 13, '4': 1, '5': 3, '10': 'download'},
    {'1': 'upload_speed', '3': 14, '4': 1, '5': 3, '10': 'uploadSpeed'},
    {'1': 'download_speed', '3': 15, '4': 1, '5': 3, '10': 'downloadSpeed'},
    {'1': 'started_at', '3': 16, '4': 1, '5': 3, '10': 'startedAt'},
  ],
};

/// Descriptor for `Connection`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List connectionDescriptor = $convert.base64Decode(
    'CgpDb25uZWN0aW9uEg4KAmlkGAEgASgJUgJpZBIYCgduZXR3b3JrGAIgASgJUgduZXR3b3JrEh'
    'gKB2luYm91bmQYAyABKAlSB2luYm91bmQSIQoMaW5ib3VuZF90eXBlGAQgASgJUgtpbmJvdW5k'
    'VHlwZRIWCgZzb3VyY2UYBSABKAlSBnNvdXJjZRIgCgtkZXN0aW5hdGlvbhgGIAEoCVILZGVzdG'
    'luYXRpb24SEgoEaG9zdBgHIAEoCVIEaG9zdBIaCghwcm90b2NvbBgIIAEoCVIIcHJvdG9jb2wS'
    'GAoHcHJvY2VzcxgJIAEoCVIHcHJvY2VzcxISCgRydWxlGAogASgJUgRydWxlEhQKBWNoYWluGA'
    'sgAygJUgVjaGFpbhIWCgZ1cGxvYWQYDCABKANSBnVwbG9hZBIaCghkb3dubG9hZBgNIAEoA1II'
    'ZG93bmxvYWQSIQoMdXBsb2FkX3NwZWVkGA4gASgDUgt1cGxvYWRTcGVlZBIlCg5kb3dubG9hZF'
    '9zcGVlZBgPIAEoA1INZG93bmxvYWRTcGVlZBIdCgpzdGFydGVkX2F0GBAgASgDUglzdGFydGVk'
    'QXQ=');

@$core.Deprecated('Use connectionsRequestDescriptor instead')
const ConnectionsRequest$json = {
  '1': 'ConnectionsRequest',
  '2': [
    {'1': 'interval_ms', '3': 1, '4': 1, '5': 5, '10': 'intervalMs'},
  ],
};

/// Descriptor for `ConnectionsRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List connectionsRequestDescriptor = $convert.base64Decode(
    'ChJDb25uZWN0aW9uc1JlcXVlc3QSHwoLaW50ZXJ2YWxfbXMYASABKAVSCmludGVydmFsTXM=');

@$core.Deprecated('Use connectionListDescriptor instead')
const ConnectionList$json = {
  '1': 'ConnectionList',
  '2': [
    {
      '1': 'connections',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.hcore.Connection',
      '10': 'connections'
    },
    {'1': 'upload_total', '3': 2, '4': 1, '5': 3, '10': 'uploadTotal'},
    {'1': 'download_total', '3': 3, '4': 1, '5': 3, '10': 'downloadTotal'},
    {'1': 'find_process', '3': 4, '4': 1, '5': 8, '10': 'findProcess'},
  ],
};

/// Descriptor for `ConnectionList`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List connectionListDescriptor = $convert.base64Decode(
    'Cg5Db25uZWN0aW9uTGlzdBIzCgtjb25uZWN0aW9ucxgBIAMoCzIRLmhjb3JlLkNvbm5lY3Rpb2'
    '5SC2Nvbm5lY3Rpb25zEiEKDHVwbG9hZF90b3RhbBgCIAEoA1ILdXBsb2FkVG90YWwSJQoOZG93'
    'bmxvYWRfdG90YWwYAyABKANSDWRvd25sb2FkVG90YWwSIQoMZmluZF9wcm9jZXNzGAQgASgIUg'
    'tmaW5kUHJvY2Vzcw==');

@$core.Deprecated('Use closeConnectionRequestDescriptor instead')
const CloseConnectionRequest$json = {
  '1': 'CloseConnectionRequest',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
    {'1': 'all', '3': 2, '4': 1, '5': 8, '10': 'all'},
  ],
};

/// Descriptor for `CloseConnectionRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List closeConnectionRequestDescriptor =
    $convert.base64Decode(
        'ChZDbG9zZUNvbm5lY3Rpb25SZXF1ZXN0Eg4KAmlkGAEgASgJUgJpZBIQCgNhbGwYAiABKAhSA2'
        'FsbA==');

@$core.Deprecated('Use tagInProfileRequestDescriptor instead')
const TagInProfileRequest$json = {
  '1': 'TagInProfileRequest',
  '2': [
    {'1': 'tag', '3': 1, '4': 1, '5': 9, '10': 'tag'},
    {'1': 'config_content', '3': 2, '4': 1, '5': 9, '10': 'configContent'},
  ],
};

/// Descriptor for `TagInProfileRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List tagInProfileRequestDescriptor = $convert.base64Decode(
    'ChNUYWdJblByb2ZpbGVSZXF1ZXN0EhAKA3RhZxgBIAEoCVIDdGFnEiUKDmNvbmZpZ19jb250ZW'
    '50GAIgASgJUg1jb25maWdDb250ZW50');

@$core.Deprecated('Use tagInProfileResponseDescriptor instead')
const TagInProfileResponse$json = {
  '1': 'TagInProfileResponse',
  '2': [
    {'1': 'tag', '3': 1, '4': 1, '5': 9, '10': 'tag'},
    {'1': 'error', '3': 2, '4': 1, '5': 9, '10': 'error'},
  ],
};

/// Descriptor for `TagInProfileResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List tagInProfileResponseDescriptor = $convert.base64Decode(
    'ChRUYWdJblByb2ZpbGVSZXNwb25zZRIQCgN0YWcYASABKAlSA3RhZxIUCgVlcnJvchgCIAEoCV'
    'IFZXJyb3I=');

@$core.Deprecated('Use routeTestRequestDescriptor instead')
const RouteTestRequest$json = {
  '1': 'RouteTestRequest',
  '2': [
    {'1': 'target', '3': 1, '4': 1, '5': 9, '10': 'target'},
    {'1': 'port', '3': 2, '4': 1, '5': 13, '10': 'port'},
    {'1': 'network', '3': 3, '4': 1, '5': 9, '10': 'network'},
    {'1': 'process', '3': 4, '4': 1, '5': 9, '10': 'process'},
    {'1': 'address', '3': 5, '4': 1, '5': 9, '10': 'address'},
    {'1': 'config_path', '3': 6, '4': 1, '5': 9, '10': 'configPath'},
    {
      '1': 'hiddify_settings_json',
      '3': 7,
      '4': 1,
      '5': 9,
      '10': 'hiddifySettingsJson'
    },
  ],
};

/// Descriptor for `RouteTestRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List routeTestRequestDescriptor = $convert.base64Decode(
    'ChBSb3V0ZVRlc3RSZXF1ZXN0EhYKBnRhcmdldBgBIAEoCVIGdGFyZ2V0EhIKBHBvcnQYAiABKA'
    '1SBHBvcnQSGAoHbmV0d29yaxgDIAEoCVIHbmV0d29yaxIYCgdwcm9jZXNzGAQgASgJUgdwcm9j'
    'ZXNzEhgKB2FkZHJlc3MYBSABKAlSB2FkZHJlc3MSHwoLY29uZmlnX3BhdGgYBiABKAlSCmNvbm'
    'ZpZ1BhdGgSMgoVaGlkZGlmeV9zZXR0aW5nc19qc29uGAcgASgJUhNoaWRkaWZ5U2V0dGluZ3NK'
    'c29u');

@$core.Deprecated('Use routeTestDnsRuleDescriptor instead')
const RouteTestDnsRule$json = {
  '1': 'RouteTestDnsRule',
  '2': [
    {'1': 'index', '3': 1, '4': 1, '5': 5, '10': 'index'},
    {'1': 'rule', '3': 2, '4': 1, '5': 9, '10': 'rule'},
    {'1': 'action', '3': 3, '4': 1, '5': 9, '10': 'action'},
  ],
};

/// Descriptor for `RouteTestDnsRule`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List routeTestDnsRuleDescriptor = $convert.base64Decode(
    'ChBSb3V0ZVRlc3REbnNSdWxlEhQKBWluZGV4GAEgASgFUgVpbmRleBISCgRydWxlGAIgASgJUg'
    'RydWxlEhYKBmFjdGlvbhgDIAEoCVIGYWN0aW9u');

@$core.Deprecated('Use routeTestDnsServerDescriptor instead')
const RouteTestDnsServer$json = {
  '1': 'RouteTestDnsServer',
  '2': [
    {'1': 'tag', '3': 1, '4': 1, '5': 9, '10': 'tag'},
    {'1': 'type', '3': 2, '4': 1, '5': 9, '10': 'type'},
  ],
};

/// Descriptor for `RouteTestDnsServer`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List routeTestDnsServerDescriptor = $convert.base64Decode(
    'ChJSb3V0ZVRlc3REbnNTZXJ2ZXISEAoDdGFnGAEgASgJUgN0YWcSEgoEdHlwZRgCIAEoCVIEdH'
    'lwZQ==');

@$core.Deprecated('Use routeTestResponseDescriptor instead')
const RouteTestResponse$json = {
  '1': 'RouteTestResponse',
  '2': [
    {'1': 'domain', '3': 1, '4': 1, '5': 9, '10': 'domain'},
    {'1': 'destination', '3': 2, '4': 1, '5': 9, '10': 'destination'},
    {'1': 'inbound', '3': 3, '4': 1, '5': 9, '10': 'inbound'},
    {'1': 'addresses', '3': 4, '4': 3, '5': 9, '10': 'addresses'},
    {'1': 'dns_error', '3': 5, '4': 1, '5': 9, '10': 'dnsError'},
    {
      '1': 'dns_rules',
      '3': 6,
      '4': 3,
      '5': 11,
      '6': '.hcore.RouteTestDnsRule',
      '10': 'dnsRules'
    },
    {
      '1': 'dns_servers',
      '3': 7,
      '4': 3,
      '5': 11,
      '6': '.hcore.RouteTestDnsServer',
      '10': 'dnsServers'
    },
    {'1': 'rule_index', '3': 8, '4': 1, '5': 5, '10': 'ruleIndex'},
    {'1': 'rule', '3': 9, '4': 1, '5': 9, '10': 'rule'},
    {'1': 'action', '3': 10, '4': 1, '5': 9, '10': 'action'},
    {'1': 'outbound', '3': 11, '4': 1, '5': 9, '10': 'outbound'},
    {'1': 'chain', '3': 12, '4': 3, '5': 9, '10': 'chain'},
    {'1': 'error', '3': 13, '4': 1, '5': 9, '10': 'error'},
    {'1': 'offline', '3': 14, '4': 1, '5': 8, '10': 'offline'},
    {
      '1': 'missing_rule_sets',
      '3': 15,
      '4': 3,
      '5': 9,
      '10': 'missingRuleSets'
    },
  ],
};

/// Descriptor for `RouteTestResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List routeTestResponseDescriptor = $convert.base64Decode(
    'ChFSb3V0ZVRlc3RSZXNwb25zZRIWCgZkb21haW4YASABKAlSBmRvbWFpbhIgCgtkZXN0aW5hdG'
    'lvbhgCIAEoCVILZGVzdGluYXRpb24SGAoHaW5ib3VuZBgDIAEoCVIHaW5ib3VuZBIcCglhZGRy'
    'ZXNzZXMYBCADKAlSCWFkZHJlc3NlcxIbCglkbnNfZXJyb3IYBSABKAlSCGRuc0Vycm9yEjQKCW'
    'Ruc19ydWxlcxgGIAMoCzIXLmhjb3JlLlJvdXRlVGVzdERuc1J1bGVSCGRuc1J1bGVzEjoKC2Ru'
    'c19zZXJ2ZXJzGAcgAygLMhkuaGNvcmUuUm91dGVUZXN0RG5zU2VydmVyUgpkbnNTZXJ2ZXJzEh'
    '0KCnJ1bGVfaW5kZXgYCCABKAVSCXJ1bGVJbmRleBISCgRydWxlGAkgASgJUgRydWxlEhYKBmFj'
    'dGlvbhgKIAEoCVIGYWN0aW9uEhoKCG91dGJvdW5kGAsgASgJUghvdXRib3VuZBIUCgVjaGFpbh'
    'gMIAMoCVIFY2hhaW4SFAoFZXJyb3IYDSABKAlSBWVycm9yEhgKB29mZmxpbmUYDiABKAhSB29m'
    'ZmxpbmUSKgoRbWlzc2luZ19ydWxlX3NldHMYDyADKAlSD21pc3NpbmdSdWxlU2V0cw==');

@$core.Deprecated('Use appControlRequestDescriptor instead')
const AppControlRequest$json = {
  '1': 'AppControlRequest',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
    {'1': 'command', '3': 2, '4': 1, '5': 9, '10': 'command'},
    {'1': 'args', '3': 3, '4': 3, '5': 9, '10': 'args'},
  ],
};

/// Descriptor for `AppControlRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List appControlRequestDescriptor = $convert.base64Decode(
    'ChFBcHBDb250cm9sUmVxdWVzdBIOCgJpZBgBIAEoCVICaWQSGAoHY29tbWFuZBgCIAEoCVIHY2'
    '9tbWFuZBISCgRhcmdzGAMgAygJUgRhcmdz');

@$core.Deprecated('Use appControlResponseDescriptor instead')
const AppControlResponse$json = {
  '1': 'AppControlResponse',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
    {'1': 'ok', '3': 2, '4': 1, '5': 8, '10': 'ok'},
    {'1': 'message', '3': 3, '4': 1, '5': 9, '10': 'message'},
  ],
};

/// Descriptor for `AppControlResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List appControlResponseDescriptor = $convert.base64Decode(
    'ChJBcHBDb250cm9sUmVzcG9uc2USDgoCaWQYASABKAlSAmlkEg4KAm9rGAIgASgIUgJvaxIYCg'
    'dtZXNzYWdlGAMgASgJUgdtZXNzYWdl');

@$core.Deprecated('Use downloadFileRequestDescriptor instead')
const DownloadFileRequest$json = {
  '1': 'DownloadFileRequest',
  '2': [
    {'1': 'url', '3': 1, '4': 1, '5': 9, '10': 'url'},
    {'1': 'path', '3': 2, '4': 1, '5': 9, '10': 'path'},
    {'1': 'user_agent', '3': 3, '4': 1, '5': 9, '10': 'userAgent'},
    {'1': 'github_proxy', '3': 4, '4': 1, '5': 9, '10': 'githubProxy'},
    {'1': 'proxy', '3': 5, '4': 1, '5': 9, '10': 'proxy'},
    {'1': 'vpn', '3': 6, '4': 1, '5': 8, '10': 'vpn'},
  ],
};

/// Descriptor for `DownloadFileRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List downloadFileRequestDescriptor = $convert.base64Decode(
    'ChNEb3dubG9hZEZpbGVSZXF1ZXN0EhAKA3VybBgBIAEoCVIDdXJsEhIKBHBhdGgYAiABKAlSBH'
    'BhdGgSHQoKdXNlcl9hZ2VudBgDIAEoCVIJdXNlckFnZW50EiEKDGdpdGh1Yl9wcm94eRgEIAEo'
    'CVILZ2l0aHViUHJveHkSFAoFcHJveHkYBSABKAlSBXByb3h5EhAKA3ZwbhgGIAEoCFIDdnBu');

@$core.Deprecated('Use downloadFileProgressDescriptor instead')
const DownloadFileProgress$json = {
  '1': 'DownloadFileProgress',
  '2': [
    {'1': 'received', '3': 1, '4': 1, '5': 3, '10': 'received'},
    {'1': 'total', '3': 2, '4': 1, '5': 3, '10': 'total'},
    {'1': 'done', '3': 3, '4': 1, '5': 8, '10': 'done'},
    {
      '1': 'error',
      '3': 4,
      '4': 1,
      '5': 14,
      '6': '.hcore.FetchUrlError',
      '10': 'error'
    },
    {'1': 'error_detail', '3': 5, '4': 1, '5': 9, '10': 'errorDetail'},
    {'1': 'status_code', '3': 6, '4': 1, '5': 5, '10': 'statusCode'},
    {'1': 'via', '3': 7, '4': 1, '5': 9, '10': 'via'},
  ],
};

/// Descriptor for `DownloadFileProgress`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List downloadFileProgressDescriptor = $convert.base64Decode(
    'ChREb3dubG9hZEZpbGVQcm9ncmVzcxIaCghyZWNlaXZlZBgBIAEoA1IIcmVjZWl2ZWQSFAoFdG'
    '90YWwYAiABKANSBXRvdGFsEhIKBGRvbmUYAyABKAhSBGRvbmUSKgoFZXJyb3IYBCABKA4yFC5o'
    'Y29yZS5GZXRjaFVybEVycm9yUgVlcnJvchIhCgxlcnJvcl9kZXRhaWwYBSABKAlSC2Vycm9yRG'
    'V0YWlsEh8KC3N0YXR1c19jb2RlGAYgASgFUgpzdGF0dXNDb2RlEhAKA3ZpYRgHIAEoCVIDdmlh');

@$core.Deprecated('Use transferCheckDescriptor instead')
const TransferCheck$json = {
  '1': 'TransferCheck',
  '2': [
    {'1': 'passed', '3': 1, '4': 1, '5': 8, '10': 'passed'},
    {'1': 'time_ms', '3': 2, '4': 1, '5': 5, '10': 'timeMs'},
    {'1': 'at', '3': 3, '4': 1, '5': 3, '10': 'at'},
  ],
};

/// Descriptor for `TransferCheck`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List transferCheckDescriptor = $convert.base64Decode(
    'Cg1UcmFuc2ZlckNoZWNrEhYKBnBhc3NlZBgBIAEoCFIGcGFzc2VkEhcKB3RpbWVfbXMYAiABKA'
    'VSBnRpbWVNcxIOCgJhdBgDIAEoA1ICYXQ=');

@$core.Deprecated('Use panelUserDescriptor instead')
const PanelUser$json = {
  '1': 'PanelUser',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
    {'1': 'password', '3': 3, '4': 1, '5': 9, '10': 'password'},
  ],
};

/// Descriptor for `PanelUser`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List panelUserDescriptor = $convert.base64Decode(
    'CglQYW5lbFVzZXISDgoCaWQYASABKAlSAmlkEhIKBG5hbWUYAiABKAlSBG5hbWUSGgoIcGFzc3'
    'dvcmQYAyABKAlSCHBhc3N3b3Jk');

@$core.Deprecated('Use panelUserListDescriptor instead')
const PanelUserList$json = {
  '1': 'PanelUserList',
  '2': [
    {
      '1': 'users',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.hcore.PanelUser',
      '10': 'users'
    },
    {'1': 'keys', '3': 2, '4': 1, '5': 9, '10': 'keys'},
  ],
};

/// Descriptor for `PanelUserList`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List panelUserListDescriptor = $convert.base64Decode(
    'Cg1QYW5lbFVzZXJMaXN0EiYKBXVzZXJzGAEgAygLMhAuaGNvcmUuUGFuZWxVc2VyUgV1c2Vycx'
    'ISCgRrZXlzGAIgASgJUgRrZXlz');

@$core.Deprecated('Use panelUserIDDescriptor instead')
const PanelUserID$json = {
  '1': 'PanelUserID',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
  ],
};

/// Descriptor for `PanelUserID`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List panelUserIDDescriptor =
    $convert.base64Decode('CgtQYW5lbFVzZXJJRBIOCgJpZBgBIAEoCVICaWQ=');

@$core.Deprecated('Use panelTrafficDescriptor instead')
const PanelTraffic$json = {
  '1': 'PanelTraffic',
  '2': [
    {'1': 'id', '3': 1, '4': 1, '5': 9, '10': 'id'},
    {'1': 'upload', '3': 2, '4': 1, '5': 3, '10': 'upload'},
    {'1': 'download', '3': 3, '4': 1, '5': 3, '10': 'download'},
    {'1': 'page', '3': 4, '4': 1, '5': 9, '10': 'page'},
    {'1': 'internet_page', '3': 5, '4': 1, '5': 9, '10': 'internetPage'},
  ],
};

/// Descriptor for `PanelTraffic`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List panelTrafficDescriptor = $convert.base64Decode(
    'CgxQYW5lbFRyYWZmaWMSDgoCaWQYASABKAlSAmlkEhYKBnVwbG9hZBgCIAEoA1IGdXBsb2FkEh'
    'oKCGRvd25sb2FkGAMgASgDUghkb3dubG9hZBISCgRwYWdlGAQgASgJUgRwYWdlEiMKDWludGVy'
    'bmV0X3BhZ2UYBSABKAlSDGludGVybmV0UGFnZQ==');

@$core.Deprecated('Use panelStatusResponseDescriptor instead')
const PanelStatusResponse$json = {
  '1': 'PanelStatusResponse',
  '2': [
    {
      '1': 'traffic',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.hcore.PanelTraffic',
      '10': 'traffic'
    },
    {'1': 'addresses', '3': 2, '4': 3, '5': 9, '10': 'addresses'},
    {'1': 'page_key', '3': 3, '4': 1, '5': 9, '10': 'pageKey'},
    {'1': 'public_addresses', '3': 4, '4': 3, '5': 9, '10': 'publicAddresses'},
    {'1': 'ikev2_available', '3': 5, '4': 1, '5': 8, '10': 'ikev2Available'},
    {'1': 'page_error', '3': 6, '4': 1, '5': 9, '10': 'pageError'},
    {'1': 'page_port', '3': 7, '4': 1, '5': 13, '10': 'pagePort'},
    {'1': 'free_page_port', '3': 8, '4': 1, '5': 13, '10': 'freePagePort'},
    {'1': 'store', '3': 9, '4': 1, '5': 9, '10': 'store'},
  ],
};

/// Descriptor for `PanelStatusResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List panelStatusResponseDescriptor = $convert.base64Decode(
    'ChNQYW5lbFN0YXR1c1Jlc3BvbnNlEi0KB3RyYWZmaWMYASADKAsyEy5oY29yZS5QYW5lbFRyYW'
    'ZmaWNSB3RyYWZmaWMSHAoJYWRkcmVzc2VzGAIgAygJUglhZGRyZXNzZXMSGQoIcGFnZV9rZXkY'
    'AyABKAlSB3BhZ2VLZXkSKQoQcHVibGljX2FkZHJlc3NlcxgEIAMoCVIPcHVibGljQWRkcmVzc2'
    'VzEicKD2lrZXYyX2F2YWlsYWJsZRgFIAEoCFIOaWtldjJBdmFpbGFibGUSHQoKcGFnZV9lcnJv'
    'chgGIAEoCVIJcGFnZUVycm9yEhsKCXBhZ2VfcG9ydBgHIAEoDVIIcGFnZVBvcnQSJAoOZnJlZV'
    '9wYWdlX3BvcnQYCCABKA1SDGZyZWVQYWdlUG9ydBIUCgVzdG9yZRgJIAEoCVIFc3RvcmU=');

@$core.Deprecated('Use panelStoreTrafficDescriptor instead')
const PanelStoreTraffic$json = {
  '1': 'PanelStoreTraffic',
  '2': [
    {'1': 'store', '3': 1, '4': 1, '5': 9, '10': 'store'},
    {
      '1': 'traffic',
      '3': 2,
      '4': 3,
      '5': 11,
      '6': '.hcore.PanelTraffic',
      '10': 'traffic'
    },
  ],
};

/// Descriptor for `PanelStoreTraffic`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List panelStoreTrafficDescriptor = $convert.base64Decode(
    'ChFQYW5lbFN0b3JlVHJhZmZpYxIUCgVzdG9yZRgBIAEoCVIFc3RvcmUSLQoHdHJhZmZpYxgCIA'
    'MoCzITLmhjb3JlLlBhbmVsVHJhZmZpY1IHdHJhZmZpYw==');
