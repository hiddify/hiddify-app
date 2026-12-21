import 'dart:ffi' show Abi;

/// Whether this is Linux on ARM (the arm64 packages).
bool get isLinuxArm64 => Abi.current() == Abi.linuxArm64;

/// The processor part of the ABI: x64, arm64, ia32…
String abiArch() => Abi.current().toString().split('_').last;
