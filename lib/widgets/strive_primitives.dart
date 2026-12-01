import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/strive_theme.dart';

/// Maps semantic Strive icon names to crisp Material rounded vector icons.
IconData striveIconOf(String name) {
  switch (name) {
    case 'flame':
      return Icons.local_fire_department_rounded;
    case 'coins':
      return Icons.monetization_on_rounded;
    case 'target':
      return Icons.track_changes_rounded;
    case 'clock':
      return Icons.schedule_rounded;
    case 'bell':
      return Icons.notifications_active_rounded;
    case 'award':
      return Icons.military_tech_rounded;
    case 'trophy':
      return Icons.emoji_events_rounded;
    case 'shield-check':
    case 'shield':
      return Icons.verified_user_rounded;
    case 'dumbbell':
      return Icons.fitness_center_rounded;
    case 'wind':
      return Icons.directions_run_rounded;
    case 'heart-pulse':
    case 'heart':
      return Icons.favorite_rounded;
    case 'trending-up':
    case 'trending':
      return Icons.trending_up_rounded;
    case 'book-check':
    case 'book':
      return Icons.menu_book_rounded;
    case 'footprints':
      return Icons.directions_walk_rounded;
    case 'grad':
      return Icons.school_rounded;
    case 'brain':
      return Icons.psychology_rounded;
    case 'zap':
      return Icons.bolt_rounded;
    case 'smile':
      return Icons.sentiment_very_satisfied_rounded;
    case 'meh':
      return Icons.sentiment_neutral_rounded;
    case 'tired':
      return Icons.battery_2_bar_rounded;
    case 'freeze':
      return Icons.ac_unit_rounded;
    case 'star':
      return Icons.auto_awesome_rounded;
    case 'compass':
      return Icons.explore_rounded;
    case 'link':
      return Icons.link_rounded;
    case 'lock':
      return Icons.lock_rounded;
    case 'unlock':
      return Icons.lock_open_rounded;
    case 'pass':
      return Icons.check_circle_rounded;
    case 'warn':
      return Icons.warning_amber_rounded;
    case 'fail':
      return Icons.cancel_rounded;
    default:
      return Icons.track_changes_rounded;
  }
}

class _ToneStyle {
  final Color bg;
  final Color fg;
  final Color border;
  const _ToneStyle(this.bg, this.fg, this.border);
}

_ToneStyle _toneStyle(String tone, StrivePalette palette) {
  switch (tone) {
    case 'brand':
    case 'blue':
      return _ToneStyle(palette.brand50, palette.brand600, palette.brand200);
    case 'lime':
    case 'green':
      return const _ToneStyle(StriveColors.emeraldSoft, StriveColors.emeraldInk, Color(0xFFA7F3D0));
    case 'gold':
    case 'amber':
      return const _ToneStyle(StriveColors.goldSoft, Color(0xFF9C6D00), Color(0xFFF6DE8A));
    case 'orange':
      return const _ToneStyle(StriveColors.orangeSoft, StriveColors.orangeInk, StriveColors.orangeBorder);
    case 'red':
      return const _ToneStyle(StriveColors.redSoft, StriveColors.redInk, StriveColors.redBorder);
    case 'purple':
      return const _ToneStyle(Color(0xFFF3F0FF), Color(0xFF573AD9), Color(0xFFD8CCFF));
    case 'slate':
    default:
      return const _ToneStyle(StriveColors.well, StriveColors.inkMuted, StriveColors.line);
  }
}

/// Clean pastel icon badge with soft rounded corners.
class StriveSymbolBadge extends StatelessWidget {
  final String icon;
  final String tone;
  final String size; // 'sm' | 'md' | 'lg'
  final StrivePalette palette;

