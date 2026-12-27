import 'dart:convert';
import 'dart:ffi';
import 'dart:isolate';

import 'package:ffi/ffi.dart';
import 'package:path_provider/path_provider.dart';

@Native<Pointer<Utf8> Function(Pointer<Utf8>)>(symbol: 'HiddifyFirefox')
external Pointer<Utf8> _invoke(Pointer<Utf8> input);

Future<Map<String, dynamic>> firefoxCall(String action, [Map<String, dynamic> args = const {}]) async {
  final dir = (await getApplicationSupportDirectory()).path;
  return Isolate.run(() {
    final input = jsonEncode({'Op': action, 'Dir': '$dir/firefox', ...args}).toNativeUtf8();
    try {
      final result = _invoke(input);
      try {
        return jsonDecode(result.toDartString()) as Map<String, dynamic>;
      } finally {
        malloc.free(result);
      }
    } finally {
      malloc.free(input);
    }
  });
}
