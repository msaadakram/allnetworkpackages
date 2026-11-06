import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'app_theme.dart';

/// The cool, softly illuminated surface used throughout the app.
class PremiumBackdrop extends StatelessWidget {
  const PremiumBackdrop({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFF7FBF2),
            AppColors.background,
            Color(0xFFDDEED9),
            Color(0xFFF4F8EF),
          ],
          stops: [0, 0.38, 0.76, 1],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const Positioned(
            top: -128,
            right: -72,
            child: _SoftOrb(size: 270, opacity: 0.24),
          ),
          const Positioned(
            top: 260,
            left: -118,
            child: _SoftOrb(size: 240, opacity: 0.16),
          ),
          const Positioned(
            bottom: -150,
            right: -76,
            child: _SoftOrb(size: 290, opacity: 0.15),
          ),
          child,
        ],
      ),
    );
  }
}

class _SoftOrb extends StatelessWidget {
  const _SoftOrb({required this.size, required this.opacity});

  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              Colors.white.withValues(alpha: opacity + 0.34),
              AppColors.primaryBright.withValues(alpha: opacity * 0.55),
              AppColors.primaryBright.withValues(alpha: 0),
            ],
            stops: const [0, 0.72, 1],
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: opacity * 0.8),
              offset: const Offset(5, 7),
              blurRadius: 16,
            ),
            BoxShadow(
              color: Colors.white.withValues(alpha: 0.9),
              offset: const Offset(-5, -6),
              blurRadius: 14,
            ),
          ],
        ),
      ),
    );
  }
}

/// A raised neomorphic surface with a cool shadow and a soft white highlight.
///
/// Tappable surfaces use a restrained inset shadow while pressed so the
/// interaction is clear without disturbing the calm neumorphic identity.
class NeumorphicSurface extends StatefulWidget {
  const NeumorphicSurface({
    required this.child,
    this.width,
    this.height,
    this.padding = EdgeInsets.zero,
    this.margin = EdgeInsets.zero,
    this.radius = 24,
    this.color = AppColors.surface,
    this.depth = 8,
    this.onTap,
    this.border,
    this.shadowColor = AppColors.shadow,
    super.key,
  });

  final Widget child;
  final double? width;
  final double? height;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final double radius;
  final Color color;
  final double depth;
  final VoidCallback? onTap;
  final BoxBorder? border;
  final Color shadowColor;

  @override
  State<NeumorphicSurface> createState() => _NeumorphicSurfaceState();
}

class _NeumorphicSurfaceState extends State<NeumorphicSurface> {
  bool _pressed = false;

  void _setPressed(bool pressed) {
    if (_pressed == pressed) return;
    setState(() => _pressed = pressed);
  }

  @override
  Widget build(BuildContext context) {
    final radiusValue = BorderRadius.circular(widget.radius);
    final content = Padding(padding: widget.padding, child: widget.child);
    final effectiveBorder =
        widget.border ??
        Border.all(color: AppColors.outline.withValues(alpha: 0.72));

    return AnimatedContainer(
      duration: const Duration(milliseconds: 130),
      curve: Curves.easeOut,
      width: widget.width,
      height: widget.height,
      margin: widget.margin,
      decoration: BoxDecoration(
        color: widget.color,
        borderRadius: radiusValue,
        border: effectiveBorder,
        boxShadow: _pressed
            ? [
                BoxShadow(
                  color: widget.shadowColor.withValues(alpha: 0.14),
                  offset: const Offset(0, 2),
                  blurRadius: widget.depth * 0.55,
                ),
              ]
            : [
                BoxShadow(
                  color: widget.shadowColor.withValues(alpha: 0.24),
                  offset: Offset(widget.depth * 0.22, widget.depth * 0.28),
                  blurRadius: widget.depth * 0.78,
                ),
              ],
      ),
      child: widget.onTap == null
          ? content
          : Semantics(
              button: true,
              enabled: true,
              child: Material(
                color: Colors.transparent,
                borderRadius: radiusValue,
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: widget.onTap,
                  onTapDown: (_) => _setPressed(true),
                  onTapCancel: () => _setPressed(false),
                  onTapUp: (_) => _setPressed(false),
                  borderRadius: radiusValue,
                  splashColor: AppColors.primary.withValues(alpha: 0.06),
                  highlightColor: Colors.transparent,
                  child: content,
                ),
              ),
            ),
    );
  }
}

