// This is a generated file - do not edit.
//
// Generated from v2/hcore/hcore_service.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names

import 'dart:async' as $async;
import 'dart:core' as $core;

import 'package:grpc/service_api.dart' as $grpc;
import 'package:protobuf/protobuf.dart' as $pb;

import '../hcommon/common.pb.dart' as $1;
import 'hcore.pb.dart' as $0;

export 'hcore_service.pb.dart';

@$pb.GrpcServiceName('hcore.Core')
class CoreClient extends $grpc.Client {
  /// The hostname for this service.
  static const $core.String defaultHost = '';

  /// OAuth scopes needed for the client.
  static const $core.List<$core.String> oauthScopes = [
    '',
  ];

  CoreClient(super.channel, {super.options, super.interceptors});

  $grpc.ResponseFuture<$0.CoreInfoResponse> start(
    $0.StartRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$start, request, options: options);
  }

  $grpc.ResponseStream<$0.CoreInfoResponse> coreInfoListener(
    $1.Empty request, {
    $grpc.CallOptions? options,
  }) {
    return $createStreamingCall(_$coreInfoListener, $async.Stream.fromIterable([request]), options: options);
  }

  $grpc.ResponseStream<$0.OutboundGroupList> outboundsInfo(
    $1.Empty request, {
    $grpc.CallOptions? options,
  }) {
    return $createStreamingCall(_$outboundsInfo, $async.Stream.fromIterable([request]), options: options);
  }

  $grpc.ResponseStream<$0.OutboundGroupList> mainOutboundsInfo(
    $1.Empty request, {
    $grpc.CallOptions? options,
  }) {
    return $createStreamingCall(_$mainOutboundsInfo, $async.Stream.fromIterable([request]), options: options);
  }

  $grpc.ResponseFuture<$0.SystemInfo> getSystemInfo(
    $1.Empty request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$getSystemInfo, request, options: options);
  }

  $grpc.ResponseStream<$0.SystemInfo> getSystemInfoStream(
    $1.Empty request, {
    $grpc.CallOptions? options,
  }) {
    return $createStreamingCall(_$getSystemInfoStream, $async.Stream.fromIterable([request]), options: options);
  }

  $grpc.ResponseFuture<$1.Response> setup(
    $0.SetupRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$setup, request, options: options);
  }

  $grpc.ResponseFuture<$0.ParseResponse> parse(
    $0.ParseRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$parse, request, options: options);
  }

  $grpc.ResponseFuture<$0.CoreInfoResponse> changeHiddifySettings(
    $0.ChangeHiddifySettingsRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$changeHiddifySettings, request, options: options);
  }

  /// rpc GenerateConfig (GenerateConfigRequest) returns (GenerateConfigResponse);
  $grpc.ResponseFuture<$0.CoreInfoResponse> startService(
    $0.StartRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$startService, request, options: options);
  }

  $grpc.ResponseFuture<$0.CoreInfoResponse> stop(
    $1.Empty request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$stop, request, options: options);
  }

  $grpc.ResponseFuture<$0.CoreInfoResponse> restart(
    $0.StartRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$restart, request, options: options);
  }

  /// Apply the config to the running core without restarting it: outbounds, endpoints, inbounds
  /// (not TUN), DNS servers/rules/final and route rules/rule sets/final may change. Anything else,
  /// or a changed TUN inbound, returns HOT_RELOAD_FAILED and leaves the core running unchanged.
  /// When the core is stopped, it is started like Start.
  $grpc.ResponseFuture<$0.CoreInfoResponse> hotReload(
    $0.StartRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$hotReload, request, options: options);
  }

  $grpc.ResponseFuture<$1.Response> selectOutbound(
    $0.SelectOutboundRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$selectOutbound, request, options: options);
  }

  $grpc.ResponseFuture<$1.Response> urlTest(
    $0.UrlTestRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$urlTest, request, options: options);
  }

  $grpc.ResponseFuture<$1.Response> urlTestActive(
    $1.Empty request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$urlTestActive, request, options: options);
  }

  /// Measure the upload or download speed through a proxy, or each proxy of a group, at
  /// speed.cloudflare.com; the results come with the outbounds info (upload_speed, download_speed).
  $grpc.ResponseFuture<$1.Response> uploadTest(
    $0.SpeedTestRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$uploadTest, request, options: options);
  }

  $grpc.ResponseFuture<$1.Response> downloadTest(
    $0.SpeedTestRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$downloadTest, request, options: options);
  }

  /// Forgets every speed test result, of this run and the earlier ones kept.
  $grpc.ResponseFuture<$1.Response> clearSpeedTests(
    $1.Empty request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$clearSpeedTests, request, options: options);
  }

  $grpc.ResponseFuture<$0.WarpGenerationResponse> generateWarpConfig(
    $0.GenerateWarpConfigRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$generateWarpConfig, request, options: options);
  }

  $grpc.ResponseFuture<$0.SystemProxyStatus> getSystemProxyStatus(
    $1.Empty request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$getSystemProxyStatus, request, options: options);
  }

  $grpc.ResponseFuture<$1.Response> setSystemProxyEnabled(
    $0.SetSystemProxyEnabledRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$setSystemProxyEnabled, request, options: options);
  }

  $grpc.ResponseStream<$0.LogMessage> logListener(
    $0.LogRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createStreamingCall(_$logListener, $async.Stream.fromIterable([request]), options: options);
  }

  $grpc.ResponseFuture<$1.Empty> close(
    $0.CloseRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$close, request, options: options);
  }

  $grpc.ResponseFuture<$0.LANIPResponse> getLANIP(
    $1.Empty request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$getLANIP, request, options: options);
  }

  /// Whether this core process already has administrator/root rights (same token as the app).
  $grpc.ResponseFuture<$0.IsAdminResponse> isAdmin(
    $1.Empty request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$isAdmin, request, options: options);
  }

  /// Windows/Linux: whether elevated admin_bgservice is required for this connect.
  $grpc.ResponseFuture<$0.NeedAdminBgServiceResponse> needAdminBgService(
    $0.NeedAdminBgServiceRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$needAdminBgService, request, options: options);
  }

  /// Windows/Linux: install/start admin_bgservice if needed and start the bg core until STARTED.
  $grpc.ResponseStream<$0.EnsureAdminBgServiceEvent> ensureAdminBgService(
    $0.EnsureAdminBgServiceRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createStreamingCall(_$ensureAdminBgService, $async.Stream.fromIterable([request]), options: options);
  }

  /// The crash reports in this core's working directory: the archived ones (crash_reports,
  /// oom_reports) and the live stderr files that hold a crash, newest last.
  $grpc.ResponseFuture<$0.CrashReportList> listCrashReports(
    $1.Empty request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$listCrashReports, request, options: options);
  }

  /// A zip of this core's diagnostics: the crash, OOM and power reports, the stderr and core log
  /// files, the previous run's goroutines (a snapshot the core writes every minute while connected,
  /// kept aside at the next start), the running config with servers and secrets removed, and the
  /// files the request adds. Text is scrubbed of addresses, links and secrets. Returns the zip's
  /// path, and its bytes when the request asks for them (a core in another process, whose files the
  /// app cannot read).
  $grpc.ResponseFuture<$0.ExportDiagnosticsResponse> exportDiagnostics(
    $0.ExportDiagnosticsRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$exportDiagnostics, request, options: options);
  }

  /// Downloads a URL directly (not through the core's outbounds), with the TLS handshake of Chrome,
  /// so a server or a middlebox that drops other TLS clients still answers. Every download of the
  /// app goes through it. While connected, the app gives the connection's local port (proxy), or
  /// tells that a VPN runs (vpn); that way is tried first, so the download goes the way the user's
  /// other apps go and its name is looked up by the connection. When the direct download gets no answer: for a URL on GitHub (often
  /// blocked), the same file on jsDelivr (cdn.jsdelivr.net/gh/<user>/<repo>@<ref>/<path>) with the
  /// TLS ClientHello fragmented, then github_proxy when it is set; for any other https URL, the same
  /// URL with the ClientHello fragmented. A failed download is a response with its error set, not a
  /// gRPC error.
  $grpc.ResponseFuture<$0.FetchUrlResponse> fetchUrl(
    $0.FetchUrlRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$fetchUrl, request, options: options);
  }

  /// Downloads a URL to a file, the ways FetchUrl tries, with no size limit, for large files such as
  /// an update of the app. Each way gives up after 30 s without data. Cancelling the call stops it.
  $grpc.ResponseStream<$0.DownloadFileProgress> downloadFile(
    $0.DownloadFileRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createStreamingCall(_$downloadFile, $async.Stream.fromIterable([request]), options: options);
  }

  /// Starts a deep search on a proxy whose search for a way through gave up after its time
  /// (OutboundInfo.deep_search_available: WARP's endpoint scanner, Psiphon as the unblocker): no
  /// time limit and more workers, for hours maybe, at the cost of battery and CPU. The app asks the
  /// user first.
  $grpc.ResponseFuture<$1.Response> startDeepSearch(
    $0.DeepSearchRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$startDeepSearch, request, options: options);
  }

  /// Checks, through one proxy, whether services such as ChatGPT, Netflix or Google Search work and
  /// in which region they place it. Runs only when asked, for one proxy at a time (a group: the
  /// proxy it uses now). The report comes again as each service answers, the last one with done.
  $grpc.ResponseStream<$0.ServiceCheckReport> checkServices(
    $0.ServiceCheckRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createStreamingCall(_$checkServices, $async.Stream.fromIterable([request]), options: options);
  }

  /// encodify: write any text as Persian or English looking text, and back (method detected).
  $grpc.ResponseFuture<$0.EncodifyEncodeResponse> encodifyEncode(
    $0.EncodifyEncodeRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$encodifyEncode, request, options: options);
  }

  $grpc.ResponseFuture<$0.EncodifyDecodeResponse> encodifyDecode(
    $0.EncodifyDecodeRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$encodifyDecode, request, options: options);
  }

  /// Config encryption with the app key: encrypt, and inspect (protection, password, public key)
  /// without revealing the content.
  $grpc.ResponseFuture<$0.ConfigEncryptResponse> configEncrypt(
    $0.ConfigEncryptRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$configEncrypt, request, options: options);
  }

  $grpc.ResponseFuture<$0.ConfigInspectResponse> configInspect(
    $0.ConfigInspectRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$configInspect, request, options: options);
  }

  /// Writes the proxies of a config (sing-box JSON, or any content that Parse reads) as share links. An encrypted one is
  /// refused. What a link has no place for is told with it.
  $grpc.ResponseFuture<$0.ExportLinksResponse> exportLinks(
    $0.ExportLinksRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$exportLinks, request, options: options);
  }

  /// Forgets which proxies the user picked before (OutboundInfo.last_use), of this run and the
  /// earlier ones.
  $grpc.ResponseFuture<$1.Response> clearUsedMarks(
    $1.Empty request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$clearUsedMarks, request, options: options);
  }

  /// Checks what the network lets through, from the device and without any proxy: plain HTTP (a
  /// login page answers instead), the system's DNS, DNS to public resolvers over UDP, TLS, QUIC and
  /// IPv6, then suggests the kind of protocol that can get out. Runs only when asked: a few
  /// seconds, about a dozen connections. Meant for when the VPN is off: while it is on, the probes
  /// may go through it. The report comes again as each check answers, the last one with done.
  $grpc.ResponseStream<$0.NetworkCheckReport> networkCheck(
    $1.Empty request, {
    $grpc.CallOptions? options,
  }) {
    return $createStreamingCall(_$networkCheck, $async.Stream.fromIterable([request]), options: options);
  }

  /// Runs FilterNet (github.com/v7lthronyx1/filternet, by Aiden Azad) and returns its report: DNS,
  /// QUIC and DoQ, TLS (SNI) and HTTP filtering, Fastly and cloud provider blocks, and a speed test
  /// of domestic against international servers, with a verdict that tells a bad modem or antenna
  /// from the operator's filtering. The device's IP is hidden in the report. Up to a few minutes,
  /// a few dozen connections plus the speed test downloads; runs only when asked. Like NetworkCheck
  /// it uses no proxy and is meant for when the VPN is off. The progress comes as it runs, the last
  /// one with done and the HTML report.
  $grpc.ResponseStream<$0.FilternetReportEvent> filternetReport(
    $0.FilternetReportRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createStreamingCall(_$filternetReport, $async.Stream.fromIterable([request]), options: options);
  }

  /// The connections the core carries, with the rule and outbounds each took and its traffic, sent
  /// again every interval while the core runs. Needs the Clash API (enable-clash-api), which keeps
  /// the list; the program of each connection needs find-process.
  $grpc.ResponseStream<$0.ConnectionList> connectionsListener(
    $0.ConnectionsRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createStreamingCall(_$connectionsListener, $async.Stream.fromIterable([request]), options: options);
  }

  /// Closes one connection, or all of them.
  $grpc.ResponseFuture<$1.Response> closeConnection(
    $0.CloseConnectionRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$closeConnection, request, options: options);
  }

  /// Tells where a connection to a domain or an address would go, without opening it: what DNS
  /// answers and through which DNS rules and servers, then the route rule, the outbound and what
  /// each group selects now. The sniffer is assumed to find the domain. A failed test is a response
  /// with its error set, not a gRPC error.
  $grpc.ResponseFuture<$0.RouteTestResponse> testRoute(
    $0.RouteTestRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$testRoute, request, options: options);
  }

  /// Control of the running app from the command line (HiddifyCli app ...). The app listens with
  /// AppControlListener and answers each request with AppControlReply; the command line calls
  /// AppControl, which the core hands to the app and answers with the app's reply. The core only
  /// relays: the app decides, as when its own buttons are used.
  $grpc.ResponseStream<$0.AppControlRequest> appControlListener(
    $1.Empty request, {
    $grpc.CallOptions? options,
  }) {
    return $createStreamingCall(_$appControlListener, $async.Stream.fromIterable([request]), options: options);
  }

  $grpc.ResponseFuture<$1.Empty> appControlReply(
    $0.AppControlResponse request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$appControlReply, request, options: options);
  }

  $grpc.ResponseFuture<$0.AppControlResponse> appControl(
    $0.AppControlRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$appControl, request, options: options);
  }

  /// The version and the commit this core was built from, for the app's About page and reports.
  $grpc.ResponseFuture<$0.CoreVersionResponse> getCoreVersion(
    $1.Empty request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$getCoreVersion, request, options: options);
  }

  /// Turns IPv4 forwarding off on the adapter EGRESS_FORWARDING_ON named, until the core stops, then
  /// tests the proxies again. It ends a mobile hotspot or a shared connection on that adapter, so the
  /// app calls it only when the user asks. Needs the administrator rights a VPN core has. A failure is
  /// a response with code FAILED, not a gRPC error.
  $grpc.ResponseFuture<$1.Response> disableEgressForwarding(
    $1.Empty request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$disableEgressForwarding, request, options: options);
  }

  /// Answers the form the VPN server of a proxy waits with (OutboundInfo.auth_challenge). The outcome
  /// comes with the outbounds info: the proxy connects, or shows the next form. A failure, such as a
  /// form the server no longer waits for, is a response with code FAILED, not a gRPC error.
  $grpc.ResponseFuture<$1.Response> answerAuthChallenge(
    $0.AnswerAuthChallengeRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$answerAuthChallenge, request, options: options);
  }

  /// Opens an HTTP proxy on 127.0.0.1 for the page of AuthChallenge.browser, for as long as the call is open. The
  /// page takes the way of the VPN's own login: without it, it would go into the VPN that waits for it.
  $grpc.ResponseStream<$0.SignInProxyInfo> signInProxy(
    $0.SignInProxyRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createStreamingCall(_$signInProxy, $async.Stream.fromIterable([request]), options: options);
  }

  /// Tells the tag a running proxy has in its profile as saved, to share or edit it: a proxy keeps the tag
  /// it runs with when an update of the profile renames or renumbers it. For a proxy a chain hop
  /// took from another profile, that profile's content is given. A proxy
  /// not found is a response with its error set, not a gRPC error.
  $grpc.ResponseFuture<$0.TagInProfileResponse> tagInProfile(
    $0.TagInProfileRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$tagInProfile, request, options: options);
  }

  /// The small panel's users, kept by this core. The app sends them back in the settings
  /// (HiddifyOptions.panel.users), which the engine serves. A refused change (a name or password
  /// taken) is a gRPC error with code InvalidArgument.
  $grpc.ResponseFuture<$0.PanelUserList> panelUsers(
    $1.Empty request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$panelUsers, request, options: options);
  }

  $grpc.ResponseFuture<$0.PanelUserList> panelSaveUser(
    $0.PanelUser request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$panelSaveUser, request, options: options);
  }

  $grpc.ResponseFuture<$0.PanelUserList> panelDeleteUser(
    $0.PanelUserID request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$panelDeleteUser, request, options: options);
  }

  /// The traffic the engine counted for the users, and what their clients need. Ask the core that
  /// runs the connection.
  $grpc.ResponseFuture<$0.PanelStatusResponse> panelStatus(
    $1.Empty request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$panelStatus, request, options: options);
  }

  /// Gives the app's own core what the engine counted (PanelStatus), which may be another program, such as the VPN service of
  /// a desktop. It adds what is new to its own count and answers with the whole one, whichever core counted it.
  $grpc.ResponseFuture<$0.PanelStoreTraffic> panelMergeTraffic(
    $0.PanelStoreTraffic request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$panelMergeTraffic, request, options: options);
  }

  /// Ask the app's own core, after PanelMergeTraffic.
  $grpc.ResponseFuture<$1.Response> panelResetTraffic(
    $0.PanelUserID request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$panelResetTraffic, request, options: options);
  }

  // method descriptors

  static final _$start = $grpc.ClientMethod<$0.StartRequest, $0.CoreInfoResponse>(
      '/hcore.Core/Start', ($0.StartRequest value) => value.writeToBuffer(), $0.CoreInfoResponse.fromBuffer);
  static final _$coreInfoListener = $grpc.ClientMethod<$1.Empty, $0.CoreInfoResponse>(
      '/hcore.Core/CoreInfoListener', ($1.Empty value) => value.writeToBuffer(), $0.CoreInfoResponse.fromBuffer);
  static final _$outboundsInfo = $grpc.ClientMethod<$1.Empty, $0.OutboundGroupList>(
      '/hcore.Core/OutboundsInfo', ($1.Empty value) => value.writeToBuffer(), $0.OutboundGroupList.fromBuffer);
  static final _$mainOutboundsInfo = $grpc.ClientMethod<$1.Empty, $0.OutboundGroupList>(
      '/hcore.Core/MainOutboundsInfo', ($1.Empty value) => value.writeToBuffer(), $0.OutboundGroupList.fromBuffer);
  static final _$getSystemInfo = $grpc.ClientMethod<$1.Empty, $0.SystemInfo>(
      '/hcore.Core/GetSystemInfo', ($1.Empty value) => value.writeToBuffer(), $0.SystemInfo.fromBuffer);
  static final _$getSystemInfoStream = $grpc.ClientMethod<$1.Empty, $0.SystemInfo>(
      '/hcore.Core/GetSystemInfoStream', ($1.Empty value) => value.writeToBuffer(), $0.SystemInfo.fromBuffer);
  static final _$setup = $grpc.ClientMethod<$0.SetupRequest, $1.Response>(
      '/hcore.Core/Setup', ($0.SetupRequest value) => value.writeToBuffer(), $1.Response.fromBuffer);
  static final _$parse = $grpc.ClientMethod<$0.ParseRequest, $0.ParseResponse>(
      '/hcore.Core/Parse', ($0.ParseRequest value) => value.writeToBuffer(), $0.ParseResponse.fromBuffer);
  static final _$changeHiddifySettings = $grpc.ClientMethod<$0.ChangeHiddifySettingsRequest, $0.CoreInfoResponse>(
      '/hcore.Core/ChangeHiddifySettings',
      ($0.ChangeHiddifySettingsRequest value) => value.writeToBuffer(),
      $0.CoreInfoResponse.fromBuffer);
  static final _$startService = $grpc.ClientMethod<$0.StartRequest, $0.CoreInfoResponse>(
      '/hcore.Core/StartService', ($0.StartRequest value) => value.writeToBuffer(), $0.CoreInfoResponse.fromBuffer);
  static final _$stop = $grpc.ClientMethod<$1.Empty, $0.CoreInfoResponse>(
      '/hcore.Core/Stop', ($1.Empty value) => value.writeToBuffer(), $0.CoreInfoResponse.fromBuffer);
  static final _$restart = $grpc.ClientMethod<$0.StartRequest, $0.CoreInfoResponse>(
      '/hcore.Core/Restart', ($0.StartRequest value) => value.writeToBuffer(), $0.CoreInfoResponse.fromBuffer);
  static final _$hotReload = $grpc.ClientMethod<$0.StartRequest, $0.CoreInfoResponse>(
      '/hcore.Core/HotReload', ($0.StartRequest value) => value.writeToBuffer(), $0.CoreInfoResponse.fromBuffer);
  static final _$selectOutbound = $grpc.ClientMethod<$0.SelectOutboundRequest, $1.Response>(
      '/hcore.Core/SelectOutbound', ($0.SelectOutboundRequest value) => value.writeToBuffer(), $1.Response.fromBuffer);
  static final _$urlTest = $grpc.ClientMethod<$0.UrlTestRequest, $1.Response>(
      '/hcore.Core/UrlTest', ($0.UrlTestRequest value) => value.writeToBuffer(), $1.Response.fromBuffer);
  static final _$urlTestActive = $grpc.ClientMethod<$1.Empty, $1.Response>(
      '/hcore.Core/UrlTestActive', ($1.Empty value) => value.writeToBuffer(), $1.Response.fromBuffer);
  static final _$uploadTest = $grpc.ClientMethod<$0.SpeedTestRequest, $1.Response>(
      '/hcore.Core/UploadTest', ($0.SpeedTestRequest value) => value.writeToBuffer(), $1.Response.fromBuffer);
  static final _$downloadTest = $grpc.ClientMethod<$0.SpeedTestRequest, $1.Response>(
      '/hcore.Core/DownloadTest', ($0.SpeedTestRequest value) => value.writeToBuffer(), $1.Response.fromBuffer);
  static final _$clearSpeedTests = $grpc.ClientMethod<$1.Empty, $1.Response>(
      '/hcore.Core/ClearSpeedTests', ($1.Empty value) => value.writeToBuffer(), $1.Response.fromBuffer);
  static final _$generateWarpConfig = $grpc.ClientMethod<$0.GenerateWarpConfigRequest, $0.WarpGenerationResponse>(
      '/hcore.Core/GenerateWarpConfig',
      ($0.GenerateWarpConfigRequest value) => value.writeToBuffer(),
      $0.WarpGenerationResponse.fromBuffer);
  static final _$getSystemProxyStatus = $grpc.ClientMethod<$1.Empty, $0.SystemProxyStatus>(
      '/hcore.Core/GetSystemProxyStatus', ($1.Empty value) => value.writeToBuffer(), $0.SystemProxyStatus.fromBuffer);
  static final _$setSystemProxyEnabled = $grpc.ClientMethod<$0.SetSystemProxyEnabledRequest, $1.Response>(
      '/hcore.Core/SetSystemProxyEnabled',
      ($0.SetSystemProxyEnabledRequest value) => value.writeToBuffer(),
      $1.Response.fromBuffer);
  static final _$logListener = $grpc.ClientMethod<$0.LogRequest, $0.LogMessage>(
      '/hcore.Core/LogListener', ($0.LogRequest value) => value.writeToBuffer(), $0.LogMessage.fromBuffer);
  static final _$close = $grpc.ClientMethod<$0.CloseRequest, $1.Empty>(
      '/hcore.Core/Close', ($0.CloseRequest value) => value.writeToBuffer(), $1.Empty.fromBuffer);
  static final _$getLANIP = $grpc.ClientMethod<$1.Empty, $0.LANIPResponse>(
      '/hcore.Core/GetLANIP', ($1.Empty value) => value.writeToBuffer(), $0.LANIPResponse.fromBuffer);
  static final _$isAdmin = $grpc.ClientMethod<$1.Empty, $0.IsAdminResponse>(
      '/hcore.Core/IsAdmin', ($1.Empty value) => value.writeToBuffer(), $0.IsAdminResponse.fromBuffer);
  static final _$needAdminBgService = $grpc.ClientMethod<$0.NeedAdminBgServiceRequest, $0.NeedAdminBgServiceResponse>(
      '/hcore.Core/NeedAdminBgService',
      ($0.NeedAdminBgServiceRequest value) => value.writeToBuffer(),
      $0.NeedAdminBgServiceResponse.fromBuffer);
  static final _$ensureAdminBgService =
      $grpc.ClientMethod<$0.EnsureAdminBgServiceRequest, $0.EnsureAdminBgServiceEvent>(
          '/hcore.Core/EnsureAdminBgService',
          ($0.EnsureAdminBgServiceRequest value) => value.writeToBuffer(),
          $0.EnsureAdminBgServiceEvent.fromBuffer);
  static final _$listCrashReports = $grpc.ClientMethod<$1.Empty, $0.CrashReportList>(
      '/hcore.Core/ListCrashReports', ($1.Empty value) => value.writeToBuffer(), $0.CrashReportList.fromBuffer);
  static final _$exportDiagnostics = $grpc.ClientMethod<$0.ExportDiagnosticsRequest, $0.ExportDiagnosticsResponse>(
      '/hcore.Core/ExportDiagnostics',
      ($0.ExportDiagnosticsRequest value) => value.writeToBuffer(),
      $0.ExportDiagnosticsResponse.fromBuffer);
  static final _$fetchUrl = $grpc.ClientMethod<$0.FetchUrlRequest, $0.FetchUrlResponse>(
      '/hcore.Core/FetchUrl', ($0.FetchUrlRequest value) => value.writeToBuffer(), $0.FetchUrlResponse.fromBuffer);
  static final _$downloadFile = $grpc.ClientMethod<$0.DownloadFileRequest, $0.DownloadFileProgress>(
      '/hcore.Core/DownloadFile',
      ($0.DownloadFileRequest value) => value.writeToBuffer(),
      $0.DownloadFileProgress.fromBuffer);
  static final _$startDeepSearch = $grpc.ClientMethod<$0.DeepSearchRequest, $1.Response>(
      '/hcore.Core/StartDeepSearch', ($0.DeepSearchRequest value) => value.writeToBuffer(), $1.Response.fromBuffer);
  static final _$checkServices = $grpc.ClientMethod<$0.ServiceCheckRequest, $0.ServiceCheckReport>(
      '/hcore.Core/CheckServices',
      ($0.ServiceCheckRequest value) => value.writeToBuffer(),
      $0.ServiceCheckReport.fromBuffer);
  static final _$encodifyEncode = $grpc.ClientMethod<$0.EncodifyEncodeRequest, $0.EncodifyEncodeResponse>(
      '/hcore.Core/EncodifyEncode',
      ($0.EncodifyEncodeRequest value) => value.writeToBuffer(),
      $0.EncodifyEncodeResponse.fromBuffer);
  static final _$encodifyDecode = $grpc.ClientMethod<$0.EncodifyDecodeRequest, $0.EncodifyDecodeResponse>(
      '/hcore.Core/EncodifyDecode',
      ($0.EncodifyDecodeRequest value) => value.writeToBuffer(),
      $0.EncodifyDecodeResponse.fromBuffer);
  static final _$configEncrypt = $grpc.ClientMethod<$0.ConfigEncryptRequest, $0.ConfigEncryptResponse>(
      '/hcore.Core/ConfigEncrypt',
      ($0.ConfigEncryptRequest value) => value.writeToBuffer(),
      $0.ConfigEncryptResponse.fromBuffer);
  static final _$configInspect = $grpc.ClientMethod<$0.ConfigInspectRequest, $0.ConfigInspectResponse>(
      '/hcore.Core/ConfigInspect',
      ($0.ConfigInspectRequest value) => value.writeToBuffer(),
      $0.ConfigInspectResponse.fromBuffer);
  static final _$exportLinks = $grpc.ClientMethod<$0.ExportLinksRequest, $0.ExportLinksResponse>(
      '/hcore.Core/ExportLinks',
      ($0.ExportLinksRequest value) => value.writeToBuffer(),
      $0.ExportLinksResponse.fromBuffer);
  static final _$clearUsedMarks = $grpc.ClientMethod<$1.Empty, $1.Response>(
      '/hcore.Core/ClearUsedMarks', ($1.Empty value) => value.writeToBuffer(), $1.Response.fromBuffer);
  static final _$networkCheck = $grpc.ClientMethod<$1.Empty, $0.NetworkCheckReport>(
      '/hcore.Core/NetworkCheck', ($1.Empty value) => value.writeToBuffer(), $0.NetworkCheckReport.fromBuffer);
  static final _$filternetReport = $grpc.ClientMethod<$0.FilternetReportRequest, $0.FilternetReportEvent>(
      '/hcore.Core/FilternetReport',
      ($0.FilternetReportRequest value) => value.writeToBuffer(),
      $0.FilternetReportEvent.fromBuffer);
  static final _$connectionsListener = $grpc.ClientMethod<$0.ConnectionsRequest, $0.ConnectionList>(
      '/hcore.Core/ConnectionsListener',
      ($0.ConnectionsRequest value) => value.writeToBuffer(),
      $0.ConnectionList.fromBuffer);
  static final _$closeConnection = $grpc.ClientMethod<$0.CloseConnectionRequest, $1.Response>(
      '/hcore.Core/CloseConnection',
      ($0.CloseConnectionRequest value) => value.writeToBuffer(),
      $1.Response.fromBuffer);
  static final _$testRoute = $grpc.ClientMethod<$0.RouteTestRequest, $0.RouteTestResponse>(
      '/hcore.Core/TestRoute', ($0.RouteTestRequest value) => value.writeToBuffer(), $0.RouteTestResponse.fromBuffer);
  static final _$appControlListener = $grpc.ClientMethod<$1.Empty, $0.AppControlRequest>(
      '/hcore.Core/AppControlListener', ($1.Empty value) => value.writeToBuffer(), $0.AppControlRequest.fromBuffer);
  static final _$appControlReply = $grpc.ClientMethod<$0.AppControlResponse, $1.Empty>(
      '/hcore.Core/AppControlReply', ($0.AppControlResponse value) => value.writeToBuffer(), $1.Empty.fromBuffer);
  static final _$appControl = $grpc.ClientMethod<$0.AppControlRequest, $0.AppControlResponse>('/hcore.Core/AppControl',
      ($0.AppControlRequest value) => value.writeToBuffer(), $0.AppControlResponse.fromBuffer);
  static final _$getCoreVersion = $grpc.ClientMethod<$1.Empty, $0.CoreVersionResponse>(
      '/hcore.Core/GetCoreVersion', ($1.Empty value) => value.writeToBuffer(), $0.CoreVersionResponse.fromBuffer);
  static final _$disableEgressForwarding = $grpc.ClientMethod<$1.Empty, $1.Response>(
      '/hcore.Core/DisableEgressForwarding', ($1.Empty value) => value.writeToBuffer(), $1.Response.fromBuffer);
  static final _$answerAuthChallenge = $grpc.ClientMethod<$0.AnswerAuthChallengeRequest, $1.Response>(
      '/hcore.Core/AnswerAuthChallenge',
      ($0.AnswerAuthChallengeRequest value) => value.writeToBuffer(),
      $1.Response.fromBuffer);
  static final _$signInProxy = $grpc.ClientMethod<$0.SignInProxyRequest, $0.SignInProxyInfo>(
      '/hcore.Core/SignInProxy', ($0.SignInProxyRequest value) => value.writeToBuffer(), $0.SignInProxyInfo.fromBuffer);
  static final _$tagInProfile = $grpc.ClientMethod<$0.TagInProfileRequest, $0.TagInProfileResponse>(
      '/hcore.Core/TagInProfile',
      ($0.TagInProfileRequest value) => value.writeToBuffer(),
      $0.TagInProfileResponse.fromBuffer);
  static final _$panelUsers = $grpc.ClientMethod<$1.Empty, $0.PanelUserList>(
      '/hcore.Core/PanelUsers', ($1.Empty value) => value.writeToBuffer(), $0.PanelUserList.fromBuffer);
  static final _$panelSaveUser = $grpc.ClientMethod<$0.PanelUser, $0.PanelUserList>(
      '/hcore.Core/PanelSaveUser', ($0.PanelUser value) => value.writeToBuffer(), $0.PanelUserList.fromBuffer);
  static final _$panelDeleteUser = $grpc.ClientMethod<$0.PanelUserID, $0.PanelUserList>(
      '/hcore.Core/PanelDeleteUser', ($0.PanelUserID value) => value.writeToBuffer(), $0.PanelUserList.fromBuffer);
  static final _$panelStatus = $grpc.ClientMethod<$1.Empty, $0.PanelStatusResponse>(
      '/hcore.Core/PanelStatus', ($1.Empty value) => value.writeToBuffer(), $0.PanelStatusResponse.fromBuffer);
  static final _$panelMergeTraffic = $grpc.ClientMethod<$0.PanelStoreTraffic, $0.PanelStoreTraffic>(
      '/hcore.Core/PanelMergeTraffic',
      ($0.PanelStoreTraffic value) => value.writeToBuffer(),
      $0.PanelStoreTraffic.fromBuffer);
  static final _$panelResetTraffic = $grpc.ClientMethod<$0.PanelUserID, $1.Response>(
      '/hcore.Core/PanelResetTraffic', ($0.PanelUserID value) => value.writeToBuffer(), $1.Response.fromBuffer);
}

