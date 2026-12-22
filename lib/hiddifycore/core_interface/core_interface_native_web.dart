import 'package:hiddify/hiddifycore/core_interface/core_interface.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';

// The web build's stand-ins for the desktop core interfaces, which load the core through FFI: the
// browser's core is CoreInterfaceWeb, so a check for one of these is always false there and
// their members are never reached.

class CoreInterfaceDesktopTun extends CoreInterface {
  bool useAdminBgService = false;
  bool get usesVpnService => false;
  Future<bool> Function(Future<void> work)? wrapAdminElevation;

  Future<bool> isPrivileged() => Future.error(UnsupportedError('no admin service in the browser'));

  Future<NeedAdminBgServiceResponse> needAdminBgService({
    required String serviceMode,
    required String settingsJson,
    required AdminPreference adminPreference,
    bool privilegeErrorRemembered = false,
  }) => Future.error(UnsupportedError('no admin service in the browser'));
}

class CoreInterfaceMacOS extends CoreInterface {
  bool get tunnelServiceAvailable => false;
  bool get tunnelServiceReady => false;

  Future<void> installAdminBgService() => Future.error(UnsupportedError('no tunnel service in the browser'));
}
