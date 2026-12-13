import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart' as pb;
import 'package:hiddify/utils/custom_loggers.dart';
import 'package:logging/logging.dart';

/// Engine logs, split by the `type` field every LogMessage already carries.
///
/// They used to share one name, which meant a failed profile import and a
/// thousand connection lines landed in the same pile. Splitting costs nothing —
/// the field is already on the wire, hiddify simply ignored it.
///
///   core.core     the core itself: starting, stopping, building the config
///   core.service  the background tunnel: start, stop, permissions
///   core.config   reading and validating a profile
///   core.singbox  sing-box itself: connections, routing, dns, each line at
///                 the level sing-box gave it (its own category on the page)
Logger coreLogFor(pb.LogType type) => switch (type) {
  pb.LogType.SERVICE => _service,
  pb.LogType.CONFIG => _config,
  pb.LogType.SINGBOX => _singbox,
  _ => _core,
};

final _core = coreLogger('core');
final _service = coreLogger('service');
final _config = coreLogger('config');
// named through the factory like the rest; must equal singboxLoggerName (log_ring.dart)
final _singbox = coreLogger('singbox');
