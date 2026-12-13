import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Horizontal screen gutter from the design (20 dp).
const kGutter = 20.0;

enum PillTone { overdue, today, done, neutral, primary }

/// Small rounded status label. Always icon + text, never colour alone.
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    required this.tone,
    this.icon,
    this.live = false,
  });

  final String label;
  final PillTone tone;
  final IconData? icon;

  /// Shows a pulsing dot instead of [icon] (e.g. the class happening now).
  final bool live;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final status = StatusColors.of(context);
    final (bg, fg) = switch (tone) {
      PillTone.overdue => (s.errorContainer, s.onErrorContainer),
      PillTone.today => (s.tertiaryContainer, s.onTertiaryContainer),
      PillTone.done => (status.successContainer, status.onSuccessContainer),
      PillTone.primary => (s.primary, s.onPrimary),
      PillTone.neutral => (s.surfaceContainerHighest, s.onSurfaceVariant),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (live) ...[
            PulsingDot(color: fg),
            const SizedBox(width: 6),
          ] else if (icon != null) ...[
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: fg, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

/// Section title with an optional trailing text action.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
    this.padding = const EdgeInsets.fromLTRB(kGutter, 24, kGutter, 8),
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Padding(
    padding: padding,
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(title, style: Theme.of(context).textTheme.titleMedium),
          ),
        ),
        if (actionLabel != null)
          TextButton(onPressed: onAction, child: Text(actionLabel!)),
      ],
    ),
  );
}

/// Square, outlined icon button used in screen headers (48 dp target).
class HeaderIconButton extends StatelessWidget {
  const HeaderIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.filled = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
    );
    final style = filled
        ? IconButton.styleFrom(
            backgroundColor: s.primary,
            foregroundColor: s.onPrimary,
            shape: shape,
            fixedSize: const Size(48, 48),
          )
        : IconButton.styleFrom(
            backgroundColor: s.surfaceContainerLowest,
            foregroundColor: s.primary,
            side: BorderSide(color: StatusColors.of(context).fieldBorder),
            shape: shape,
            fixedSize: const Size(48, 48),
          );
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        style: style,
        icon: Icon(icon),
      ),
    );
  }
}

/// Small coloured dot identifying a subject (always next to its name).
class SubjectDot extends StatelessWidget {
  const SubjectDot({super.key, required this.color, this.size = 8});
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

/// Small dot that gently pulses, driven by an [AnimationController].
/// Stays still when the system asks to reduce motion.
class PulsingDot extends StatefulWidget {
  const PulsingDot({super.key, required this.color, this.size = 8});
  final Color color;
  final double size;

  @override
  State<PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<PulsingDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  late final Animation<double> _scale = Tween(
    begin: 0.6,
    end: 1.0,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller
        ..stop()
        ..value = 1;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaleTransition(
    scale: _scale,
    child: FadeTransition(
      opacity: _scale,
      child: SubjectDot(color: widget.color, size: widget.size),
    ),
  );
}
