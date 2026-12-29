import 'dart:convert';

/// The fields with which a config names a file, a folder or a network interface of this device. The core takes
/// them out of every profile (hiddify-core config.KeepInItsPlace, `reachesDevice`), and tells it only in its log:
/// the editor does not offer them, and the user is told when a config has some.
const _reachingFields = {
  'netns',
  'ssh_server',
  'system',
  'system_interface',
  'system_interface_name',
  'interface_name',
  'useIntegratedTun',
};

const _pathSuffixes = ['_path', '_file', '_filename', '_directory', '_dir', '_folder'];

/// They look like a path and stay: a folder of the storage service, and names below the core's own folder.
const _keptPaths = {'remote_folder', 'credentials_path', 'data_directory', 'state_directory'};

/// Whether the core takes the field [name] out of an outbound or an endpoint. [isSwitch]: its value is true or
/// false (`tcp_multi_path`), so it is no path. [besideSystem]: its object has a `system` field too, whose
/// interface a `name` then is.
bool reachesDevice(String name, {bool isSwitch = false, bool besideSystem = false}) {
  if (_reachingFields.contains(name)) return true;
  if (name == 'name') return besideSystem;
  return !isSwitch && !_keptPaths.contains(name) && _pathSuffixes.any(name.endsWith);
}

// a config without any of them, as nearly every one is, is not decoded for it
final _mayReach = RegExp(
  '"(${_reachingFields.join('|')}|[A-Za-z0-9_]+(${_pathSuffixes.join('|')}))"'
  r'\s*:|cert=',
);

/// The names of the fields the outbounds and endpoints of [config] have that the core takes out; empty for a text
/// that is not the JSON of a config.
Set<String> deviceFieldsOf(String config) {
  if (!_mayReach.hasMatch(config)) return const {};
  final Object? root;
  try {
    root = jsonDecode(config);
  } on FormatException {
    return const {};
  }
  final found = <String>{};
  void walk(Object? value) {
    if (value is List) return value.forEach(walk);
    if (value is! Map) return;
    for (final MapEntry(:key, value: field) in value.entries) {
      // the names in it are the server's
      if (key == 'headers') continue;
      if (_isSet(field)) {
        if (reachesDevice('$key', isSwitch: field is bool, besideSystem: value.containsKey('system'))) {
          found.add('$key');
          continue;
        }
        if (key == 'plugin_opts' && field is String && RegExp(r'(^|;)\s*cert=').hasMatch(field)) found.add('plugin_opts cert');
      }
      walk(field);
    }
  }

  if (root is List) {
    walk(root);
  } else if (root is Map) {
    // a single proxy is a config too
    if (root.containsKey('outbounds') || root.containsKey('endpoints')) {
      walk(root['outbounds']);
      walk(root['endpoints']);
    } else {
      walk(root);
    }
  }
  return found;
}

bool _isSet(Object? value) => switch (value) {
  null || false || '' || 0 => false,
  final List<Object?> list => list.isNotEmpty,
  final Map<Object?, Object?> map => map.isNotEmpty,
  _ => true,
};
