// TEMPORARY: checks the app font and the bundled flag font together. Remove before committing.
import 'package:hiddify/features/proxy/keep_top/keep_tags_dialog.dart';
import 'package:material_ui/material_ui.dart';

class FlagTestPage extends StatelessWidget {
  const FlagTestPage({super.key});

  static const _codes = ['IR', 'DE', 'US', 'GB', 'FR', 'TR', 'NL', 'JP', 'CN', 'RU', 'AF', 'TJ'];

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final style = DefaultTextStyle.of(context).style;
    return Scaffold(
      appBar: AppBar(title: const Text('Flag test (temporary)')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('${flagOf('IR')} Iran', style: text.displaySmall),
          const SizedBox(height: 8),
          Text('Mahsa ${flagOf('IR')} — ∞ GiB — Settings 0123456789', style: text.titleLarge),
          Text('در ایران ${flagOf('IR')} سرور آلمان ${flagOf('DE')}', style: text.titleLarge),
          const Divider(height: 32),
          Wrap(
            spacing: 16,
            runSpacing: 12,
            children: [for (final c in _codes) Text('${flagOf(c)} $c', style: text.headlineSmall)],
          ),
          const Divider(height: 32),
          Text('fontFamily: ${style.fontFamily}', style: text.bodySmall),
          Text('fontFamilyFallback: ${style.fontFamilyFallback}', style: text.bodySmall),
        ],
      ),
    );
  }
}
