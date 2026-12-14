import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// The network check, run by the front core while the page shows it: leaving the page stops the
/// checks, and nothing of it runs otherwise.
final networkCheckProvider = StreamProvider.autoDispose<NetworkCheckReport>(
  (ref) => ref.watch(hiddifyCoreServiceProvider).networkCheck(),
  // a failed check is not run again by itself: the user asks for each run
  retry: (_, _) => null,
);