  const StriveSymbolBadge({
    super.key,
    required this.icon,
    this.tone = 'brand',
    this.size = 'md',
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    final t = _toneStyle(tone, palette);
    final dim = size == 'sm' ? 34.0 : (size == 'lg' ? 48.0 : 40.0);
    final radius = size == 'lg' ? 16.0 : 12.0;
    final iconSize = size == 'sm' ? 17.0 : (size == 'lg' ? 24.0 : 20.0);
    return Container(
      width: dim,
      height: dim,
      decoration: BoxDecoration(
        color: t.bg,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Center(
        child: Icon(striveIconOf(icon), size: iconSize, color: t.fg),
      ),
    );
  }
}

enum StriveButtonVariant { primary, lime, secondary, amber, danger, outline, soft, ghost }
enum StriveButtonSize { sm, md, lg }

/// Signature Deep Midnight Navy Primary Button + Soft Sky-Blue Secondary Buttons
/// matching both uploaded reference images with spring bouncy press physics.
class StriveButton extends StatefulWidget {
  final VoidCallback? onPressed;
  final Widget child;
  final StriveButtonVariant variant;
  final StriveButtonSize size;
  final bool fullWidth;
  final StrivePalette palette;

  const StriveButton({
    super.key,
    required this.onPressed,
    required this.child,
    required this.palette,
    this.variant = StriveButtonVariant.primary,
    this.size = StriveButtonSize.md,
    this.fullWidth = false,
  });

  @override
  State<StriveButton> createState() => _StriveButtonState();
}

class _StriveButtonState extends State<StriveButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final disabled = widget.onPressed == null;
    Color bg;
    Color? gradEnd;
    Color fg;
    Color? borderColor;
    Color? shadowColor;

    switch (widget.variant) {
      case StriveButtonVariant.primary:
      case StriveButtonVariant.lime:
        // Signature Deep Royal Indigo CTA harmonizing with active palette
        bg = widget.palette.ctaDark;
        gradEnd = Color.lerp(widget.palette.ctaDark, widget.palette.brand600, 0.35)!;
        fg = Colors.white;
        shadowColor = widget.palette.brand700.withValues(alpha: 0.24);
        break;
      case StriveButtonVariant.secondary:
        bg = widget.palette.brand500;
        gradEnd = widget.palette.brand600;
        fg = Colors.white;
        shadowColor = widget.palette.brand500.withValues(alpha: 0.24);
        break;
      case StriveButtonVariant.amber:
        bg = StriveColors.orange;
        gradEnd = StriveColors.orangeDark;
        fg = Colors.white;
        shadowColor = StriveColors.orange.withValues(alpha: 0.20);
        break;
      case StriveButtonVariant.danger:
        bg = StriveColors.red;
        gradEnd = StriveColors.redDark;
        fg = Colors.white;
        shadowColor = StriveColors.red.withValues(alpha: 0.20);
        break;
      case StriveButtonVariant.outline:
        bg = Colors.white;
        fg = StriveColors.ink;
        borderColor = StriveColors.line;
        break;
      case StriveButtonVariant.soft:
        bg = widget.palette.brand50;
        fg = widget.palette.brand700;
        borderColor = widget.palette.brand100;
        break;
      case StriveButtonVariant.ghost:
        bg = Colors.transparent;
        fg = widget.palette.brand600;
        break;
    }

    final minH = widget.size == StriveButtonSize.sm
        ? 38.0
        : (widget.size == StriveButtonSize.lg ? 54.0 : 48.0);
    final padH = widget.size == StriveButtonSize.sm
        ? 14.0
        : (widget.size == StriveButtonSize.lg ? 22.0 : 18.0);
    final radius = widget.size == StriveButtonSize.sm ? 13.0 : 16.0;
    final fontSize = widget.size == StriveButtonSize.sm
        ? 12.5
        : (widget.size == StriveButtonSize.lg ? 15.0 : 14.0);

    return Opacity(
      opacity: disabled ? 0.42 : 1.0,
      child: GestureDetector(
        onTapDown: disabled ? null : (_) => setState(() => _pressed = true),
        onTapUp: disabled
            ? null
            : (_) {
                setState(() => _pressed = false);
                HapticFeedback.lightImpact();
                widget.onPressed?.call();
              },
        onTapCancel: disabled ? null : () => setState(() => _pressed = false),
        child: AnimatedScale(
          duration: const Duration(milliseconds: 110),
          curve: Curves.easeOutBack,
          scale: (_pressed && !disabled) ? 0.97 : 1.0,
          child: Container(
            width: widget.fullWidth ? double.infinity : null,
            constraints: BoxConstraints(minHeight: minH),
            padding: EdgeInsets.symmetric(horizontal: padH, vertical: 11),
            decoration: BoxDecoration(
              color: gradEnd == null ? bg : null,
              gradient: gradEnd != null
                  ? LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [bg, gradEnd],
                    )
                  : null,
              borderRadius: BorderRadius.circular(radius),
              border: borderColor != null
                  ? Border.all(color: borderColor, width: 1.2)
                  : (gradEnd != null
                      ? Border.all(color: Colors.white.withValues(alpha: 0.14), width: 1)
                      : null),
              boxShadow: (shadowColor != null && !disabled)
                  ? [
                      BoxShadow(
                        color: shadowColor,
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ]
                  : null,
            ),
            child: DefaultTextStyle(
              style: TextStyle(
                color: fg,
                fontSize: fontSize,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.1,
              ),
              child: IconTheme(
                data: IconThemeData(color: fg, size: 18),
                child: Row(
                  mainAxisSize: widget.fullWidth ? MainAxisSize.max : MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: widget.child,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Dreamy glossy white surface card with airy rounded corners and subtle blue-tinted shadow.
class StriveCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color? color;
  final Color? borderColor;

  const StriveCard({
    super.key,
    required this.child,
    this.padding,
    this.color,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: color ?? Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: borderColor ?? StriveColors.line, width: 1),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF221AB2).withValues(alpha: 0.048),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Smooth selectable option card with soft sky-blue tint highlight and bouncy press.
class StriveOptionCard extends StatefulWidget {
  final bool selected;
  final VoidCallback onTap;
  final String? icon;
  final Widget? leading;
  final String tone;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final bool multi;
  final StrivePalette palette;

  const StriveOptionCard({
    super.key,
    required this.selected,
    required this.onTap,
    required this.title,
    required this.palette,
    this.icon,
    this.leading,
    this.tone = 'brand',
    this.subtitle,
    this.trailing,
    this.multi = false,
  });

  @override
  State<StriveOptionCard> createState() => _StriveOptionCardState();
}

class _StriveOptionCardState extends State<StriveOptionCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;
    final palette = widget.palette;
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        HapticFeedback.selectionClick();
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.98 : 1.0,
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: selected ? palette.brand50 : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? palette.brand400 : StriveColors.line,
              width: selected ? 1.5 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: selected
                    ? palette.brand500.withValues(alpha: 0.09)
                    : const Color(0xFF1E3A8A).withValues(alpha: 0.03),
                blurRadius: 12,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              if (widget.leading != null) ...[
                widget.leading!,
                const SizedBox(width: 12),
              ] else if (widget.icon != null) ...[
                StriveSymbolBadge(
                  icon: widget.icon!,
                  tone: selected ? 'brand' : widget.tone,
                  size: 'sm',
                  palette: palette,
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                        color: StriveColors.ink,
                      ),
                    ),
                    if (widget.subtitle != null && widget.subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        widget.subtitle!,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: StriveColors.inkMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              widget.trailing ??
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: widget.multi ? (selected ? palette.brand500 : Colors.white) : Colors.white,
                      borderRadius: widget.multi ? BorderRadius.circular(7) : null,
                      shape: widget.multi ? BoxShape.rectangle : BoxShape.circle,
                      border: Border.all(
                        color: selected ? palette.brand500 : const Color(0xFFCBD5E1),
                        width: widget.multi ? 1.6 : (selected ? 6.5 : 1.6),
                      ),
                    ),
                    child: (widget.multi && selected)
                        ? const Icon(Icons.check_rounded, size: 15, color: Colors.white)
                        : null,
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Clean white KPI tile with optional custom illustration art.
class StriveStatFrame extends StatelessWidget {
  final String label;
  final String value;
  final String icon;
  final Widget? art;
  final String color;
  final String? sub;
  final StrivePalette palette;

  const StriveStatFrame({
    super.key,
    required this.label,
    required this.value,
    required this.palette,
    this.icon = 'zap',
    this.art,
    this.color = 'brand',
    this.sub,
  });

  @override
  Widget build(BuildContext context) {
    final t = _toneStyle(color, palette);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: StriveColors.line, width: 1),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E3A8A).withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          art ??
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: t.bg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(striveIconOf(icon), size: 18, color: t.fg),
              ),
          const SizedBox(height: 8),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: StriveColors.ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            sub ?? label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: StriveColors.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}

/// Soft pastel pill badge.
class StriveStatusPill extends StatelessWidget {
  final String label;
  final String tone;
  final String? icon;
  final StrivePalette palette;

  const StriveStatusPill({
    super.key,
    required this.label,
    required this.palette,
    this.tone = 'brand',
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final t = _toneStyle(tone, palette);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: t.bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(striveIconOf(icon!), size: 12, color: t.fg),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: t.fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Smooth animated progress bar matching Image 1 & 2 (sleek rounded bar on pale sky track).
class StriveProgressBar extends StatelessWidget {
  final double value; // 0..100
  final String color;
  final double height;
  final Color? trackColor;
  final StrivePalette palette;

  const StriveProgressBar({
    super.key,
    required this.value,
    required this.palette,
    this.color = 'brand',
    this.height = 7,
    this.trackColor,
  });

  @override
  Widget build(BuildContext context) {
    final pct = (value.clamp(0, 100)) / 100.0;
    Color c1;
    Color c2;
    switch (color) {
      case 'green':
      case 'lime':
        c1 = StriveColors.emerald;
        c2 = StriveColors.lime400;
        break;
      case 'gold':
        c1 = StriveColors.goldDark;
        c2 = StriveColors.gold;
        break;
      case 'orange':
        c1 = StriveColors.orangeDark;
        c2 = StriveColors.orange;
        break;
      case 'red':
        c1 = StriveColors.redDark;
        c2 = StriveColors.red;
        break;
      case 'purple':
        c1 = const Color(0xFF573AD9);
        c2 = const Color(0xFF8C72FA);
        break;
      case 'blue':
      case 'brand':
      default:
        c1 = palette.brand600;
        c2 = palette.brand400;
        break;
    }

    return Container(
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        color: trackColor ?? palette.brand50,
        borderRadius: BorderRadius.circular(999),
      ),
      clipBehavior: Clip.antiAlias,
      child: Align(
        alignment: Alignment.centerLeft,
        child: AnimatedFractionallySizedBox(
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutCubic,
          widthFactor: pct,
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [c1, c2]),
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        ),
      ),
    );
  }
}

/// Smooth sliding-pill segmented tab switcher with haptic feedback.
class StriveSegmentTabs extends StatelessWidget {
  final List<(String value, String label)> items;
  final String value;
  final ValueChanged<String> onChange;
  final StrivePalette palette;

  const StriveSegmentTabs({
    super.key,
    required this.items,
    required this.value,
    required this.onChange,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    final activeIdx = math.max(0, items.indexWhere((e) => e.$1 == value));
    final count = math.max(1, items.length);
    final alignX = count <= 1 ? 0.0 : -1.0 + (2.0 * activeIdx / (count - 1));

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: StriveColors.well,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: StriveColors.line.withValues(alpha: 0.7), width: 0.8),
      ),
      child: SizedBox(
        height: 38,
        child: Stack(
          children: [
            Positioned.fill(
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                alignment: Alignment(alignX, 0),
                child: FractionallySizedBox(
                  widthFactor: 1.0 / count,
                  heightFactor: 1.0,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(11),
                      boxShadow: [
                        BoxShadow(
                          color: palette.brand600.withValues(alpha: 0.08),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Row(
              children: items.map((it) {
                final active = it.$1 == value;
                return Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      if (!active) {
                        HapticFeedback.selectionClick();
                        onChange(it.$1);
                      }
                    },
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 180),
                          style: TextStyle(
                            fontFamily: StriveTheme.fontFamily,
                            fontSize: 12.5,
                            fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                            color: active ? StriveColors.ink : StriveColors.inkMuted,
                          ),
                          child: Text(
                            it.$2,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

/// Clean whisper-soft rounded input field.
class StriveInputField extends StatelessWidget {
  final String? label;
  final String? hint;
  final String? placeholder;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final TextInputType? keyboardType;
  final bool obscureText;
  final int maxLines;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final StrivePalette palette;

  const StriveInputField({
    super.key,
    required this.palette,
    this.label,
    this.hint,
    this.placeholder,
    this.controller,
    this.onChanged,
    this.keyboardType,
    this.obscureText = false,
    this.maxLines = 1,
    this.prefixIcon,
    this.suffixIcon,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) ...[
          Text(
            label!,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: StriveColors.inkMuted,
            ),
          ),
          const SizedBox(height: 6),
        ],
        TextField(
          controller: controller,
          onChanged: onChanged,
          keyboardType: keyboardType,
          obscureText: obscureText,
          maxLines: maxLines,
          style: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
            color: StriveColors.ink,
          ),
          decoration: InputDecoration(
            hintText: placeholder,
            hintStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: StriveColors.inkLight,
            ),
            filled: true,
            fillColor: StriveColors.well,
            prefixIcon: prefixIcon,
            suffixIcon: suffixIcon,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: palette.brand400, width: 1.5),
            ),
          ),
        ),
        if (hint != null) ...[
          const SizedBox(height: 5),
          Text(
            hint!,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: StriveColors.inkLight,
            ),
          ),
        ],
      ],
    );
  }
}

/// Friendly minimalist empty state.
class StriveEmptyState extends StatelessWidget {
  final String icon;
  final String tone;
  final String title;
  final String desc;
  final String? actionLabel;
  final VoidCallback? onAction;
  final StrivePalette palette;

  const StriveEmptyState({
    super.key,
    required this.title,
    required this.desc,
    required this.palette,
    this.icon = 'compass',
    this.tone = 'brand',
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return StriveCard(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      child: Column(
        children: [
          StriveSymbolBadge(icon: icon, tone: tone, size: 'lg', palette: palette),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: StriveColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            desc,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: StriveColors.inkMuted,
              height: 1.45,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 16),
            StriveButton(
              onPressed: onAction,
              palette: palette,
              size: StriveButtonSize.sm,
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

/// Clean rounded white bottom sheet with smooth presentation.
Future<T?> showStriveSheet<T>({
  required BuildContext context,
  required String title,
  String? subtitle,
  required WidgetBuilder builder,
  Widget? footer,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0xFF110E4B).withValues(alpha: 0.34),
    builder: (ctx) {
      final maxH = MediaQuery.of(ctx).size.height * 0.90;
      final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
      return Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: Container(
          constraints: BoxConstraints(maxHeight: maxH),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF110E4B).withValues(alpha: 0.14),
                blurRadius: 28,
                offset: const Offset(0, -6),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 16, 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: StriveColors.ink,
                              ),
                            ),
                            if (subtitle != null && subtitle.isNotEmpty) ...[
                              const SizedBox(height: 3),
                              Text(
                                subtitle,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                  color: StriveColors.inkMuted,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: () => Navigator.of(ctx).pop(),
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: const BoxDecoration(
                            color: StriveColors.well,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.close_rounded, size: 18, color: StriveColors.inkMuted),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, thickness: 1, color: StriveColors.line),
                Flexible(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics(),
                    ),
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                    child: builder(ctx),
                  ),
                ),
                if (footer != null) ...[
                  const Divider(height: 1, thickness: 1, color: StriveColors.line),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                    child: footer,
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    },
  );
}
