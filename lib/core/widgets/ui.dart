import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Bouton noir « pilule » comme sur la vidéo.
class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.label,
    this.onPressed,
    this.accent = false,
    this.outlined = false,
    this.loading = false,
    this.icon,
    this.expand = true,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool accent;
  final bool outlined;
  final bool loading;
  final IconData? icon;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final disabled = onPressed == null || loading;
    final bg = outlined ? Colors.transparent : (accent ? C.accent : C.ink);
    final fg = outlined ? C.ink : Colors.white;
    final child = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (loading)
          SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: fg))
        else ...[
          if (icon != null) ...[Icon(icon, size: 18, color: fg), const SizedBox(width: 8)],
          Flexible(
            child: Text(label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: fg, fontSize: 14, fontWeight: FontWeight.w600, letterSpacing: 0.1)),
          ),
        ],
      ],
    );
    return Opacity(
      opacity: disabled && !loading ? 0.4 : 1,
      child: Material(
        color: bg,
        shape: StadiumBorder(side: outlined ? const BorderSide(color: C.ink, width: 1.2) : BorderSide.none),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: disabled ? null : onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Étiquette de prix suspendue à un fil (le « Rail »).
class PriceTag extends StatelessWidget {
  const PriceTag(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 1, height: 34, color: C.ink.withAlpha(150)),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: C.white,
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: C.line),
          ),
          child: Text(text, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: C.ink)),
        ),
      ],
    );
  }
}

/// Centre le contenu avec une largeur max + marges adaptatives.
class PageWidth extends StatelessWidget {
  const PageWidth({super.key, required this.child, this.max = 1240});
  final Widget child;
  final double max;
  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    final pad = w < 600 ? 20.0 : 40.0;
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: max),
        child: Padding(padding: EdgeInsets.symmetric(horizontal: pad), child: child),
      ),
    );
  }
}

class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, this.color = C.ink, this.filled = false});
  final String text;
  final Color color;
  final bool filled;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: filled ? color : color.withAlpha(22),
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(text,
          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: filled ? Colors.white : color)),
    );
  }
}

Color statusColor(String s) {
  switch (s) {
    case 'confirmed':
    case 'completed':
    case 'approved':
    case 'verified':
    case 'released':
      return C.ok;
    case 'active':
    case 'held':
      return const Color(0xFF1F5FBF);
    case 'pending':
      return C.warn;
    case 'dispute':
    case 'cancelled':
    case 'rejected':
    case 'withheld':
      return C.bad;
    default:
      return C.muted;
  }
}

class Card2 extends StatelessWidget {
  const Card2({super.key, required this.child, this.padding = const EdgeInsets.all(20), this.onTap});
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final box = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: C.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: C.line),
      ),
      child: child,
    );
    if (onTap == null) return box;
    return MouseRegion(cursor: SystemMouseCursors.click, child: GestureDetector(onTap: onTap, behavior: HitTestBehavior.opaque, child: box));
  }
}

void toast(BuildContext context, String msg, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: error ? C.bad : C.ink,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ));
}

Widget sectionTitle(String caption, String title, {String? sub}) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(caption, style: T.caption),
      const SizedBox(height: 10),
      Text(title, style: T.h1),
      if (sub != null) ...[const SizedBox(height: 10), Text(sub, style: T.small.copyWith(fontSize: 15))],
    ],
  );
}

class Stars extends StatelessWidget {
  const Stars(this.value, {super.key, this.size = 16});
  final double value;
  final double size;
  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      for (var i = 1; i <= 5; i++)
        Icon(value >= i - 0.25 ? Icons.star_rounded : (value >= i - 0.75 ? Icons.star_half_rounded : Icons.star_outline_rounded),
            size: size, color: C.ink),
    ]);
  }
}