/// The inverse of [NeumorphicSurface], used for editable fields.
class NeumorphicInset extends StatelessWidget {
  const NeumorphicInset({
    required this.child,
    this.padding = EdgeInsets.zero,
    this.margin = EdgeInsets.zero,
    this.radius = 22,
    this.color = AppColors.surface,
    this.depth = 5,
    this.shadowColor = AppColors.shadow,
    this.border,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final double radius;
  final Color color;
  final double depth;
  final Color shadowColor;
  final BoxBorder? border;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border:
            border ??
            Border.all(color: AppColors.outline.withValues(alpha: 0.7)),
        boxShadow: [
          BoxShadow(
            color: shadowColor.withValues(alpha: 0.16),
            offset: const Offset(0, 2),
            blurRadius: depth * 0.6,
          ),
        ],
      ),
      child: child,
    );
  }
}

class PremiumIconButton extends StatelessWidget {
  const PremiumIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.size = 48,
    this.iconSize = 22,
    this.iconColor = AppColors.textPrimary,
    this.selected = false,
    super.key,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final double size;
  final double iconSize;
  final Color iconColor;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onPressed != null,
      selected: selected,
      label: tooltip,
      onTap: onPressed,
      excludeSemantics: true,
      child: Tooltip(
        message: tooltip,
        child: NeumorphicSurface(
          radius: size / 2,
          padding: EdgeInsets.all(size * 0.27),
          color: selected
              ? AppColors.primary.withValues(alpha: 0.09)
              : AppColors.surface,
          depth: onPressed == null ? 3 : 6,
          border: selected
              ? Border.all(color: AppColors.primary.withValues(alpha: 0.22))
              : null,
          onTap: onPressed,
          child: Icon(
            icon,
            size: iconSize,
            color: selected
                ? AppColors.primary
                : onPressed == null
                ? AppColors.textMuted.withValues(alpha: 0.58)
                : iconColor,
          ),
        ),
      ),
    );
  }
}

class PremiumTextField extends StatefulWidget {
  const PremiumTextField({
    this.controller,
    this.hintText,
    this.prefixIcon,
    this.suffixIcon,
    this.onChanged,
    this.onSubmitted,
    this.keyboardType,
    this.textInputAction,
    this.autofocus = false,
    this.maxLength,
    this.textCapitalization = TextCapitalization.none,
    super.key,
  });

  final TextEditingController? controller;
  final String? hintText;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool autofocus;
  final int? maxLength;
  final TextCapitalization textCapitalization;

  @override
  State<PremiumTextField> createState() => _PremiumTextFieldState();
}

class _PremiumTextFieldState extends State<PremiumTextField> {
  late final FocusNode _focusNode;
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode()..addListener(_handleFocusChange);
  }

  @override
  void dispose() {
    _focusNode
      ..removeListener(_handleFocusChange)
      ..dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    if (_focused != _focusNode.hasFocus) {
      setState(() => _focused = _focusNode.hasFocus);
    }
  }

  @override
  Widget build(BuildContext context) {
    return NeumorphicInset(
      radius: 22,
      depth: _focused ? 3 : 5,
      color: _focused ? AppColors.surfaceBright : AppColors.surface,
      border: Border.all(
        color: _focused
            ? AppColors.primary.withValues(alpha: 0.38)
            : Colors.white.withValues(alpha: 0.34),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 2),
      child: TextField(
        controller: widget.controller,
        focusNode: _focusNode,
        autofocus: widget.autofocus,
        keyboardType: widget.keyboardType,
        textInputAction: widget.textInputAction,
        textCapitalization: widget.textCapitalization,
        maxLength: widget.maxLength,
        onChanged: widget.onChanged,
        onSubmitted: widget.onSubmitted,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        cursorColor: AppColors.primary,
        decoration: InputDecoration(
          counterText: '',
          hintText: widget.hintText,
          hintStyle: const TextStyle(
            color: AppColors.textMuted,
            fontSize: 14,
            fontWeight: FontWeight.w400,
          ),
          prefixIcon: widget.prefixIcon == null
              ? null
              : Icon(widget.prefixIcon, size: 21, color: AppColors.textMuted),
          prefixIconConstraints: const BoxConstraints(minWidth: 30),
          suffixIcon: widget.suffixIcon,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 17),
        ),
      ),
    );
  }
}

