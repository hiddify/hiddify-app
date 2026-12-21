// In the browser the app's files are its core's (core_files_web.dart); elsewhere they are its own.
export 'package:hiddify/core/web/core_files_io.dart'
    if (dart.library.js_interop) 'package:hiddify/core/web/core_files_web.dart';
