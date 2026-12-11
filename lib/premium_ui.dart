import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'app_theme.dart';

/// The cool, softly illuminated surface used throughout the app.
///
/// Layers a deep multi-stop base gradient, a top light sweep, large
/// aurora-like color glows, and a faint dot lattice so large empty
/// areas still feel crafted instead of flat.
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
            Color(0xFFFAFDF5),
            Color(0xFFEFF5E8),
            Color(0xFFDCE9D6),
            Color(0xFFF3F9EB),
          ],
          stops: [0, 0.36, 0.78, 1],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Soft light entering from the top edge.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xA6FFFFFF), Color(0x00FFFFFF)],
                stops: [0, 0.3],
              ),
            ),
          ),
          // Aurora glows: bright mint top-right, fresh green mid-left,
          // deep pine pooling at the bottom.
          const Positioned(
            top: -132,
            right: -84,
            child: _GlowOrb(
              size: 305,
              color: AppColors.primaryBright,
              alpha: 0.3,
            ),
          ),
          const Positioned(
            top: 178,
            left: -126,
            child: _GlowOrb(size: 265, color: Color(0xFF7FD8A4), alpha: 0.2),
          ),
          const Positioned(
            top: 46,
            left: -70,
            child: _GlowOrb(size: 120, color: AppColors.white, alpha: 0.55),
          ),
          const Positioned(
            bottom: -148,
            right: -78,
            child: _GlowOrb(size: 315, color: AppColors.primary, alpha: 0.16),
          ),
          const Positioned(
            bottom: 132,
            left: -64,
            child: _GlowOrb(
              size: 150,
              color: AppColors.primaryBright,
              alpha: 0.14,
            ),
          ),
          // Faint staggered dot lattice for texture.
          const Positioned.fill(child: CustomPaint(painter: _DotGridPainter())),
          child,
        ],
      ),
    );
  }
}

class _GlowOrb extends StatelessWidget {
  const _GlowOrb({
    required this.size,
    required this.color,
    required this.alpha,
  });

  final double size;
  final Color color;
  final double alpha;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            center: Alignment.center,
            radius: 0.72,
            colors: [
              color.withValues(alpha: alpha),
              color.withValues(alpha: alpha * 0.42),
              color.withValues(alpha: 0),
            ],
            stops: const [0, 0.62, 1],
          ),
        ),
      ),
    );
  }
}

class _DotGridPainter extends CustomPainter {
  const _DotGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const spacing = 24.0;
    const radius = 1.15;
    final dot = Paint()
      ..color = const Color(0xFF0A3B26).withValues(alpha: 0.055);
    var row = 0;
    for (var y = spacing / 2; y < size.height; y += spacing, row++) {
      final offset = row.isEven ? 0.0 : spacing / 2;
      for (var x = spacing / 2 + offset; x < size.width; x += spacing) {
        canvas.drawCircle(Offset(x, y), radius, dot);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotGridPainter oldDelegate) => false;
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
        Border.all(color: AppColors.outline.withValues(alpha: 0.55));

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
                  color: widget.shadowColor.withValues(alpha: 0.07),
                  offset: const Offset(0, 1),
                  blurRadius: widget.depth * 0.9,
                ),
              ]
            : [
                // Soft, diffused elevation (modern production card look)
                // instead of the older offset neumorphic shadow.
                BoxShadow(
                  color: widget.shadowColor.withValues(alpha: 0.11),
                  offset: Offset(0, widget.depth * 0.5),
                  blurRadius: widget.depth * 1.15,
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
            Border.all(color: AppColors.outline.withValues(alpha: 0.55)),
        boxShadow: [
          BoxShadow(
            color: shadowColor.withValues(alpha: 0.07),
            offset: const Offset(0, 2),
            blurRadius: depth * 1.0,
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

/// The real app icon (the same logo used as the launcher icon),
/// presented with a soft raised shadow and rounded silhouette.
class BrandEmblem extends StatelessWidget {
  const BrandEmblem({this.size = 112, this.depth = 11, super.key});

  final double size;
  final double depth;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(size * 0.225);
    return Semantics(
      image: true,
      label: 'All Network Packages logo',
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.65),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.shadow.withValues(alpha: 0.4),
              offset: Offset(depth * 0.35, depth * 0.5),
              blurRadius: depth * 1.9,
            ),
            BoxShadow(
              color: AppColors.primaryDeep.withValues(alpha: 0.15),
              offset: Offset(0, depth * 0.3),
              blurRadius: depth * 1.1,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: Image.asset(
            'assets/images/app_icon.png',
            fit: BoxFit.cover,
            cacheWidth: (size * 3).round(),
          ),
        ),
      ),
    );
  }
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

/// A modern indeterminate spinner: a sweeping comet-like gradient arc with a
/// soft track ring and a glowing head dot, tuned to the app's palette.
class PremiumLoadingIndicator extends StatefulWidget {
  const PremiumLoadingIndicator({this.size = 46, super.key});

  final double size;

  @override
  State<PremiumLoadingIndicator> createState() =>
      _PremiumLoadingIndicatorState();
}

class _PremiumLoadingIndicatorState extends State<PremiumLoadingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1350),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading',
      liveRegion: true,
      child: SizedBox.square(
        dimension: widget.size,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => CustomPaint(
            painter: _CometArcPainter(_controller.value),
            size: Size.square(widget.size),
          ),
        ),
      ),
    );
  }
}

class _CometArcPainter extends CustomPainter {
  const _CometArcPainter(this.progress);

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final stroke = math.max(2.6, size.shortestSide * 0.075);
    final radius = (size.shortestSide - stroke) / 2 - 1.5;

