import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class AppCard extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final bool hasGoldBorder;
  final Gradient? gradient;
  final double borderRadius;

  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(18),
    this.margin,
    this.hasGoldBorder = false,
    this.gradient,
    this.borderRadius = 18.0,
  });

  @override
  State<AppCard> createState() => _AppCardState();
}

class _AppCardState extends State<AppCard> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final cardBorder = Border.all(
      color: widget.hasGoldBorder
          ? AppColors.goldAccent
          : (isDark ? AppColors.borderDark : AppColors.borderLight),
      width: widget.hasGoldBorder ? 1.5 : 1.0,
    );

    final cardShadows = [
      BoxShadow(
        color: isDark
            ? Colors.black.withOpacity(0.35)
            : AppColors.primaryNavy.withOpacity(0.06),
        blurRadius: 16,
        spreadRadius: 0,
        offset: const Offset(0, 6),
      ),
      BoxShadow(
        color: isDark
            ? Colors.black.withOpacity(0.15)
            : AppColors.primaryNavy.withOpacity(0.02),
        blurRadius: 4,
        spreadRadius: 0,
        offset: const Offset(0, 2),
      ),
    ];

    Widget cardDecoration = Container(
      padding: widget.padding,
      decoration: BoxDecoration(
        color: widget.gradient != null
            ? null
            : (isDark ? AppColors.darkCardNavy : AppColors.whiteCard),
        gradient: widget.gradient,
        borderRadius: BorderRadius.circular(widget.borderRadius),
        border: cardBorder,
        boxShadow: cardShadows,
      ),
      child: widget.child,
    );

    if (widget.margin != null) {
      cardDecoration = Padding(padding: widget.margin!, child: cardDecoration);
    }

    if (widget.onTap != null) {
      return AnimatedScale(
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        scale: _isPressed ? 0.985 : 1.0,
        child: GestureDetector(
          onTapDown: (_) => setState(() => _isPressed = true),
          onTapUp: (_) => setState(() => _isPressed = false),
          onTapCancel: () => setState(() => _isPressed = false),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: widget.onTap,
              borderRadius: BorderRadius.circular(widget.borderRadius),
              splashColor: AppColors.goldAccent.withOpacity(0.15),
              highlightColor: AppColors.goldAccent.withOpacity(0.06),
              child: cardDecoration,
            ),
          ),
        ),
      );
    }

    return cardDecoration;
  }
}
