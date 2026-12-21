// The machine's ABI, from dart:ffi, which the web build does not have.
export 'package:hiddify/utils/native_abi_io.dart'
    if (dart.library.js_interop) 'package:hiddify/utils/native_abi_web.dart';
