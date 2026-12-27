import 'dart:async';

import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/profile/firefox/firefox.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/notifier/profile_notifier.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

Future<void> showFirefox(BuildContext context, WidgetRef ref, {bool adding = false}) async {
  final t = ref.read(translationsProvider).requireValue;
  final add = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _FirefoxDialog(adding: adding),
  );
  if (add == true && context.mounted) {
    await ref
        .read(addProfileNotifierProvider.notifier)
        .addManual(
          url: FirefoxVpn.subscription,
          userOverride: UserOverride(name: t.pages.profiles.firefox.title, updateInterval: 12),
        );
  }
}

class _FirefoxDialog extends ConsumerStatefulWidget {
  const _FirefoxDialog({required this.adding});
  final bool adding;

  @override
  ConsumerState<_FirefoxDialog> createState() => _FirefoxDialogState();
}

class _FirefoxDialogState extends ConsumerState<_FirefoxDialog> {
  final email = TextEditingController();
  final password = TextEditingController();
  final answer = TextEditingController();
  final dns = TextEditingController();
  final upstream = TextEditingController();
  final relay = TextEditingController();
  final proxyUser = TextEditingController();
  final proxyPassword = TextEditingController();
  final echConfig = TextEditingController();
  List<Map<String, dynamic>> accounts = [];
  Map<String, dynamic> options = {};
  Map<String, dynamic>? challenge;
  String? failure;
  bool busy = false;
  bool editing = false;

  @override
  void initState() {
    super.initState();
    unawaited(run('view'));
  }

