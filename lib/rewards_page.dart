// Keep using the SDK export for compatibility with Flutter 3.35–3.50.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' show parseFragment;

import 'design.dart';
import 'l10n/app_localizations.dart';
import 'timer_actions_api.dart';

class RewardsPage extends StatefulWidget {
  const RewardsPage({
    super.key,
    required this.load,
    required this.onBalance,
    required this.onTask,
  });

  final Future<RewardsTasks> Function() load;
  final Future<void> Function() onBalance;
  final Future<void> Function(TimerAction) onTask;

  @override
  State<RewardsPage> createState() => _RewardsPageState();
}

class _RewardsPageState extends State<RewardsPage> {
  late Future<RewardsTasks> _tasks = widget.load();

  void _reload() {
    final request = widget.load();
    setState(() {
      _tasks = request;
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final palette = Palette(context);
    return FutureBuilder<RewardsTasks>(
      future: _tasks,
      builder: (context, snapshot) {
        final data = snapshot.data;
        return PageBody(
          storageKey: 'rewards',
          children: [
            Text(
              strings.navigationRewards,
              style: heading(32).copyWith(color: palette.text),
            ),
            const SizedBox(height: 18),
            if (snapshot.connectionState == ConnectionState.waiting &&
                data == null)
              const Center(child: CircularProgressIndicator())
            else if (snapshot.hasError)
              Center(
                child: TextButton(
                  onPressed: _reload,
                  child: Text(strings.catalogRetry),
                ),
              )
            else if (data != null) ...[
              if (data.balance case final balance?)
                Material(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(16),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () async {
                      await widget.onBalance();
                      if (mounted) _reload();
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 6,
                              children: [
                                Text(
                                  strings.rewardsBalance,
                                  style: TextStyle(color: palette.muted),
                                ),
                                Text(
                                  balance,
                                  style: heading(
                                    34,
                                  ).copyWith(color: palette.text),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.account_balance_wallet_outlined,
                            color: palette.accent,
                          ),
                          Icon(Icons.chevron_right, color: palette.muted),
                        ],
                      ),
                    ),
                  ),
                ),
              if (data.items.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 24),
                  child: Text(
                    strings.catalogEmpty,
                    style: TextStyle(color: palette.muted),
                  ),
                ),
              for (final task in data.items)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: _TaskCard(
                    task,
                    onAction: (action) async {
                      await widget.onTask(action);
                      if (mounted) _reload();
                    },
                  ),
                ),
            ],
          ],
        );
      },
    );
  }
}

class _TaskCard extends StatelessWidget {
  const _TaskCard(this.task, {required this.onAction});

  final RewardTask task;
  final ValueChanged<TimerAction> onAction;

  @override
  Widget build(BuildContext context) {
    final palette = Palette(context);
    final progress = task.progress == null
        ? null
        : parseFragment(task.progress!).text?.trim();
    final fraction = _fraction(progress);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border.all(color: palette.line),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            _formatted(
              task.title,
              TextStyle(
                color: palette.text,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (task.description case final description?)
              _formatted(
                description,
                TextStyle(color: palette.muted, fontSize: 13),
              ),
            if (progress != null && progress.isNotEmpty)
              Text(
                progress,
                style: TextStyle(color: palette.muted, fontSize: 12),
              ),
            if (fraction != null) LinearProgressIndicator(value: fraction),
            if (task.button case final button?)
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: FilledButton(
                  onPressed: task.action == null
                      ? null
                      : () => onAction(task.action!),
                  child: Text(parseFragment(button).text ?? button),
                ),
              ),
          ],
        ),
      ),
    );
  }

  static double? _fraction(String? value) {
    if (value == null) return null;
    final parts = value.split('/');
    final total = parts.length == 2
        ? double.tryParse(parts.last.trim())
        : 100.0;
    final progress = parts.length == 2
        ? double.tryParse(parts.first.trim())
        : value.endsWith('%')
        ? double.tryParse(value.substring(0, value.length - 1).trim())
        : null;
    if (total == null ||
        progress == null ||
        !total.isFinite ||
        !progress.isFinite ||
        total <= 0) {
      return null;
    }
    return (progress / total).clamp(0.0, 1.0);
  }

  static Text _formatted(String html, TextStyle style) => Text.rich(
    TextSpan(
      style: style,
      children: parseFragment(html).nodes.map(_span).toList(),
    ),
  );

  static InlineSpan _span(dom.Node node) {
    if (node is dom.Text) return TextSpan(text: node.data);
    if (node is! dom.Element ||
        node.localName == 'script' ||
        node.localName == 'style') {
      return const TextSpan();
    }
    if (node.localName == 'br') return const TextSpan(text: '\n');
    final css = node.attributes['style'] ?? '';
    final color =
        node.attributes['color'] ??
        RegExp(
          r'(?:^|;)\s*color\s*:\s*([^;]+)',
        ).firstMatch(css)?.group(1)?.trim();
    return TextSpan(
      style: TextStyle(
        color: _color(color),
        fontWeight:
            const {'b', 'strong'}.contains(node.localName) ||
                RegExp(r'font-weight\s*:\s*(bold|[6-9]00)').hasMatch(css)
            ? FontWeight.bold
            : null,
        fontStyle: const {'i', 'em'}.contains(node.localName)
            ? FontStyle.italic
            : null,
        decoration: node.localName == 'u' ? TextDecoration.underline : null,
      ),
      children: [
        ...node.nodes.map(_span),
        if (const {'p', 'div', 'li'}.contains(node.localName))
          const TextSpan(text: '\n'),
      ],
    );
  }

  static Color? _color(String? value) {
    if (value == null) return null;
    if (RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(value)) {
      return Color(0xff000000 | int.parse(value.substring(1), radix: 16));
    }
    if (RegExp(r'^#[0-9a-fA-F]{3}$').hasMatch(value)) {
      final rgb = value.substring(1).split('').map((digit) => digit * 2).join();
      return Color(0xff000000 | int.parse(rgb, radix: 16));
    }
    return switch (value.toLowerCase()) {
      'red' => Colors.red,
      'green' => Colors.green,
      'orange' => Colors.orange,
      'blue' => Colors.blue,
      'gold' => const Color(0xffffd700),
      _ => null,
    };
  }
}
