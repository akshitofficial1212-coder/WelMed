import 'dart:ui';
import 'package:flutter/material.dart';
import '../services/storage_service.dart';

class GlassPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final BorderRadius? borderRadius;
  final Color? backgroundColor;
  final Border? border;
  final VoidCallback? onTap;
  final bool? enableBlur;

  const GlassPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.margin = EdgeInsets.zero,
    this.borderRadius,
    this.backgroundColor,
    this.border,
    this.onTap,
    this.enableBlur,
  });

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? BorderRadius.circular(22);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isLowEnd = StorageService().lowEndDeviceMode;
    final shouldBlur = enableBlur ?? !isLowEnd;

    // In high-performance / low-end mode (or when blur is off),
    // use a slightly higher opacity (0.92-0.94) to create a clean, elegant frosted
    // surface that looks virtually identical without triggering expensive GPU blur shaders or offscreen passes.
    final defaultBg = shouldBlur
        ? (isDark
            ? const Color(0xFF1E211B).withValues(alpha: 0.65)
            : Colors.white.withValues(alpha: 0.45))
        : (isDark
            ? const Color(0xFF22261F).withValues(alpha: 0.94)
            : Colors.white.withValues(alpha: 0.92));

    final defaultBorder = Border.all(
      color: isDark
          ? Colors.white.withValues(alpha: 0.12)
          : Colors.white.withValues(alpha: 0.65),
      width: 1.2,
    );

    // Keep shadows light and tight on low-end devices to avoid GPU blur rasterization
    final defaultShadowColor = isDark
        ? Colors.black.withValues(alpha: isLowEnd ? 0.15 : 0.25)
        : const Color(0xFF241D1B).withValues(alpha: isLowEnd ? 0.03 : 0.05);

    Widget content = Material(
      color: backgroundColor ?? defaultBg,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: (border != null && border!.top.style != BorderStyle.none)
            ? border!.top
            : defaultBorder.top,
      ),
      shadowColor: defaultShadowColor,
      elevation: isLowEnd ? 0 : 1,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: padding,
        child: child,
      ),
    );

    if (onTap != null) {
      content = InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: content,
      );
    }

    if (!shouldBlur) {
      return Padding(
        padding: margin,
        child: content,
      );
    }

    return Padding(
      padding: margin,
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
          child: content,
        ),
      ),
    );
  }
}
