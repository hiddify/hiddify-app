import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/logger/core_logger.dart';
import 'package:hiddify/core/logger/ring/log_ring.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart' as pb;
import 'package:logging/logging.dart';

LogRecord _record(String logger, Level level) => LogRecord(level, 'line', logger);

void main() {
  test('sing-box lines get their own logger', () {
    expect(coreLogFor(pb.LogType.SINGBOX).fullName, singboxLoggerName);
    expect(coreLogFor(pb.LogType.CORE).fullName, 'core.core');
  });

  test('sing-box lines are in the sing-box category only', () {
    expect(LogCategory.singbox.matches(singboxLoggerName), isTrue);
    expect(LogCategory.core.matches(singboxLoggerName), isFalse);
    expect(LogCategory.app.matches(singboxLoggerName), isFalse);
    expect(LogCategory.boot.matches(singboxLoggerName), isFalse);
    expect(LogCategory.core.matches('core.service'), isTrue);
    expect(LogCategory.singbox.matches('core.service'), isFalse);
    expect(LogCategory.singbox.label, 'sing-box');
    expect(LogCategory.core.label, 'core');
  });

  test('the level filter applies to sing-box lines', () {
    final ring = LogRing(10)
      ..add(_record(singboxLoggerName, Level.FINE))
      ..add(_record(singboxLoggerName, Level.INFO))
      ..add(_record('core.core', Level.INFO));
    final view = ring.view(minLevel: Level.INFO, category: LogCategory.singbox);
    expect(view, hasLength(1));
    expect(view.single.loggerName, singboxLoggerName);
    expect(view.single.level, Level.INFO);
  });
}
