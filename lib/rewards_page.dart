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
          maxContentWidth: PageHeader.maxContentWidth,
          topPadding: PageHeader.topPadding,
          children: [
            PageHeader(
              title: Text(
                strings.navigationRewards,
                style: pageTitleStyle.copyWith(color: palette.text),
              ),
            ),
            const SizedBox(height: 16),
            if (snapshot.connectionState == ConnectionState.waiting &&
                data == null)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: SizedBox.square(
                    dimension: 24,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  ),
                ),
              )
            else if (snapshot.hasError)
              _RewardsMessage(
                message: strings.rewardsTasksLoadFailed,
                action: PrimaryButton(strings.catalogRetry, _reload),
              )
            else if (data != null) ...[
              if (data.balance case final balance?) ...[
                _BalanceCard(
                  label: strings.rewardsBalance,
                  balance: balance,
                  onTap: () async {
                    await widget.onBalance();
                    if (mounted) _reload();
                  },
                ),
                const SizedBox(height: 24),
              ],
              Semantics(
                header: true,
                child: Text(
                  strings.rewardsTasks,
                  style: heading(22).copyWith(color: palette.text),
                ),
              ),
              const SizedBox(height: 10),
              if (data.items.isEmpty)
                _RewardsMessage(message: strings.rewardsTasksEmpty),
              for (final (index, task) in data.items.indexed)
                _TaskRow(
                  task,
                  first: index == 0,
                  last: index == data.items.length - 1,
                  onAction: (action) async {
                    await widget.onTask(action);
                    if (mounted) _reload();
                  },
                ),
            ],
          ],
        );
      },
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({
    required this.label,
    required this.balance,
    required this.onTap,
  });

  final String label;
  final String balance;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    borderRadius: BorderRadius.circular(22),
    clipBehavior: Clip.antiAlias,
    child: Ink(
      decoration: const BoxDecoration(gradient: rewardsGradient),
      child: InkWell(
        onTap: onTap,
        child: Stack(
          children: [
            PositionedDirectional(
              end: -48,
              top: -55,
              child: IgnorePointer(
                child: Container(
                  width: 216,
                  height: 216,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: lime.withValues(alpha: .20)),
                  ),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: lime.withValues(alpha: .15)),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 10,
                children: [
                  Row(
                    spacing: 8,
                    children: [
                      const Icon(
                        Icons.account_balance_wallet_outlined,
                        color: lime,
                        size: 19,
                      ),
                      Flexible(
                        child: Text(
                          label,
                          style: const TextStyle(
                            color: Color(0xffe1eadc),
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    spacing: 12,
                    children: [
                      Expanded(child: _BalanceAmount(balance)),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: lime,
                        ),
                        child: SizedBox.square(
                          dimension: 42,
                          child: Icon(
                            Icons.arrow_forward_rounded,
                            color: ink,
                            size: 21,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _BalanceAmount extends StatelessWidget {
  const _BalanceAmount(this.amount);

  final String amount;

  @override
  Widget build(BuildContext context) {
    final compactStyle = heading(22).copyWith(color: Colors.white);
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(
            text: amount,
            style: DefaultTextStyle.of(context).style.merge(compactStyle),
          ),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          locale: Localizations.maybeLocaleOf(context),
        )..layout();
        final needsWrap = painter.width > constraints.maxWidth;
        painter.dispose();

        if (needsWrap) return Text(amount, style: compactStyle);
        return FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            amount,
            softWrap: false,
            style: heading(40).copyWith(color: Colors.white),
          ),
        );
      },
    );
  }
}

class _RewardsMessage extends StatelessWidget {
  const _RewardsMessage({required this.message, this.action});

  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final palette = Palette(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          spacing: 12,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: palette.muted),
            ),
            ?action,
          ],
        ),
      ),
    );
  }
}

class _TaskRow extends StatelessWidget {
  const _TaskRow(
    this.task, {
    required this.first,
    required this.last,
    required this.onAction,
  });

  final RewardTask task;
  final bool first;
  final bool last;
  final ValueChanged<TimerAction> onAction;

  @override
  Widget build(BuildContext context) {
    final palette = Palette(context);
    final progress = task.progress == null
        ? null
        : parseFragment(task.progress!).text?.trim();
    final fraction = _fraction(progress);
    final action = task.action;
    final icon = switch (action?.kind) {
      TimerActionKind.home => Icons.play_circle_outline_rounded,
      TimerActionKind.rate ||
      TimerActionKind.review => Icons.star_outline_rounded,
      TimerActionKind.copy => Icons.content_copy_rounded,
      _ => Icons.card_giftcard_rounded,
    };
    final accentText = palette.dark ? lime : const Color(0xff455524);
    final accentSurface = palette.dark
        ? const Color(0xff34463d)
        : const Color(0xffedf2d9);
    final progressWidget = progress == null || progress.isEmpty
        ? null
        : Row(
            spacing: 8,
            children: [
              if (fraction != null)
                Expanded(
                  child: LinearProgressIndicator(
                    value: fraction,
                    minHeight: 5,
                    stopIndicatorRadius: 0,
                    borderRadius: BorderRadius.circular(3),
                    backgroundColor: palette.control,
                    color: palette.accent,
                  ),
                ),
              Flexible(
                child: Text(
                  progress,
                  style: TextStyle(
                    color: palette.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          );
    final buttonLabel = task.button;
    final button = buttonLabel == null
        ? null
        : FilledButton(
            onPressed: action == null ? null : () => onAction(action),
            style: FilledButton.styleFrom(
              backgroundColor: accentSurface,
              foregroundColor: accentText,
              disabledBackgroundColor: palette.control,
              disabledForegroundColor: palette.muted,
              minimumSize: const Size(0, 34),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              textStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(9),
              ),
            ),
            child: Text(
              parseFragment(buttonLabel).text ?? buttonLabel,
              textAlign: TextAlign.center,
            ),
          );
    const corner = Radius.circular(18);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.vertical(
          top: first ? corner : Radius.zero,
          bottom: last ? corner : Radius.zero,
        ),
      ),
      child: Column(
        children: [
          if (!first)
            Divider(height: 1, indent: 14, endIndent: 14, color: palette.line),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: accentSurface,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: SizedBox.square(
                    dimension: 38,
                    child: Icon(icon, size: 19, color: accentText),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      _formatted(
                        task.title,
                        TextStyle(
                          color: palette.text,
                          fontSize: 16,
                          height: 1.2,
                          fontWeight: FontWeight.w700,
                        ),
                        palette,
                      ),
                      if (task.description case final description?)
                        _formatted(
                          description,
                          TextStyle(
                            color: palette.muted,
                            fontSize: 13,
                            height: 1.25,
                          ),
                          palette,
                        ),
                      if (progressWidget != null && button != null)
                        LayoutBuilder(
                          builder: (context, constraints) => Row(
                            spacing: 10,
                            children: [
                              Expanded(child: progressWidget),
                              ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth: constraints.maxWidth / 2,
                                ),
                                child: button,
                              ),
                            ],
                          ),
                        )
                      else if (progressWidget != null)
                        progressWidget
                      else if (button != null)
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: button,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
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

  static Text _formatted(String html, TextStyle style, Palette palette) =>
      Text.rich(
        TextSpan(
          style: style,
          children: parseFragment(
            html,
          ).nodes.map((node) => _span(node, palette)).toList(),
        ),
      );

  static InlineSpan _span(dom.Node node, Palette palette) {
    if (node is dom.Text) return TextSpan(text: node.data);
    if (node is! dom.Element ||
        node.localName == 'script' ||
        node.localName == 'style') {
      return const TextSpan();
    }
    if (node.localName == 'br') return const TextSpan(text: '\n');
    final css = node.attributes['style'] ?? '';
    final color = _color(
      node.attributes['color'] ??
          RegExp(
            r'(?:^|;)\s*color\s*:\s*([^;]+)',
          ).firstMatch(css)?.group(1)?.trim(),
    );
    return TextSpan(
      style: TextStyle(
        color: color == null ? null : _readableColor(color, palette),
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
        ...node.nodes.map((child) => _span(child, palette)),
        if (const {'p', 'div', 'li'}.contains(node.localName))
          const TextSpan(text: '\n'),
      ],
    );
  }

  static Color _readableColor(Color color, Palette palette) {
    final background = palette.surface.computeLuminance() + .05;
    for (var step = 0; step < 10; step++) {
      final candidate = Color.lerp(color, palette.text, step / 10)!;
      final luminanceRatio = (candidate.computeLuminance() + .05) / background;
      if (luminanceRatio >= 4.5 || luminanceRatio <= 1 / 4.5) return candidate;
    }
    return palette.text;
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