class GradientActionButton extends StatelessWidget {
  const GradientActionButton({
    required this.label,
    required this.onPressed,
    this.icon = Icons.arrow_forward_rounded,
    this.height = 56,
    this.compact = false,
    this.gradientColors = const [AppColors.primaryBright, AppColors.primary],
    this.shadowColor = AppColors.primary,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData icon;
  final double height;
  final bool compact;
  final List<Color> gradientColors;
  final Color shadowColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(height / 2),
        gradient: LinearGradient(colors: gradientColors),
        boxShadow: [
          BoxShadow(
            color: shadowColor.withValues(alpha: 0.24),
            offset: const Offset(0, 7),
            blurRadius: 16,
          ),
        ],
      ),
      child: Semantics(
        button: true,
        enabled: onPressed != null,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(height / 2),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: Padding(
              padding: EdgeInsets.only(left: compact ? 18 : 25, right: 10),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final labelWidget = Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: compact ? 15 : 18,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.2,
                    ),
                  );
                  final iconWidget = Container(
                    width: height * 0.66,
                    height: height * 0.66,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.17),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.13),
                      ),
                    ),
                    child: Icon(
                      icon,
                      color: Colors.white,
                      size: compact ? 20 : 24,
                    ),
                  );
                  if (!constraints.hasBoundedWidth) {
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        labelWidget,
                        const SizedBox(width: 10),
                        iconWidget,
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: labelWidget),
                      const SizedBox(width: 8),
                      iconWidget,
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class BrandEmblem extends StatelessWidget {
  const BrandEmblem({this.size = 112, this.depth = 11, super.key});

  final double size;
  final double depth;

  @override
  Widget build(BuildContext context) {
    return NeumorphicSurface(
      width: size,
      height: size,
      radius: size * 0.34,
      depth: depth,
      color: AppColors.surfaceBright,
      padding: EdgeInsets.all(size * 0.21),
      child: BrandMark(size: size * 0.58),
    );
  }
}

/// A small vector flame mark built to echo the blue ribbon in the reference.
class BrandMark extends StatelessWidget {
  const BrandMark({this.size = 64, super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: 'All Network Packages logo',
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(painter: _BrandMarkPainter()),
      ),
    );
  }
}

class _BrandMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final whiteFlame = Path()
      ..moveTo(w * 0.59, h * 0.03)
      ..cubicTo(w * 0.78, h * 0.12, w * 0.90, h * 0.27, w * 0.98, h * 0.45)
      ..cubicTo(w * 0.91, h * 0.58, w * 0.83, h * 0.72, w * 0.84, h * 0.84)
      ..cubicTo(w * 0.72, h * 0.78, w * 0.58, h * 0.65, w * 0.45, h * 0.54)
      ..cubicTo(w * 0.29, h * 0.40, w * 0.34, h * 0.18, w * 0.59, h * 0.03)
      ..close();

    final cyanFlame = Path()
      ..moveTo(w * 0.29, h * 0.17)
      ..cubicTo(w * 0.48, h * 0.28, w * 0.68, h * 0.44, w * 0.80, h * 0.64)
      ..cubicTo(w * 0.85, h * 0.74, w * 0.80, h * 0.86, w * 0.68, h * 0.93)
      ..cubicTo(w * 0.63, h * 0.75, w * 0.49, h * 0.61, w * 0.32, h * 0.49)
      ..cubicTo(w * 0.15, h * 0.37, w * 0.14, h * 0.25, w * 0.29, h * 0.17)
      ..close();

    final deepFlame = Path()
      ..moveTo(w * 0.11, h * 0.47)
      ..cubicTo(w * 0.30, h * 0.59, w * 0.49, h * 0.76, w * 0.58, h * 0.94)
      ..cubicTo(w * 0.51, h * 0.98, w * 0.45, h * 1.00, w * 0.39, h * 1.00)
      ..cubicTo(w * 0.33, h * 0.82, w * 0.18, h * 0.67, w * 0.02, h * 0.55)
      ..cubicTo(w * 0.02, h * 0.51, w * 0.05, h * 0.48, w * 0.11, h * 0.47)
      ..close();

    canvas.drawShadow(whiteFlame, const Color(0xFF526A9C), 0.14, false);
    canvas.drawPath(
      whiteFlame,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, Color(0xFFDCE8FA), Color(0xFFB8CEF0)],
          stops: [0, 0.52, 1],
        ).createShader(Offset.zero & size),
    );

    canvas.drawShadow(cyanFlame, const Color(0xFF2355BD), 0.18, false);
    canvas.drawPath(
      cyanFlame,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF8AF1FF), Color(0xFF159FEF), Color(0xFF0752CB)],
          stops: [0, 0.5, 1],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      cyanFlame,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.8, w * 0.018)
        ..color = const Color(0xFF8DEBFF).withValues(alpha: 0.62),
    );

    canvas.drawShadow(deepFlame, const Color(0xFF123681), 0.2, false);
    canvas.drawPath(
      deepFlame,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0876ED), Color(0xFF073CC5), Color(0xFF061D7D)],
          stops: [0, 0.55, 1],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      deepFlame,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.8, w * 0.018)
        ..color = const Color(0xFF55C9FF).withValues(alpha: 0.58),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class PremiumSectionTitle extends StatelessWidget {
  const PremiumSectionTitle({
    required this.title,
    this.subtitle,
    this.trailing,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 3),
          Text(
            subtitle!,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 12,
              height: 1.35,
            ),
          ),
        ],
      ],
    );

    if (trailing == null) return titleBlock;

    return LayoutBuilder(
      builder: (context, constraints) {
        final stackTrailing =
            constraints.maxWidth < 360 ||
            MediaQuery.textScalerOf(context).scale(1) > 1.3;
        if (stackTrailing) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [titleBlock, const SizedBox(height: 10), trailing!],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(child: titleBlock),
            const SizedBox(width: 12),
            trailing!,
          ],
        );
      },
    );
  }
}

