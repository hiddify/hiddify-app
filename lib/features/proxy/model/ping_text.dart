import 'package:hiddify/core/localization/translations.dart';

/// [ping] with its unit, e.g. "140 ms", as every place that shows a ping writes it.
///
/// The isolate gives it the direction of its own unit, not of the text around it: a Latin unit in a
/// right-to-left language would otherwise be drawn before the number ("ms 140").
String pingText(Translations t, int ping) => '\u2068${t.pages.proxies.delay.ping(ms: ping)}\u2069';
