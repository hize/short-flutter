// Keep using the SDK export for compatibility with Flutter 3.35–3.50.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'l10n/app_localizations.dart';

const wideLayoutWidth = 580.0;

const ink = Color(0xff111a2c);
const lime = Color(0xffd8f15a);
const olive = Color(0xff708139);
const night = Color(0xff1b2939);
const lightBackground = Color(0xfff9faf8);
const rewardsGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xff172923), Color(0xff36523d)],
);

class Palette {
  Palette(BuildContext context)
    : dark = Theme.of(context).brightness == Brightness.dark;

  Palette.forBrightness(Brightness brightness)
    : dark = brightness == Brightness.dark;

  final bool dark;

  Color get text => dark ? const Color(0xffedf1f2) : ink;
  Color get surface => dark ? const Color(0xff223246) : Colors.white;
  Color get line => dark ? const Color(0xff354456) : const Color(0xffe8ebef);
  Color get control => dark ? const Color(0xff304052) : const Color(0xffedf0eb);
  Color get muted => dark ? const Color(0xffa9b6c6) : const Color(0xff64717e);
  Color get accent => dark ? lime : olive;
}

TextStyle heading(double size) => TextStyle(
  fontSize: size,
  fontWeight: FontWeight.w800,
  letterSpacing: -size * .048,
  height: 1.07,
);

final pageTitleStyle = heading(
  25,
).copyWith(letterSpacing: -1.7, fontWeight: FontWeight.w900);

class PageHeader extends StatelessWidget {
  const PageHeader({super.key, required this.title, this.trailing});

  static const minHeight = 48.0;
  static const topPadding = 8.0;
  static const maxContentWidth = 850.0;

  final Widget title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: minHeight),
    child: Row(
      spacing: 12,
      children: [
        Expanded(child: Semantics(header: true, child: title)),
        ?trailing,
      ],
    ),
  );
}

class Kicker extends StatelessWidget {
  const Kicker(this.text, {super.key, this.color});
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      color: color ?? Palette(context).accent,
      fontSize: 10,
      letterSpacing: 1.45,
      fontWeight: FontWeight.w800,
    ),
  );
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton(
    this.label,
    this.onPressed, {
    super.key,
    this.white = false,
    this.icon,
    this.wide = false,
  });
  final String label;
  final VoidCallback onPressed;
  final bool white;
  final IconData? icon;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final labelWidget = Text(label);
    return SizedBox(
      width: wide ? double.infinity : null,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: white ? Colors.white : lime,
          foregroundColor: const Color(0xff18231e),
          minimumSize: Size(0, wide ? 44 : 36),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
        ),
        child: icon == null
            ? labelWidget
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 14),
                  const SizedBox(width: 7),
                  Flexible(child: labelWidget),
                ],
              ),
      ),
    );
  }
}

class RoundButton extends StatelessWidget {
  const RoundButton(this.icon, this.label, this.onPressed, {super.key});
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: label,
    onPressed: onPressed,
    icon: Icon(icon, size: 18),
    style: IconButton.styleFrom(
      backgroundColor: Palette(context).control,
      foregroundColor: Palette(context).text,
      minimumSize: const Size(38, 38),
      padding: EdgeInsets.zero,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
  );
}

class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.onDark = false});
  final bool onDark;

  @override
  Widget build(BuildContext context) => Text.rich(
    const TextSpan(
      text: 'ShortFlick',
      children: [
        TextSpan(
          text: '.',
          style: TextStyle(color: Color(0xff8ea631)),
        ),
      ],
    ),
    style: pageTitleStyle.copyWith(
      color: onDark ? Colors.white : Palette(context).text,
    ),
  );
}

class StoryCover extends StatelessWidget {
  const StoryCover(
    this.source, {
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.placeholderColor,
    this.placeholder,
  });

  final String source;
  final double? width;
  final double? height;
  final BoxFit fit;
  final AlignmentGeometry alignment;
  final Color? placeholderColor;
  final Widget? placeholder;

  @override
  Widget build(BuildContext context) {
    final fallback = SizedBox(
      width: width,
      height: height,
      child:
          placeholder ??
          ColoredBox(color: placeholderColor ?? Palette(context).control),
    );
    final uri = Uri.tryParse(source);
    if (source.isEmpty || uri == null) return fallback;

    final ImageProvider? image;
    if (uri.scheme == 'https' && uri.host.isNotEmpty) {
      image = NetworkImage(source);
    } else if (!uri.hasScheme && !uri.hasAuthority) {
      image = AssetImage(source);
    } else {
      image = null;
    }
    if (image == null) return fallback;

    return Image(
      image: image,
      width: width,
      height: height,
      fit: fit,
      alignment: alignment,
      excludeFromSemantics: true,
      frameBuilder: (context, child, frame, _) =>
          frame == null ? fallback : child,
      errorBuilder: (context, error, stackTrace) => fallback,
    );
  }
}

class TitleBar extends StatelessWidget {
  const TitleBar(this.title, this.onBack, {super.key});
  final String title;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 24),
    child: Row(
      children: [
        RoundButton(
          Icons.chevron_left_rounded,
          AppLocalizations.of(context).navigationBack,
          onBack,
        ),
        const SizedBox(width: 12),
        Expanded(child: Text(title, style: heading(21))),
      ],
    ),
  );
}

class PageBody extends StatelessWidget {
  const PageBody({
    super.key,
    required this.children,
    this.storageKey,
    this.maxContentWidth = 704,
    this.topPadding = 14,
  });
  final List<Widget> children;
  final String? storageKey;
  final double maxContentWidth;
  final double topPadding;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth;
      final gutter = width < wideLayoutWidth
          ? 19.0
          : ((width - maxContentWidth) / 2).clamp(28.0, double.infinity);
      return ListView(
        key: storageKey == null ? null : PageStorageKey(storageKey),
        padding: EdgeInsets.fromLTRB(gutter, topPadding, gutter, 20),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: children,
      );
    },
  );
}
