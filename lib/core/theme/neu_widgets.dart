import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_theme.dart';

/// Soft 3D Neumorphic container supporting raised (convex) and sunken (concave) depth.
class NeuContainer extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final bool isConcave;
  final Color? color;
  final Color? accentColor;
  final double depth;
  final double? width;
  final double? height;

  const NeuContainer({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.borderRadius = 18,
    this.isConcave = false,
    this.color,
    this.accentColor,
    this.depth = 6,
    this.width,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    final baseColor = color ?? (isConcave ? AppTheme.surfaceDepressed : AppTheme.fieldBg);

    final shadows = isConcave
        ? [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.45),
              offset: const Offset(2, 2),
              blurRadius: 4,
            ),
            BoxShadow(
              color: AppTheme.neuLightShadow.withValues(alpha: 0.35),
              offset: const Offset(-1, -1),
              blurRadius: 3,
            ),
          ]
        : [
            BoxShadow(
              color: AppTheme.neuDarkShadow.withValues(alpha: 0.92),
              offset: Offset(depth, depth),
              blurRadius: depth * 2.2,
              spreadRadius: 0.5,
            ),
            BoxShadow(
              color: AppTheme.neuLightShadow.withValues(alpha: 0.65),
              offset: Offset(-depth * 0.85, -depth * 0.85),
              blurRadius: depth * 2.0,
              spreadRadius: 0.2,
            ),
            if (accentColor != null)
              BoxShadow(
                color: accentColor!.withValues(alpha: 0.14),
                blurRadius: 16,
                spreadRadius: 0.5,
              ),
          ];

    return Container(
      width: width,
      height: height,
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: baseColor,
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: isConcave
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppTheme.neuDarkShadow.withValues(alpha: 0.72),
                  AppTheme.surfaceDepressed,
                  AppTheme.neuLightShadow.withValues(alpha: 0.32),
                ],
              )
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.lerp(baseColor, Colors.white, 0.04)!,
                  baseColor,
                  Color.lerp(baseColor, Colors.black, 0.14)!,
                ],
              ),
        border: Border.all(
          color: accentColor != null
              ? accentColor!.withValues(alpha: 0.38)
              : (isConcave
                  ? AppTheme.neuDarkShadow.withValues(alpha: 0.8)
                  : AppTheme.neuLightShadow.withValues(alpha: 0.45)),
          width: 1.0,
        ),
        boxShadow: shadows,
      ),
      child: child,
    );
  }
}

/// Tactile Neumorphic button with physical press-down animation.
class NeuButton extends StatefulWidget {
  final VoidCallback? onTap;
  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? accentColor;
  final bool isAccentFilled;
  final double? height;

  const NeuButton({
    super.key,
    required this.onTap,
    required this.child,
    this.borderRadius = 14,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
    this.color,
    this.accentColor,
    this.isAccentFilled = false,
    this.height,
  });

  @override
  State<NeuButton> createState() => _NeuButtonState();
}

class _NeuButtonState extends State<NeuButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final accent = widget.accentColor ?? AppTheme.neonGreen;
    final fillColor = widget.isAccentFilled
        ? (enabled ? accent : accent.withValues(alpha: 0.45))
        : (widget.color ?? AppTheme.fieldBg);

    return GestureDetector(
      onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
      onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 90),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 110),
          height: widget.height,
          padding: widget.padding,
          decoration: BoxDecoration(
            color: fillColor,
            borderRadius: BorderRadius.circular(widget.borderRadius),
            border: Border.all(
              color: widget.isAccentFilled
                  ? Colors.white.withValues(alpha: 0.25)
                  : accent.withValues(alpha: _pressed ? 0.6 : 0.35),
              width: 1,
            ),
            boxShadow: _pressed
                ? [
                    BoxShadow(
                      color: AppTheme.neuDarkShadow.withValues(alpha: 0.8),
                      offset: const Offset(2, 2),
                      blurRadius: 4,
                    ),
                  ]
                : [
                    BoxShadow(
                      color: AppTheme.neuDarkShadow.withValues(alpha: 0.9),
                      offset: const Offset(5, 5),
                      blurRadius: 12,
                    ),
                    BoxShadow(
                      color: widget.isAccentFilled
                          ? accent.withValues(alpha: 0.28)
                          : AppTheme.neuLightShadow.withValues(alpha: 0.65),
                      offset: const Offset(-4, -4),
                      blurRadius: 10,
                    ),
                  ],
          ),
          child: Center(child: widget.child),
        ),
      ),
    );
  }
}

/// Concave Neumorphic text input container.
class NeuTextField extends StatelessWidget {
  final TextEditingController controller;
  final String? label;
  final String? hint;
  final IconData? icon;
  final bool obscureText;
  final TextInputType keyboardType;
  final Widget? suffixIcon;
  final int maxLines;
  final ValueChanged<String>? onSubmitted;

  const NeuTextField({
    super.key,
    required this.controller,
    this.label,
    this.hint,
    this.icon,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.suffixIcon,
    this.maxLines = 1,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) ...[
          Text(
            label!,
            style: GoogleFonts.orbitron(
              color: AppTheme.neonGreen,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.4,
            ),
          ),
          const SizedBox(height: 8),
        ],
        NeuContainer(
          isConcave: true,
          borderRadius: 14,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Row(
            children: [
              if (icon != null) ...[
                Icon(icon, color: AppTheme.neonGreen, size: 19),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: TextField(
                  controller: controller,
                  obscureText: obscureText,
                  keyboardType: keyboardType,
                  maxLines: maxLines,
                  onSubmitted: onSubmitted,
                  style: GoogleFonts.rajdhani(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
                  decoration: InputDecoration(
                    hintText: hint,
                    hintStyle: GoogleFonts.rajdhani(color: Colors.grey.shade600, fontSize: 15),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              if (suffixIcon != null) suffixIcon!,
            ],
          ),
        ),
      ],
    );
  }
}

/// Circular or rounded-square Neumorphic icon button.
class NeuIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final Color color;
  final double size;

  const NeuIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.color = AppTheme.neonGreen,
    this.size = 42,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: NeuContainer(
        width: size,
        height: size,
        borderRadius: size / 2,
        depth: 4,
        accentColor: color.withValues(alpha: 0.4),
        child: Center(child: Icon(icon, color: color, size: size * 0.48)),
      ),
    );
  }
}

/// Recessed Neumorphic progress bar with neon fill.
class NeuProgressBar extends StatelessWidget {
  final double value; // 0.0 - 1.0
  final Color color;
  final double height;

  const NeuProgressBar({
    super.key,
    required this.value,
    this.color = AppTheme.neonGreen,
    this.height = 10,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = value.clamp(0.0, 1.0);
    return NeuContainer(
      isConcave: true,
      borderRadius: height,
      height: height,
      width: double.infinity,
      child: Align(
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: clamped,
          child: Container(
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(height),
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.55),
                  blurRadius: 8,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