class PremiumBadge extends StatelessWidget {
  const PremiumBadge({
    required this.label,
    this.icon,
    this.color = AppColors.primary,
    super.key,
  });

  final String label;
  final IconData? icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 220),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: color.withValues(alpha: 0.16)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 13, color: color),
              const SizedBox(width: 5),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class NetworkLogo extends StatelessWidget {
  const NetworkLogo({
    required this.asset,
    this.size = 58,
    this.padding = 10,
    super.key,
  });

  final String asset;
  final double size;
  final double padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.82),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow.withValues(alpha: 0.18),
            offset: const Offset(2, 3),
            blurRadius: 8,
          ),
        ],
      ),
      child: Image.asset(asset, fit: BoxFit.contain),
    );
  }
}

class PremiumTopBar extends StatelessWidget {
  const PremiumTopBar({
    required this.title,
    this.subtitle,
    this.leading,
    this.actions = const [],
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (leading != null) ...[leading!, const SizedBox(width: 13)],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  height: 1.12,
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11,
                  ),
                ),
            ],
          ),
        ),
        for (var index = 0; index < actions.length; index++) ...[
          if (index > 0) const SizedBox(width: 9),
          actions[index],
        ],
      ],
    );
  }
}

class PremiumDivider extends StatelessWidget {
  const PremiumDivider({this.width = 46, super.key});

  final double width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: 1,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppColors.outline.withValues(alpha: 0),
              AppColors.outline,
              AppColors.outline.withValues(alpha: 0),
            ],
          ),
        ),
      ),
    );
  }
}

class PremiumOrLabel extends StatelessWidget {
  const PremiumOrLabel({required this.label, super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final textStyle = TextStyle(
          color: AppColors.textMuted,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.5,
        );
        final text = Text(
          label.toUpperCase(),
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: textStyle,
        );

        if (constraints.maxWidth < 330 ||
            MediaQuery.textScalerOf(context).scale(1) > 1.3) {
          return Column(
            children: [
              text,
              const SizedBox(height: 10),
              const PremiumDivider(),
            ],
          );
        }

        return Row(
          children: [
            const Expanded(child: PremiumDivider()),
            Flexible(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: text,
              ),
            ),
            const Expanded(child: PremiumDivider()),
          ],
        );
      },
    );
  }
}

double responsiveValue(BuildContext context, double mobile, double tablet) {
  final width = MediaQuery.sizeOf(context).width;
  return width >= 700 ? tablet : mobile;
}

double scaledFont(BuildContext context, double mobile, double tablet) {
  return responsiveValue(context, mobile, tablet);
}

double clampWidth(double width, double minimum, double maximum) {
  return math.max(minimum, math.min(maximum, width));
}