  @override
  void dispose() {
    if (challenge != null || busy) FirefoxVpn.call('cancel').ignore();
    for (final field in [email, password, answer, dns, upstream, relay, proxyUser, proxyPassword, echConfig]) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> run(String op, [Map<String, dynamic> args = const {}]) async {
    if (busy) return;
    setState(() {
      busy = true;
      failure = null;
    });
    try {
      final result = await FirefoxVpn.call(op, args);
      if (!mounted) return;
      answer.clear();
      password.clear();
      if (result.containsKey('step')) {
        challenge = result;
      } else {
        challenge = null;
        accounts = (result['accounts'] as List).cast<Map<String, dynamic>>();
        options = result['settings'] as Map<String, dynamic>;
        dns.text = options['DNS'] as String;
        upstream.text = options['Upstream'] as String;
        relay.text = options['Relay'] as String;
        proxyUser.text = options['ProxyUser'] as String;
        proxyPassword.clear();
        echConfig.text = options['ECHConfig'] as String;
        if (op == 'save') editing = false;
        if (op == 'login' || op == 'answer') email.clear();
      }
    } catch (e) {
      if (!mounted) return;
      challenge = null;
      password.clear();
      failure = e is StateError ? e.message : 'failed';
      if (op == 'save' && failure != 'busy') failure = 'settings';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> remove(String id) async {
    final t = ref.read(translationsProvider).requireValue;
    final f = t.pages.profiles.firefox;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(f.confirm),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(t.common.cancel)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(f.logout)),
        ],
      ),
    );
    if (mounted && confirmed == true) await run('remove', {'ID': id});
  }

  Widget choice(String key, String label, List<String> values) => DropdownButtonFormField<String>(
    initialValue: options[key] as String,
    decoration: InputDecoration(labelText: label),
    items: [for (final value in values) DropdownMenuItem(value: value, child: Text(value))],
    onChanged: (value) => options[key] = value,
  );

  Widget field(
    TextEditingController controller,
    String label, {
    bool secret = false,
    TextInputType? type,
    String? hint,
    int lines = 1,
  }) => TextField(
    controller: controller,
    decoration: InputDecoration(labelText: label, helperText: hint, helperMaxLines: 3),
    maxLines: lines,
    keyboardType: type,
    textDirection: TextDirection.ltr,
    obscureText: secret,
    enableSuggestions: false,
    autocorrect: false,
  );

  Widget captchaImage(String? image, String error) {
    if (image == null || image.length > 2000000) return Text(error);
    try {
      final data = UriData.parse(image);
      if (!data.mimeType.startsWith('image/') || !data.isBase64) return Text(error);
      return Image.memory(data.contentAsBytes(), height: 100, cacheHeight: 300, errorBuilder: (_, _, _) => Text(error));
    } on FormatException {
      return Text(error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(translationsProvider).requireValue;
    final f = t.pages.profiles.firefox;
    final step = challenge?['step'];
    final image = challenge?['image'] as String?;
    final error = switch (failure) {
      null => null,
      'busy' => f.busy,
      'settings' => f.invalidSettings,
      'login' => f.invalid,
      _ => f.failed,
    };
    return PopScope(
      canPop: !busy,
      child: AlertDialog(
        scrollable: true,
        title: Text(editing ? f.advanced : f.title),
        content: SizedBox(
          width: 440,
          child: AbsorbPointer(
            absorbing: busy,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (editing) ...[
                  choice('Transport', f.transport, ['h1', 'h2', 'h3']),
                  choice('IP', f.ip, ['auto', 'ipv4', 'ipv6', 'ipv6_first', 'dual']),
                  choice('Split', f.split, ['auto', 'off', 'sni', 'first-byte', 'record']),
                  field(dns, f.dns, type: TextInputType.multiline, lines: 2, hint: f.dnsHint),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(f.fallback),
                    value: options['Fallback'] as bool,
                    onChanged: (value) => setState(() => options['Fallback'] = value),
                  ),
                  field(upstream, f.upstream),
                  choice('UpstreamType', f.proxyType, ['auto', 'socks5', 'http']),
                  field(proxyUser, f.proxyUser),
                  field(
                    proxyPassword,
                    f.proxyPassword,
                    secret: true,
                    hint: options['HasPassword'] == true ? f.passwordSaved : null,
                  ),
                  field(relay, f.relay),
                  Text(f.relayWarning, style: Theme.of(context).textTheme.bodySmall),
                  choice('RelayECH', f.ech, ['on', 'require', 'off']),
                  field(echConfig, f.echConfig),
                  Text("${f.sessions}: ${options['Sessions']}"),
                  Slider(
                    value: (options['Sessions'] as num).toDouble(),
                    min: 1,
                    max: 8,
                    divisions: 7,
                    label: options['Sessions'].toString(),
                    onChanged: (v) => setState(() => options['Sessions'] = v.round()),
                  ),
                  Text("${f.threshold}: ${options['Threshold']}"),
                  Slider(
                    value: (options['Threshold'] as num).toDouble(),
                    min: 1,
                    max: 100,
                    divisions: 99,
                    label: options['Threshold'].toString(),
                    onChanged: (v) => setState(() => options['Threshold'] = v.round()),
                  ),
                ] else if (step != null) ...[
                  if (step == 'captcha') captchaImage(image, f.imageError),
                  if (step == 'link')
                    Text(f.link)
                  else
                    field(answer, switch (step) {
                      'captcha' => f.captcha,
                      'unblock' => f.unblock,
                      'totp' => f.totp,
                      _ => f.code,
                    }),
                  if (challenge?['retry'] == true) Text(f.retry),
                ] else if (options.isNotEmpty) ...[
                  Text(f.consent, style: Theme.of(context).textTheme.bodySmall),
                  if (accounts.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(f.account, style: Theme.of(context).textTheme.titleSmall),
                    for (final account in accounts)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(account['email'] as String, textDirection: TextDirection.ltr),
                        subtitle: Text(
                          [
                            if (account['active'] == true) f.active else f.activate,
                            if (account['usage'] case {'remaining_bytes': final int remaining})
                              '${(remaining / 1073741824).toStringAsFixed(2)} GiB',
                          ].join(' · '),
                        ),
                        leading: Icon(account['active'] == true ? Icons.check_circle : Icons.account_circle_outlined),
                        onTap: () => run('activate', {'ID': account['id']}),
                        trailing: IconButton(
                          icon: const Icon(Icons.logout),
                          tooltip: f.logout,
                          onPressed: () => remove(account['id'] as String),
                        ),
                      ),
                  ],
                  field(email, f.email, type: TextInputType.emailAddress),
                  field(password, f.password, secret: true),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () {
                      if (email.text.trim().isEmpty || password.text.isEmpty) {
                        setState(() => failure = 'login');
                        return;
                      }
                      run('login', {'Email': email.text.trim(), 'Password': password.text});
                    },
                    child: Text(f.login),
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.tune),
                    label: Text(f.advanced),
                    onPressed: () => setState(() {
                      editing = true;
                      failure = null;
                    }),
                  ),
                ],
                if (error != null)
                  Semantics(
                    liveRegion: true,
                    child: Text(error, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                  ),
                if (busy) const LinearProgressIndicator(),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: busy
                ? null
                : () {
                    if (editing) {
                      setState(() => editing = false);
                      run('view');
                    } else if (step != null) {
                      run('cancel');
                    } else {
                      Navigator.pop(context);
                    }
                  },
            child: Text(step != null || editing ? t.common.cancel : t.common.close),
          ),
          if (editing)
            FilledButton(
              onPressed: busy
                  ? null
                  : () => run('save', {
                      'Settings': {
                        ...options,
                        'DNS': dns.text.trim(),
                        'Upstream': upstream.text.trim(),
                        'ProxyUser': proxyUser.text.trim(),
                        if (proxyPassword.text.isNotEmpty) 'ProxyPassword': proxyPassword.text,
                        'ECHConfig': echConfig.text.trim(),
                        'Relay': relay.text.trim(),
                      },
                    }),
              child: Text(t.common.save),
            )
          else if (step != null)
            FilledButton(onPressed: busy ? null : () => run('answer', {'Answer': answer.text}), child: Text(f.verify))
          else if (accounts.isNotEmpty && widget.adding)
            FilledButton(onPressed: busy ? null : () => Navigator.pop(context, true), child: Text(f.save))
          else if (options.isEmpty && !busy)
            FilledButton(onPressed: () => run('view'), child: Text(t.errors.tryAgain)),
        ],
      ),
    );
  }
}
