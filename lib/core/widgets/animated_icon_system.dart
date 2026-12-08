import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../theme/app_colors.dart';

/// Reusable Animated Feature Icon with floating, pulsing, and rotation capabilities.
class AnimatedFeatureIcon extends StatefulWidget {
  final IconData icon;
  final Color color;
  final double size;
  final bool animateFloat;
  final bool animatePulse;
  final bool animateRotation;
  final BoxDecoration? containerDecoration;
  final EdgeInsetsGeometry padding;

  const AnimatedFeatureIcon({
    super.key,
    required this.icon,
    this.color = AppColors.goldAccent,
    this.size = 26.0,
    this.animateFloat = true,
    this.animatePulse = false,
    this.animateRotation = false,
    this.containerDecoration,
    this.padding = const EdgeInsets.all(12),
  });

  @override
  State<AnimatedFeatureIcon> createState() => _AnimatedFeatureIconState();
}

class _AnimatedFeatureIconState extends State<AnimatedFeatureIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _floatAnimation;
  late Animation<double> _pulseAnimation;
  late Animation<double> _rotationAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );

    final isTest = WidgetsBinding.instance.runtimeType
        .toString()
        .contains('AutomatedTestWidgetsFlutterBinding');

    if (!isTest) {
      _controller.repeat(reverse: true);
    } else {
      _controller.value = 0.5;
    }

    _floatAnimation = Tween<double>(begin: -2.0, end: 2.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.08).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    _rotationAnimation = Tween<double>(begin: -0.05, end: 0.05).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        double offsetY = widget.animateFloat ? _floatAnimation.value : 0.0;
        double scale = widget.animatePulse ? _pulseAnimation.value : 1.0;
        double angle = widget.animateRotation ? _rotationAnimation.value : 0.0;

        Widget iconWidget = Transform.rotate(
          angle: angle,
          child: Transform.scale(
            scale: scale,
            child: Icon(
              widget.icon,
              color: widget.color,
              size: widget.size,
            ),
          ),
        );

        if (widget.containerDecoration != null) {
          iconWidget = Container(
            padding: widget.padding,
            decoration: widget.containerDecoration,
            child: iconWidget,
          );
        }

        return Transform.translate(
          offset: Offset(0, offsetY),
          child: iconWidget,
        );
      },
    );
  }
}

/// Interactive Icon Button with tap scale, ripple, and glow feedback.
class InteractiveIconButton extends StatefulWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final Color color;
  final double size;
  final String? tooltip;
  final Color? backgroundColor;

  const InteractiveIconButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.color = AppColors.goldAccent,
    this.size = 22.0,
    this.tooltip,
    this.backgroundColor,
  });

  @override
  State<InteractiveIconButton> createState() => _InteractiveIconButtonState();
}

class _InteractiveIconButtonState extends State<InteractiveIconButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    Widget buttonWidget = AnimatedScale(
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOutCubic,
      scale: _isPressed ? 0.88 : 1.0,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapUp: (_) => setState(() => _isPressed = false),
        onTapCancel: () => setState(() => _isPressed = false),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: widget.backgroundColor ?? Colors.transparent,
            shape: BoxShape.circle,
            boxShadow: _isPressed
                ? [
                    BoxShadow(
                      color: widget.color.withOpacity(0.3),
                      blurRadius: 10,
                      spreadRadius: 1,
                    )
                  ]
                : [],
          ),
          child: Icon(
            widget.icon,
            color: widget.color,
            size: widget.size,
          ),
        ),
      ),
    );

    if (widget.tooltip != null) {
      buttonWidget = Tooltip(
        message: widget.tooltip!,
        child: buttonWidget,
      );
    }

    return InkWell(
      onTap: widget.onPressed,
      borderRadius: BorderRadius.circular(20),
      child: buttonWidget,
    );
  }
}

/// Animated Navigation Icon for Tab Bars with animated scale and active glow dot.
class AnimatedNavigationIcon extends StatelessWidget {
  final IconData activeIcon;
  final IconData inactiveIcon;
  final bool isSelected;
  final Color activeColor;
  final Color inactiveColor;

  const AnimatedNavigationIcon({
    super.key,
    required this.activeIcon,
    required this.inactiveIcon,
    required this.isSelected,
    this.activeColor = AppColors.goldAccent,
    this.inactiveColor = AppColors.darkSecondaryText,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedScale(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutBack,
          scale: isSelected ? 1.15 : 1.0,
          child: Icon(
            isSelected ? activeIcon : inactiveIcon,
            color: isSelected ? activeColor : inactiveColor,
            size: 22,
          ),
        ),
        if (isSelected) ...[
          const SizedBox(height: 3),
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 4,
            height: 4,
            decoration: BoxDecoration(
              color: activeColor,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: activeColor.withOpacity(0.6),
                  blurRadius: 4,
                  spreadRadius: 1,
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Animated Pulse Status Badge for indicators (e.g. OFFLINE, Active, GPS).
class AnimatedStatusIcon extends StatefulWidget {
  final Color color;
  final double size;
  final IconData? icon;

  const AnimatedStatusIcon({
    super.key,
    this.color = AppColors.success,
    this.size = 12.0,
    this.icon,
  });

  @override
  State<AnimatedStatusIcon> createState() => _AnimatedStatusIconState();
}

class _AnimatedStatusIconState extends State<AnimatedStatusIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    final isTest = WidgetsBinding.instance.runtimeType
        .toString()
        .contains('AutomatedTestWidgetsFlutterBinding');

    if (!isTest) {
      _controller.repeat();
    } else {
      _controller.value = 0.5;
    }

    _pulseAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: widget.size + (8 * _pulseAnimation.value),
              height: widget.size + (8 * _pulseAnimation.value),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.color.withOpacity(1.0 - _pulseAnimation.value),
              ),
            ),
            Container(
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.color,
              ),
              child: widget.icon != null
                  ? Icon(
                      widget.icon,
                      size: widget.size * 0.7,
                      color: Colors.white,
                    )
                  : null,
            ),
          ],
        );
      },
    );
  }
}

/// Shimmer Loading Placeholder Card for data fetching & content loading.
class ShimmerLoadingCard extends StatelessWidget {
  final double height;
  final double borderRadius;

  const ShimmerLoadingCard({
    super.key,
    this.height = 100.0,
    this.borderRadius = 18.0,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Shimmer.fromColors(
      baseColor: isDark ? AppColors.secondaryNavy : Colors.grey.shade300,
      highlightColor: isDark ? AppColors.darkCardNavy : Colors.grey.shade100,
      child: Container(
        height: height,
        width: double.infinity,
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkCardNavy : Colors.white,
          borderRadius: BorderRadius.circular(borderRadius),
        ),
      ),
    );
  }
}
