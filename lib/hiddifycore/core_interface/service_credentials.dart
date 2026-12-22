import 'dart:convert';
import 'dart:io';

import 'package:grpc/grpc.dart';
import 'package:hiddify/hiddifycore/core_interface/mtls_channel_cred.dart';
import 'package:path/path.dart' as p;

/// The credentials of a channel to the VPN service: its own certificate [certificatePem] and no
/// other, so another program that took its port while it was down never gets the control secret or
/// the profile (hiddify-core v2/hcore/adminbgservice/certificate.go). Null for a service of a version
/// without one, which is replaced before the app connects.
ChannelCredentials serviceCredentials(String? certificatePem) {
  if (certificatePem == null) return const ChannelCredentials.insecure();
  return ChannelCredentials.secure(
    certificates: utf8.encode(certificatePem),
    authority: '127.0.0.1',
    // also asked where the system's TLS does not take a certificate for an address
    onBadCertificate: (certificate, _) => isCertificate(certificate, certificatePem),
  );
}

/// The certificate the installed service keeps in its [dataDirectory], where only an administrator
/// can write; null when there is none.
String? readServiceCertificate(String dataDirectory) {
  final file = File(p.join(dataDirectory, 'control.crt'));
  return file.existsSync() ? file.readAsStringSync() : null;
}