@$pb.GrpcServiceName('hcore.Core')
abstract class CoreServiceBase extends $grpc.Service {
  $core.String get $name => 'hcore.Core';

  CoreServiceBase() {
    $addMethod($grpc.ServiceMethod<$0.StartRequest, $0.CoreInfoResponse>(
        'Start',
        start_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.StartRequest.fromBuffer(value),
        ($0.CoreInfoResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$1.Empty, $0.CoreInfoResponse>(
        'CoreInfoListener',
        coreInfoListener_Pre,
        false,
        true,
        ($core.List<$core.int> value) => $1.Empty.fromBuffer(value),
        ($0.CoreInfoResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$1.Empty, $0.OutboundGroupList>(
        'OutboundsInfo',
        outboundsInfo_Pre,
        false,
        true,
        ($core.List<$core.int> value) => $1.Empty.fromBuffer(value),
        ($0.OutboundGroupList value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$1.Empty, $0.OutboundGroupList>(
        'MainOutboundsInfo',
        mainOutboundsInfo_Pre,
        false,
        true,
        ($core.List<$core.int> value) => $1.Empty.fromBuffer(value),
        ($0.OutboundGroupList value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$1.Empty, $0.SystemInfo>('GetSystemInfo', getSystemInfo_Pre, false, false,
        ($core.List<$core.int> value) => $1.Empty.fromBuffer(value), ($0.SystemInfo value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$1.Empty, $0.SystemInfo>('GetSystemInfoStream', getSystemInfoStream_Pre, false, true,
        ($core.List<$core.int> value) => $1.Empty.fromBuffer(value), ($0.SystemInfo value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.SetupRequest, $1.Response>(
        'Setup',
        setup_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.SetupRequest.fromBuffer(value),
        ($1.Response value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.ParseRequest, $0.ParseResponse>(
        'Parse',
        parse_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.ParseRequest.fromBuffer(value),
        ($0.ParseResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.ChangeHiddifySettingsRequest, $0.CoreInfoResponse>(
        'ChangeHiddifySettings',
        changeHiddifySettings_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.ChangeHiddifySettingsRequest.fromBuffer(value),
        ($0.CoreInfoResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.StartRequest, $0.CoreInfoResponse>(
        'StartService',
        startService_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.StartRequest.fromBuffer(value),
        ($0.CoreInfoResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$1.Empty, $0.CoreInfoResponse>(
        'Stop',
        stop_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $1.Empty.fromBuffer(value),
        ($0.CoreInfoResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.StartRequest, $0.CoreInfoResponse>(
        'Restart',
        restart_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.StartRequest.fromBuffer(value),
        ($0.CoreInfoResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.StartRequest, $0.CoreInfoResponse>(
        'HotReload',
        hotReload_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.StartRequest.fromBuffer(value),
        ($0.CoreInfoResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.SelectOutboundRequest, $1.Response>(
        'SelectOutbound',
        selectOutbound_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.SelectOutboundRequest.fromBuffer(value),
        ($1.Response value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.UrlTestRequest, $1.Response>(
        'UrlTest',
        urlTest_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.UrlTestRequest.fromBuffer(value),
        ($1.Response value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$1.Empty, $1.Response>('UrlTestActive', urlTestActive_Pre, false, false,
        ($core.List<$core.int> value) => $1.Empty.fromBuffer(value), ($1.Response value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.SpeedTestRequest, $1.Response>(
        'UploadTest',
        uploadTest_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.SpeedTestRequest.fromBuffer(value),
        ($1.Response value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.SpeedTestRequest, $1.Response>(
        'DownloadTest',
        downloadTest_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.SpeedTestRequest.fromBuffer(value),
        ($1.Response value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$1.Empty, $1.Response>('ClearSpeedTests', clearSpeedTests_Pre, false, false,
        ($core.List<$core.int> value) => $1.Empty.fromBuffer(value), ($1.Response value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.GenerateWarpConfigRequest, $0.WarpGenerationResponse>(
        'GenerateWarpConfig',
        generateWarpConfig_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.GenerateWarpConfigRequest.fromBuffer(value),
        ($0.WarpGenerationResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$1.Empty, $0.SystemProxyStatus>(
        'GetSystemProxyStatus',
        getSystemProxyStatus_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $1.Empty.fromBuffer(value),
        ($0.SystemProxyStatus value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.SetSystemProxyEnabledRequest, $1.Response>(
        'SetSystemProxyEnabled',
        setSystemProxyEnabled_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.SetSystemProxyEnabledRequest.fromBuffer(value),
        ($1.Response value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.LogRequest, $0.LogMessage>(
        'LogListener',
        logListener_Pre,
        false,
        true,
        ($core.List<$core.int> value) => $0.LogRequest.fromBuffer(value),
        ($0.LogMessage value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.CloseRequest, $1.Empty>('Close', close_Pre, false, false,
        ($core.List<$core.int> value) => $0.CloseRequest.fromBuffer(value), ($1.Empty value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$1.Empty, $0.LANIPResponse>(
        'GetLANIP',
        getLANIP_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $1.Empty.fromBuffer(value),
        ($0.LANIPResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$1.Empty, $0.IsAdminResponse>(
        'IsAdmin',
        isAdmin_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $1.Empty.fromBuffer(value),
        ($0.IsAdminResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.NeedAdminBgServiceRequest, $0.NeedAdminBgServiceResponse>(
        'NeedAdminBgService',
        needAdminBgService_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.NeedAdminBgServiceRequest.fromBuffer(value),
        ($0.NeedAdminBgServiceResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.EnsureAdminBgServiceRequest, $0.EnsureAdminBgServiceEvent>(
        'EnsureAdminBgService',
        ensureAdminBgService_Pre,
        false,
        true,
        ($core.List<$core.int> value) => $0.EnsureAdminBgServiceRequest.fromBuffer(value),
        ($0.EnsureAdminBgServiceEvent value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$1.Empty, $0.CrashReportList>(
        'ListCrashReports',
        listCrashReports_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $1.Empty.fromBuffer(value),
        ($0.CrashReportList value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.ExportDiagnosticsRequest, $0.ExportDiagnosticsResponse>(
        'ExportDiagnostics',
        exportDiagnostics_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.ExportDiagnosticsRequest.fromBuffer(value),
        ($0.ExportDiagnosticsResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.FetchUrlRequest, $0.FetchUrlResponse>(
        'FetchUrl',
        fetchUrl_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.FetchUrlRequest.fromBuffer(value),
        ($0.FetchUrlResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.DownloadFileRequest, $0.DownloadFileProgress>(
        'DownloadFile',
        downloadFile_Pre,
        false,
        true,
        ($core.List<$core.int> value) => $0.DownloadFileRequest.fromBuffer(value),
        ($0.DownloadFileProgress value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.DeepSearchRequest, $1.Response>(
        'StartDeepSearch',
        startDeepSearch_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.DeepSearchRequest.fromBuffer(value),
        ($1.Response value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.ServiceCheckRequest, $0.ServiceCheckReport>(
        'CheckServices',
        checkServices_Pre,
        false,
        true,
        ($core.List<$core.int> value) => $0.ServiceCheckRequest.fromBuffer(value),
        ($0.ServiceCheckReport value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.EncodifyEncodeRequest, $0.EncodifyEncodeResponse>(
        'EncodifyEncode',
        encodifyEncode_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.EncodifyEncodeRequest.fromBuffer(value),
        ($0.EncodifyEncodeResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.EncodifyDecodeRequest, $0.EncodifyDecodeResponse>(
        'EncodifyDecode',
        encodifyDecode_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.EncodifyDecodeRequest.fromBuffer(value),
        ($0.EncodifyDecodeResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.ConfigEncryptRequest, $0.ConfigEncryptResponse>(
        'ConfigEncrypt',
        configEncrypt_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.ConfigEncryptRequest.fromBuffer(value),
        ($0.ConfigEncryptResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.ConfigInspectRequest, $0.ConfigInspectResponse>(
        'ConfigInspect',
        configInspect_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.ConfigInspectRequest.fromBuffer(value),
        ($0.ConfigInspectResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.ExportLinksRequest, $0.ExportLinksResponse>(
        'ExportLinks',
        exportLinks_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.ExportLinksRequest.fromBuffer(value),
        ($0.ExportLinksResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$1.Empty, $1.Response>('ClearUsedMarks', clearUsedMarks_Pre, false, false,
        ($core.List<$core.int> value) => $1.Empty.fromBuffer(value), ($1.Response value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$1.Empty, $0.NetworkCheckReport>(
        'NetworkCheck',
        networkCheck_Pre,
        false,
        true,
        ($core.List<$core.int> value) => $1.Empty.fromBuffer(value),
        ($0.NetworkCheckReport value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.FilternetReportRequest, $0.FilternetReportEvent>(
        'FilternetReport',
        filternetReport_Pre,
        false,
        true,
        ($core.List<$core.int> value) => $0.FilternetReportRequest.fromBuffer(value),
        ($0.FilternetReportEvent value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.ConnectionsRequest, $0.ConnectionList>(
        'ConnectionsListener',
        connectionsListener_Pre,
        false,
        true,
        ($core.List<$core.int> value) => $0.ConnectionsRequest.fromBuffer(value),
        ($0.ConnectionList value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.CloseConnectionRequest, $1.Response>(
        'CloseConnection',
        closeConnection_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.CloseConnectionRequest.fromBuffer(value),
        ($1.Response value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.RouteTestRequest, $0.RouteTestResponse>(
        'TestRoute',
        testRoute_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.RouteTestRequest.fromBuffer(value),
        ($0.RouteTestResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$1.Empty, $0.AppControlRequest>(
        'AppControlListener',
        appControlListener_Pre,
        false,
        true,
        ($core.List<$core.int> value) => $1.Empty.fromBuffer(value),
        ($0.AppControlRequest value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.AppControlResponse, $1.Empty>(
        'AppControlReply',
        appControlReply_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.AppControlResponse.fromBuffer(value),
        ($1.Empty value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.AppControlRequest, $0.AppControlResponse>(
        'AppControl',
        appControl_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.AppControlRequest.fromBuffer(value),
        ($0.AppControlResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$1.Empty, $0.CoreVersionResponse>(
        'GetCoreVersion',
        getCoreVersion_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $1.Empty.fromBuffer(value),
        ($0.CoreVersionResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$1.Empty, $1.Response>(
        'DisableEgressForwarding',
        disableEgressForwarding_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $1.Empty.fromBuffer(value),
        ($1.Response value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.AnswerAuthChallengeRequest, $1.Response>(
        'AnswerAuthChallenge',
        answerAuthChallenge_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.AnswerAuthChallengeRequest.fromBuffer(value),
        ($1.Response value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.SignInProxyRequest, $0.SignInProxyInfo>(
        'SignInProxy',
        signInProxy_Pre,
        false,
        true,
        ($core.List<$core.int> value) => $0.SignInProxyRequest.fromBuffer(value),
        ($0.SignInProxyInfo value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.TagInProfileRequest, $0.TagInProfileResponse>(
        'TagInProfile',
        tagInProfile_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.TagInProfileRequest.fromBuffer(value),
        ($0.TagInProfileResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$1.Empty, $0.PanelUserList>(
        'PanelUsers',
        panelUsers_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $1.Empty.fromBuffer(value),
        ($0.PanelUserList value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.PanelUser, $0.PanelUserList>(
        'PanelSaveUser',
        panelSaveUser_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.PanelUser.fromBuffer(value),
        ($0.PanelUserList value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.PanelUserID, $0.PanelUserList>(
        'PanelDeleteUser',
        panelDeleteUser_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.PanelUserID.fromBuffer(value),
        ($0.PanelUserList value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$1.Empty, $0.PanelStatusResponse>(
        'PanelStatus',
        panelStatus_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $1.Empty.fromBuffer(value),
        ($0.PanelStatusResponse value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.PanelStoreTraffic, $0.PanelStoreTraffic>(
        'PanelMergeTraffic',
        panelMergeTraffic_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.PanelStoreTraffic.fromBuffer(value),
        ($0.PanelStoreTraffic value) => value.writeToBuffer()));
    $addMethod($grpc.ServiceMethod<$0.PanelUserID, $1.Response>(
        'PanelResetTraffic',
        panelResetTraffic_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.PanelUserID.fromBuffer(value),
        ($1.Response value) => value.writeToBuffer()));
  }

  $async.Future<$0.CoreInfoResponse> start_Pre($grpc.ServiceCall $call, $async.Future<$0.StartRequest> $request) async {
    return start($call, await $request);
  }

  $async.Future<$0.CoreInfoResponse> start($grpc.ServiceCall call, $0.StartRequest request);

  $async.Stream<$0.CoreInfoResponse> coreInfoListener_Pre(
      $grpc.ServiceCall $call, $async.Future<$1.Empty> $request) async* {
    yield* coreInfoListener($call, await $request);
  }

  $async.Stream<$0.CoreInfoResponse> coreInfoListener($grpc.ServiceCall call, $1.Empty request);

  $async.Stream<$0.OutboundGroupList> outboundsInfo_Pre(
      $grpc.ServiceCall $call, $async.Future<$1.Empty> $request) async* {
    yield* outboundsInfo($call, await $request);
  }

  $async.Stream<$0.OutboundGroupList> outboundsInfo($grpc.ServiceCall call, $1.Empty request);

  $async.Stream<$0.OutboundGroupList> mainOutboundsInfo_Pre(
      $grpc.ServiceCall $call, $async.Future<$1.Empty> $request) async* {
    yield* mainOutboundsInfo($call, await $request);
  }

  $async.Stream<$0.OutboundGroupList> mainOutboundsInfo($grpc.ServiceCall call, $1.Empty request);

  $async.Future<$0.SystemInfo> getSystemInfo_Pre($grpc.ServiceCall $call, $async.Future<$1.Empty> $request) async {
    return getSystemInfo($call, await $request);
  }

  $async.Future<$0.SystemInfo> getSystemInfo($grpc.ServiceCall call, $1.Empty request);

  $async.Stream<$0.SystemInfo> getSystemInfoStream_Pre(
      $grpc.ServiceCall $call, $async.Future<$1.Empty> $request) async* {
    yield* getSystemInfoStream($call, await $request);
  }

  $async.Stream<$0.SystemInfo> getSystemInfoStream($grpc.ServiceCall call, $1.Empty request);

  $async.Future<$1.Response> setup_Pre($grpc.ServiceCall $call, $async.Future<$0.SetupRequest> $request) async {
    return setup($call, await $request);
  }

  $async.Future<$1.Response> setup($grpc.ServiceCall call, $0.SetupRequest request);

  $async.Future<$0.ParseResponse> parse_Pre($grpc.ServiceCall $call, $async.Future<$0.ParseRequest> $request) async {
    return parse($call, await $request);
  }

  $async.Future<$0.ParseResponse> parse($grpc.ServiceCall call, $0.ParseRequest request);

  $async.Future<$0.CoreInfoResponse> changeHiddifySettings_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.ChangeHiddifySettingsRequest> $request) async {
    return changeHiddifySettings($call, await $request);
  }

  $async.Future<$0.CoreInfoResponse> changeHiddifySettings(
      $grpc.ServiceCall call, $0.ChangeHiddifySettingsRequest request);

  $async.Future<$0.CoreInfoResponse> startService_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.StartRequest> $request) async {
    return startService($call, await $request);
  }

  $async.Future<$0.CoreInfoResponse> startService($grpc.ServiceCall call, $0.StartRequest request);

  $async.Future<$0.CoreInfoResponse> stop_Pre($grpc.ServiceCall $call, $async.Future<$1.Empty> $request) async {
    return stop($call, await $request);
  }

  $async.Future<$0.CoreInfoResponse> stop($grpc.ServiceCall call, $1.Empty request);

  $async.Future<$0.CoreInfoResponse> restart_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.StartRequest> $request) async {
    return restart($call, await $request);
  }

  $async.Future<$0.CoreInfoResponse> restart($grpc.ServiceCall call, $0.StartRequest request);

  $async.Future<$0.CoreInfoResponse> hotReload_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.StartRequest> $request) async {
    return hotReload($call, await $request);
  }

  $async.Future<$0.CoreInfoResponse> hotReload($grpc.ServiceCall call, $0.StartRequest request);

  $async.Future<$1.Response> selectOutbound_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.SelectOutboundRequest> $request) async {
    return selectOutbound($call, await $request);
  }

  $async.Future<$1.Response> selectOutbound($grpc.ServiceCall call, $0.SelectOutboundRequest request);

  $async.Future<$1.Response> urlTest_Pre($grpc.ServiceCall $call, $async.Future<$0.UrlTestRequest> $request) async {
    return urlTest($call, await $request);
  }

  $async.Future<$1.Response> urlTest($grpc.ServiceCall call, $0.UrlTestRequest request);

  $async.Future<$1.Response> urlTestActive_Pre($grpc.ServiceCall $call, $async.Future<$1.Empty> $request) async {
    return urlTestActive($call, await $request);
  }

  $async.Future<$1.Response> urlTestActive($grpc.ServiceCall call, $1.Empty request);

  $async.Future<$1.Response> uploadTest_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.SpeedTestRequest> $request) async {
    return uploadTest($call, await $request);
  }

  $async.Future<$1.Response> uploadTest($grpc.ServiceCall call, $0.SpeedTestRequest request);

  $async.Future<$1.Response> downloadTest_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.SpeedTestRequest> $request) async {
    return downloadTest($call, await $request);
  }

  $async.Future<$1.Response> downloadTest($grpc.ServiceCall call, $0.SpeedTestRequest request);

  $async.Future<$1.Response> clearSpeedTests_Pre($grpc.ServiceCall $call, $async.Future<$1.Empty> $request) async {
    return clearSpeedTests($call, await $request);
  }

  $async.Future<$1.Response> clearSpeedTests($grpc.ServiceCall call, $1.Empty request);

  $async.Future<$0.WarpGenerationResponse> generateWarpConfig_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.GenerateWarpConfigRequest> $request) async {
    return generateWarpConfig($call, await $request);
  }

  $async.Future<$0.WarpGenerationResponse> generateWarpConfig(
      $grpc.ServiceCall call, $0.GenerateWarpConfigRequest request);

  $async.Future<$0.SystemProxyStatus> getSystemProxyStatus_Pre(
      $grpc.ServiceCall $call, $async.Future<$1.Empty> $request) async {
    return getSystemProxyStatus($call, await $request);
  }

  $async.Future<$0.SystemProxyStatus> getSystemProxyStatus($grpc.ServiceCall call, $1.Empty request);

  $async.Future<$1.Response> setSystemProxyEnabled_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.SetSystemProxyEnabledRequest> $request) async {
    return setSystemProxyEnabled($call, await $request);
  }

  $async.Future<$1.Response> setSystemProxyEnabled($grpc.ServiceCall call, $0.SetSystemProxyEnabledRequest request);

  $async.Stream<$0.LogMessage> logListener_Pre($grpc.ServiceCall $call, $async.Future<$0.LogRequest> $request) async* {
    yield* logListener($call, await $request);
  }

  $async.Stream<$0.LogMessage> logListener($grpc.ServiceCall call, $0.LogRequest request);

  $async.Future<$1.Empty> close_Pre($grpc.ServiceCall $call, $async.Future<$0.CloseRequest> $request) async {
    return close($call, await $request);
  }

  $async.Future<$1.Empty> close($grpc.ServiceCall call, $0.CloseRequest request);

  $async.Future<$0.LANIPResponse> getLANIP_Pre($grpc.ServiceCall $call, $async.Future<$1.Empty> $request) async {
    return getLANIP($call, await $request);
  }

  $async.Future<$0.LANIPResponse> getLANIP($grpc.ServiceCall call, $1.Empty request);

  $async.Future<$0.IsAdminResponse> isAdmin_Pre($grpc.ServiceCall $call, $async.Future<$1.Empty> $request) async {
    return isAdmin($call, await $request);
  }

  $async.Future<$0.IsAdminResponse> isAdmin($grpc.ServiceCall call, $1.Empty request);

  $async.Future<$0.NeedAdminBgServiceResponse> needAdminBgService_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.NeedAdminBgServiceRequest> $request) async {
    return needAdminBgService($call, await $request);
  }

  $async.Future<$0.NeedAdminBgServiceResponse> needAdminBgService(
      $grpc.ServiceCall call, $0.NeedAdminBgServiceRequest request);

  $async.Stream<$0.EnsureAdminBgServiceEvent> ensureAdminBgService_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.EnsureAdminBgServiceRequest> $request) async* {
    yield* ensureAdminBgService($call, await $request);
  }

  $async.Stream<$0.EnsureAdminBgServiceEvent> ensureAdminBgService(
      $grpc.ServiceCall call, $0.EnsureAdminBgServiceRequest request);

  $async.Future<$0.CrashReportList> listCrashReports_Pre(
      $grpc.ServiceCall $call, $async.Future<$1.Empty> $request) async {
    return listCrashReports($call, await $request);
  }

  $async.Future<$0.CrashReportList> listCrashReports($grpc.ServiceCall call, $1.Empty request);

  $async.Future<$0.ExportDiagnosticsResponse> exportDiagnostics_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.ExportDiagnosticsRequest> $request) async {
    return exportDiagnostics($call, await $request);
  }

  $async.Future<$0.ExportDiagnosticsResponse> exportDiagnostics(
      $grpc.ServiceCall call, $0.ExportDiagnosticsRequest request);

  $async.Future<$0.FetchUrlResponse> fetchUrl_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.FetchUrlRequest> $request) async {
    return fetchUrl($call, await $request);
  }

  $async.Future<$0.FetchUrlResponse> fetchUrl($grpc.ServiceCall call, $0.FetchUrlRequest request);

  $async.Stream<$0.DownloadFileProgress> downloadFile_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.DownloadFileRequest> $request) async* {
    yield* downloadFile($call, await $request);
  }

  $async.Stream<$0.DownloadFileProgress> downloadFile($grpc.ServiceCall call, $0.DownloadFileRequest request);

  $async.Future<$1.Response> startDeepSearch_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.DeepSearchRequest> $request) async {
    return startDeepSearch($call, await $request);
  }

  $async.Future<$1.Response> startDeepSearch($grpc.ServiceCall call, $0.DeepSearchRequest request);

  $async.Stream<$0.ServiceCheckReport> checkServices_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.ServiceCheckRequest> $request) async* {
    yield* checkServices($call, await $request);
  }

  $async.Stream<$0.ServiceCheckReport> checkServices($grpc.ServiceCall call, $0.ServiceCheckRequest request);

  $async.Future<$0.EncodifyEncodeResponse> encodifyEncode_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.EncodifyEncodeRequest> $request) async {
    return encodifyEncode($call, await $request);
  }

  $async.Future<$0.EncodifyEncodeResponse> encodifyEncode($grpc.ServiceCall call, $0.EncodifyEncodeRequest request);

  $async.Future<$0.EncodifyDecodeResponse> encodifyDecode_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.EncodifyDecodeRequest> $request) async {
    return encodifyDecode($call, await $request);
  }

  $async.Future<$0.EncodifyDecodeResponse> encodifyDecode($grpc.ServiceCall call, $0.EncodifyDecodeRequest request);

  $async.Future<$0.ConfigEncryptResponse> configEncrypt_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.ConfigEncryptRequest> $request) async {
    return configEncrypt($call, await $request);
  }

  $async.Future<$0.ConfigEncryptResponse> configEncrypt($grpc.ServiceCall call, $0.ConfigEncryptRequest request);

  $async.Future<$0.ConfigInspectResponse> configInspect_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.ConfigInspectRequest> $request) async {
    return configInspect($call, await $request);
  }

  $async.Future<$0.ConfigInspectResponse> configInspect($grpc.ServiceCall call, $0.ConfigInspectRequest request);

  $async.Future<$0.ExportLinksResponse> exportLinks_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.ExportLinksRequest> $request) async {
    return exportLinks($call, await $request);
  }

  $async.Future<$0.ExportLinksResponse> exportLinks($grpc.ServiceCall call, $0.ExportLinksRequest request);

  $async.Future<$1.Response> clearUsedMarks_Pre($grpc.ServiceCall $call, $async.Future<$1.Empty> $request) async {
    return clearUsedMarks($call, await $request);
  }

  $async.Future<$1.Response> clearUsedMarks($grpc.ServiceCall call, $1.Empty request);

  $async.Stream<$0.NetworkCheckReport> networkCheck_Pre(
      $grpc.ServiceCall $call, $async.Future<$1.Empty> $request) async* {
    yield* networkCheck($call, await $request);
  }

  $async.Stream<$0.NetworkCheckReport> networkCheck($grpc.ServiceCall call, $1.Empty request);

  $async.Stream<$0.FilternetReportEvent> filternetReport_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.FilternetReportRequest> $request) async* {
    yield* filternetReport($call, await $request);
  }

  $async.Stream<$0.FilternetReportEvent> filternetReport($grpc.ServiceCall call, $0.FilternetReportRequest request);

  $async.Stream<$0.ConnectionList> connectionsListener_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.ConnectionsRequest> $request) async* {
    yield* connectionsListener($call, await $request);
  }

  $async.Stream<$0.ConnectionList> connectionsListener($grpc.ServiceCall call, $0.ConnectionsRequest request);

  $async.Future<$1.Response> closeConnection_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.CloseConnectionRequest> $request) async {
    return closeConnection($call, await $request);
  }

  $async.Future<$1.Response> closeConnection($grpc.ServiceCall call, $0.CloseConnectionRequest request);

  $async.Future<$0.RouteTestResponse> testRoute_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.RouteTestRequest> $request) async {
    return testRoute($call, await $request);
  }

  $async.Future<$0.RouteTestResponse> testRoute($grpc.ServiceCall call, $0.RouteTestRequest request);

  $async.Stream<$0.AppControlRequest> appControlListener_Pre(
      $grpc.ServiceCall $call, $async.Future<$1.Empty> $request) async* {
    yield* appControlListener($call, await $request);
  }

  $async.Stream<$0.AppControlRequest> appControlListener($grpc.ServiceCall call, $1.Empty request);

  $async.Future<$1.Empty> appControlReply_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.AppControlResponse> $request) async {
    return appControlReply($call, await $request);
  }

  $async.Future<$1.Empty> appControlReply($grpc.ServiceCall call, $0.AppControlResponse request);

  $async.Future<$0.AppControlResponse> appControl_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.AppControlRequest> $request) async {
    return appControl($call, await $request);
  }

  $async.Future<$0.AppControlResponse> appControl($grpc.ServiceCall call, $0.AppControlRequest request);

  $async.Future<$0.CoreVersionResponse> getCoreVersion_Pre(
      $grpc.ServiceCall $call, $async.Future<$1.Empty> $request) async {
    return getCoreVersion($call, await $request);
  }

  $async.Future<$0.CoreVersionResponse> getCoreVersion($grpc.ServiceCall call, $1.Empty request);

  $async.Future<$1.Response> disableEgressForwarding_Pre(
      $grpc.ServiceCall $call, $async.Future<$1.Empty> $request) async {
    return disableEgressForwarding($call, await $request);
  }

  $async.Future<$1.Response> disableEgressForwarding($grpc.ServiceCall call, $1.Empty request);

  $async.Future<$1.Response> answerAuthChallenge_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.AnswerAuthChallengeRequest> $request) async {
    return answerAuthChallenge($call, await $request);
  }

  $async.Future<$1.Response> answerAuthChallenge($grpc.ServiceCall call, $0.AnswerAuthChallengeRequest request);

  $async.Stream<$0.SignInProxyInfo> signInProxy_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.SignInProxyRequest> $request) async* {
    yield* signInProxy($call, await $request);
  }

  $async.Stream<$0.SignInProxyInfo> signInProxy($grpc.ServiceCall call, $0.SignInProxyRequest request);

  $async.Future<$0.TagInProfileResponse> tagInProfile_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.TagInProfileRequest> $request) async {
    return tagInProfile($call, await $request);
  }

  $async.Future<$0.TagInProfileResponse> tagInProfile($grpc.ServiceCall call, $0.TagInProfileRequest request);

  $async.Future<$0.PanelUserList> panelUsers_Pre($grpc.ServiceCall $call, $async.Future<$1.Empty> $request) async {
    return panelUsers($call, await $request);
  }

  $async.Future<$0.PanelUserList> panelUsers($grpc.ServiceCall call, $1.Empty request);

  $async.Future<$0.PanelUserList> panelSaveUser_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.PanelUser> $request) async {
    return panelSaveUser($call, await $request);
  }

  $async.Future<$0.PanelUserList> panelSaveUser($grpc.ServiceCall call, $0.PanelUser request);

  $async.Future<$0.PanelUserList> panelDeleteUser_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.PanelUserID> $request) async {
    return panelDeleteUser($call, await $request);
  }

  $async.Future<$0.PanelUserList> panelDeleteUser($grpc.ServiceCall call, $0.PanelUserID request);

  $async.Future<$0.PanelStatusResponse> panelStatus_Pre(
      $grpc.ServiceCall $call, $async.Future<$1.Empty> $request) async {
    return panelStatus($call, await $request);
  }

  $async.Future<$0.PanelStatusResponse> panelStatus($grpc.ServiceCall call, $1.Empty request);

  $async.Future<$0.PanelStoreTraffic> panelMergeTraffic_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.PanelStoreTraffic> $request) async {
    return panelMergeTraffic($call, await $request);
  }

  $async.Future<$0.PanelStoreTraffic> panelMergeTraffic($grpc.ServiceCall call, $0.PanelStoreTraffic request);

  $async.Future<$1.Response> panelResetTraffic_Pre(
      $grpc.ServiceCall $call, $async.Future<$0.PanelUserID> $request) async {
    return panelResetTraffic($call, await $request);
  }

  $async.Future<$1.Response> panelResetTraffic($grpc.ServiceCall call, $0.PanelUserID request);
}
