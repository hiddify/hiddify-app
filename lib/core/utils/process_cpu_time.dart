// The web build has no process to measure, and win32 (FFI) does not compile for it.
export 'package:hiddify/core/utils/process_cpu_time_io.dart'
    if (dart.library.js_interop) 'package:hiddify/core/utils/process_cpu_time_web.dart';
