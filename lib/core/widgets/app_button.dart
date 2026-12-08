import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class AppButton extends StatefulWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;
  final bool isSecondary;
  final double? width;

  const AppButton({
    super.key,
    required this.text,
    this.onPressed,
    this.isLoading = false,
    this.icon,
    this.isSecondary = false,
    this.width,
  });

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final Widget buttonChild = widget.isLoading
        ? SizedBox(
            height: 22,
            width: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              valueColor: AlwaysStoppedAnimation<Color>(
                widget.isSecondary ? AppColors.goldAccent : Colors.white,
              ),
            ),
          )
        : FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.icon != null) ...[
                  Icon(widget.icon, size: 19),
                  const SizedBox(width: 6),
                ],
                Text(
                  widget.text,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.2,
                    color: widget.isSecondary
                        ? AppColors.goldAccent
                        : Colors.white,
                  ),
                ),
              ],
            ),
          );

    return AnimatedScale(
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOutCubic,
      scale: _isPressed ? 0.97 : 1.0,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapUp: (_) => setState(() => _isPressed = false),
        onTapCancel: () => setState(() => _isPressed = false),
        child: SizedBox(
          width: widget.width ?? double.infinity,
          height: 52,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              backgroundColor: widget.isSecondary
                  ? AppColors.primaryNavy
                  : AppColors.electricBlue,
              foregroundColor:
                  widget.isSecondary ? AppColors.goldAccent : Colors.white,
              elevation: widget.isSecondary ? 0 : 3,
              shadowColor: widget.isSecondary
                  ? Colors.transparent
                  : AppColors.electricBlue.withOpacity(0.35),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: widget.isSecondary
                    ? const BorderSide(color: AppColors.goldAccent, width: 1.5)
                    : BorderSide.none,
              ),
            ),
            onPressed: widget.isLoading ? null : widget.onPressed,
            child: buttonChild,
          ),
        ),
      ),
    );
  }
}