    // Soft static track so the arc always reads as a ring.
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = AppColors.outline.withValues(alpha: 0.4),
    );

    // Full circle masked by a rotating sweep gradient: transparent tail
    // ramping into a bright leading edge.
    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..shader = SweepGradient(
        colors: [
          AppColors.primaryBright.withValues(alpha: 0),
          AppColors.primaryBright.withValues(alpha: 0.05),
          AppColors.primaryBright.withValues(alpha: 0.5),
          AppColors.primaryBright,
          AppColors.primary,
        ],
        stops: const [0, 0.45, 0.78, 0.94, 1],
        transform: GradientRotation(progress * 2 * math.pi),
      ).createShader(Offset.zero & size);
    canvas.drawCircle(center, radius, arcPaint);

    // Glowing comet head at the leading edge of the arc.
    final headAngle = progress * 2 * math.pi;
    final head = Offset(
      center.dx + radius * math.cos(headAngle),
      center.dy + radius * math.sin(headAngle),
    );
    canvas.drawCircle(
      head,
      stroke * 0.95,
      Paint()
        ..color = AppColors.primaryBright.withValues(alpha: 0.9)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawCircle(head, stroke * 0.52, Paint()..color = AppColors.white);
  }

  @override
  bool shouldRepaint(covariant _CometArcPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// A label with a soft light band sweeping across it, used for loading
/// captions. Falls back to a calm static color when animations are disabled.
class PremiumShimmerText extends StatefulWidget {
  const PremiumShimmerText(
    this.label, {
    this.style,
    this.baseColor = AppColors.textMuted,
    this.highlightColor = AppColors.primaryBright,
    this.duration = const Duration(milliseconds: 1700),
    super.key,
  });

  final String label;
  final TextStyle? style;
  final Color baseColor;
  final Color highlightColor;
  final Duration duration;

  @override
  State<PremiumShimmerText> createState() => _PremiumShimmerTextState();
}

class _PremiumShimmerTextState extends State<PremiumShimmerText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style =
        widget.style ??
        const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 2.4,
        );

    if (MediaQuery.disableAnimationsOf(context)) {
      return Text(
        widget.label.toUpperCase(),
        style: style.copyWith(color: widget.baseColor),
      );
    }

    return AnimatedBuilder(
      animation: _controller,
      child: Text(widget.label.toUpperCase(), style: style),
      builder: (context, child) {
        final sweep = -1.6 + _controller.value * 3.2;
        return ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (bounds) => LinearGradient(
            begin: Alignment(sweep - 0.55, 0),
            end: Alignment(sweep + 0.55, 0),
            colors: [widget.baseColor, widget.highlightColor, widget.baseColor],
            stops: const [0, 0.5, 1],
          ).createShader(bounds),
          child: child,
        );
      },
    );
  }
}

/// Shimmering placeholder cards that mirror the package list layout, used
/// while packages are being fetched from the database.
class PremiumSkeletonList extends StatefulWidget {
  const PremiumSkeletonList({this.itemCount = 4, super.key});

  final int itemCount;

  @override
  State<PremiumSkeletonList> createState() => _PremiumSkeletonListState();
}

class _PremiumSkeletonListState extends State<PremiumSkeletonList>
    with SingleTickerProviderStateMixin {
  static const _titleWidthFactors = [0.72, 0.55, 0.66, 0.48, 0.61, 0.52];

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1250),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _bone({double? width, required double height, double radius = 8}) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.outline.withValues(alpha: 0.48),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }

  Widget _skeletonCard(int index) {
    final titleFactor = _titleWidthFactors[index % _titleWidthFactors.length];
    return NeumorphicSurface(
      margin: const EdgeInsets.fromLTRB(16, 7, 16, 9),
      radius: 24,
      depth: 5,
      color: AppColors.surfaceBright,
      padding: const EdgeInsets.fromLTRB(17, 17, 17, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FractionallySizedBox(
                      widthFactor: titleFactor,
                      alignment: Alignment.centerLeft,
                      child: _bone(height: 17, radius: 8.5),
                    ),
                    const SizedBox(height: 11),
                    Row(
                      children: [
                        _bone(width: 74, height: 24, radius: 99),
                        const SizedBox(width: 7),
                        _bone(width: 84, height: 24, radius: 99),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              _bone(width: 64, height: 64, radius: 16),
            ],
          ),
          const SizedBox(height: 15),
          Container(
            height: 1,
            color: AppColors.outline.withValues(alpha: 0.42),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _bone(width: 84, height: 46, radius: 14),
              _bone(width: 92, height: 46, radius: 14),
              _bone(width: 76, height: 46, radius: 14),
            ],
          ),
          const SizedBox(height: 16),
          _bone(height: 46, radius: 23),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading content',
      child: ExcludeSemantics(
        child: SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.only(top: 4),
          child: AnimatedBuilder(
            animation: _controller,
            child: Column(
              children: [
                for (var index = 0; index < widget.itemCount; index++)
                  _skeletonCard(index),
              ],
            ),
            builder: (context, child) {
              final sweep = -1.5 + _controller.value * 3.0;
              return ShaderMask(
                blendMode: BlendMode.srcATop,
                shaderCallback: (bounds) => LinearGradient(
                  begin: Alignment(sweep - 0.35, -0.2),
                  end: Alignment(sweep + 0.35, 0.2),
                  colors: [
                    Colors.white.withValues(alpha: 0),
                    Colors.white.withValues(alpha: 0.9),
                    Colors.white.withValues(alpha: 0),
                  ],
                  stops: const [0, 0.5, 1],
                ).createShader(bounds),
                child: child,
              );
            },
          ),
        ),
      ),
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
