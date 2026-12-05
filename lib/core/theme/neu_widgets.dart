import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_theme.dart';

/// Crisp cybernetic dark card container (replaces soft neumorphism with clean bordered neon aesthetic).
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
    this.borderRadius = 16,
    this.isConcave = false,
    this.color,
    this.accentColor,
    this.depth = 6,
    this.width,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = color ?? (isConcave ? AppTheme.darkBg : AppTheme.fieldBg);
    final borderColor = accentColor != null
        ? accentColor!.withValues(alpha: 0.35)
        : AppTheme.fieldBorder;

    return Container(
      width: width,
      height: height,
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: borderColor, width: 1.0),
        boxShadow: (!isConcave && accentColor != null)
            ? [
                BoxShadow(
                  color: accentColor!.withValues(alpha: 0.06),
                  blurRadius: 12,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
      child: child,
    );
  }
}

/// Crisp cybernetic dark button matching the original Synapse neon-accent design.
class NeuButton extends StatelessWidget {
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
    this.borderRadius = 12,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
    this.color,
    this.accentColor,
    this.isAccentFilled = false,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final accent = accentColor ?? AppTheme.neonGreen;
    final fillColor = isAccentFilled
        ? (enabled ? accent : Colors.grey.shade700)
        : (color ?? AppTheme.fieldBg);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: height,
        padding: padding,
        decoration: BoxDecoration(
          color: fillColor,
          borderRadius: BorderRadius.circular(borderRadius),
          border: isAccentFilled
              ? null
              : Border.all(color: accent.withValues(alpha: 0.45), width: 1.2),
          boxShadow: (isAccentFilled && enabled)
              ? [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.35),
                    blurRadius: 15,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Center(child: child),
      ),
    );
  }
}

/// Standard crisp dark cybernetic input field.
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
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 8),
        ],
        Container(
          decoration: BoxDecoration(
            color: AppTheme.fieldBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.neonGreen.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              if (icon != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Icon(icon, color: AppTheme.neonGreen, size: 20),
                )
              else
                const SizedBox(width: 14),
              Expanded(
                child: TextField(
                  controller: controller,
                  obscureText: obscureText,
                  keyboardType: keyboardType,
                  maxLines: maxLines,
                  onSubmitted: onSubmitted,
                  style: GoogleFonts.rajdhani(color: Colors.white, fontSize: 16),
                  decoration: InputDecoration(
                    hintText: hint,
                    hintStyle: GoogleFonts.rajdhani(color: Colors.grey.shade700, fontSize: 16),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 15),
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

/// Circular cybernetic icon button.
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
    this.size = 38,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          shape: BoxShape.circle,
        ),
        child: Center(child: Icon(icon, color: color, size: size * 0.5)),
      ),
    );
  }
}

/// Clean cybernetic progress bar with neon fill.
class NeuProgressBar extends StatelessWidget {
  final double value;
  final Color color;
  final double height;

  const NeuProgressBar({
    super.key,
    required this.value,
    this.color = AppTheme.neonGreen,
    this.height = 8,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = value.clamp(0.0, 1.0);
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppTheme.darkBg,
        borderRadius: BorderRadius.circular(height / 2),
      ),
      child: FractionallySizedBox(
        alignment: Alignment.centerLeft,
        widthFactor: clamped,
        child: Container(
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(height / 2),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.5),
                blurRadius: 5,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
