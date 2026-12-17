import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';

void main() {
  test('warp, psiphon and another profile are selectable', () {
    expect(ChainMode.selectable, unorderedEquals([ChainMode.psiphon, ChainMode.warp, ChainMode.profile]));
  });

  test('a stored profile mode is kept, an unknown one falls back to the default', () {
    expect(ChainMode.fromStored('profile', ChainMode.warp), ChainMode.profile);
    expect(ChainMode.fromKey('profile'), ChainMode.profile);
    expect(ChainMode.fromStored('unknown', ChainMode.psiphon), ChainMode.psiphon);
  });

  test('stored warp and psiphon modes are kept', () {
    expect(ChainMode.fromStored('warp', ChainMode.psiphon), ChainMode.warp);
    expect(ChainMode.fromStored('psiphon', ChainMode.warp), ChainMode.psiphon);
  });

  test('a WARP hop sends the core the key of its tunnel', () {
    expect(ChainMode.warp.coreKey(WarpTunnel.auto), 'warp_auto');
    expect(ChainMode.warp.coreKey(WarpTunnel.wireguard), 'warp');
    expect(ChainMode.warp.coreKey(WarpTunnel.amneziaWg), 'warp_awg');
    expect(ChainMode.warp.coreKey(WarpTunnel.masque), 'warp_masque');
    expect(ChainMode.psiphon.coreKey(WarpTunnel.masque), 'psiphon');
  });

  test('every WARP tunnel key reads back as WARP', () {
    for (final tunnel in WarpTunnel.values) {
      expect(ChainMode.fromKey(tunnel.key), ChainMode.warp);
    }
    expect(ChainMode.fromKey('psiphon'), ChainMode.psiphon);
    expect(ChainMode.fromKey('unknown'), isNull);
  });
}
