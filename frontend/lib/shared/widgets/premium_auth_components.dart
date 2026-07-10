import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/constants/app_typography.dart';

/// Custom Painter to draw elegant background gradients, blurred organic blobs,
/// and subtle culinary line-art patterns for a premium corporate atmosphere.
class PremiumBackgroundPainter extends CustomPainter {
  final bool dark;

  PremiumBackgroundPainter({this.dark = false});

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Organic blurred background blobs
    final paintSage = Paint()
      ..color = dark
          ? AppColors.sageGreen.withAlpha(16)
          : AppColors.sageGreen.withAlpha(24)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 100);
    canvas.drawCircle(
        Offset(size.width * 0.1, size.height * 0.15), 180, paintSage);

    final paintTerracotta = Paint()
      ..color = dark
          ? AppColors.terracotta.withAlpha(10)
          : AppColors.terracotta.withAlpha(14)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 110);
    canvas.drawCircle(
        Offset(size.width * 0.95, size.height * 0.75), 220, paintTerracotta);

    final paintGold = Paint()
      ..color = dark
          ? AppColors.warmGold.withAlpha(12)
          : AppColors.warmGold.withAlpha(18)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 90);
    canvas.drawCircle(
        Offset(size.width * 0.85, size.height * 0.1), 140, paintGold);

    // 2. Subtle abstract decorative curves (waves)
    final linePaint = Paint()
      ..color = dark
          ? AppColors.white.withAlpha(12)
          : AppColors.oliveGreen.withAlpha(20)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final path1 = Path()
      ..moveTo(0, size.height * 0.2)
      ..quadraticBezierTo(size.width * 0.2, size.height * 0.12,
          size.width * 0.45, size.height * 0.28)
      ..quadraticBezierTo(
          size.width * 0.7, size.height * 0.45, size.width, size.height * 0.38);
    canvas.drawPath(path1, linePaint);

    final path2 = Path()
      ..moveTo(0, size.height * 0.78)
      ..quadraticBezierTo(size.width * 0.35, size.height * 0.88,
          size.width * 0.65, size.height * 0.72)
      ..quadraticBezierTo(size.width * 0.82, size.height * 0.64, size.width,
          size.height * 0.82);
    canvas.drawPath(path2, linePaint);

    // 3. Premium food-focused line-art (Cloche dome and Sage/Basil leaf)
    _drawCloche(canvas, Offset(size.width * 0.88, size.height * 0.24), 30);
    _drawLeaf(canvas, Offset(size.width * 0.12, size.height * 0.78), 24);
  }

  void _drawCloche(Canvas canvas, Offset center, double radius) {
    final clochePaint = Paint()
      ..color = dark
          ? AppColors.warmGold.withAlpha(22)
          : AppColors.warmGold.withAlpha(28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    // Dome (semi-circle)
    final rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawArc(rect, 3.1415, 3.1415, false, clochePaint);

    // Bottom plate line
    canvas.drawLine(
      Offset(center.dx - radius - 8, center.dy),
      Offset(center.dx + radius + 8, center.dy),
      clochePaint,
    );

    // Plate lip
    canvas.drawLine(
      Offset(center.dx - radius - 5, center.dy + 3),
      Offset(center.dx + radius + 5, center.dy + 3),
      clochePaint,
    );

    // Handle (small circle at the top)
    canvas.drawCircle(
        Offset(center.dx, center.dy - radius - 4), 4, clochePaint);
  }

  void _drawLeaf(Canvas canvas, Offset pos, double size) {
    final leafPaint = Paint()
      ..color = dark
          ? AppColors.sageGreen.withAlpha(24)
          : AppColors.oliveGreen.withAlpha(30)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final leafPath = Path();
    leafPath.moveTo(pos.dx, pos.dy);
    // Left side of the leaf
    leafPath.quadraticBezierTo(
        pos.dx + size * 0.6, pos.dy - size * 0.2, pos.dx + size, pos.dy - size);
    // Right side of the leaf
    leafPath.quadraticBezierTo(
        pos.dx + size * 0.2, pos.dy - size * 0.8, pos.dx, pos.dy);
    // Stem/vein
    leafPath.moveTo(pos.dx, pos.dy);
    leafPath.lineTo(pos.dx + size * 0.7, pos.dy - size * 0.7);

    canvas.drawPath(leafPath, leafPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// A premium, keyboard-safe scaffold with beautiful gradients and food line-art.
class PremiumAuthScaffold extends StatelessWidget {
  final Widget body;
  final Widget? bottomNavigationBar;
  final bool resizeToAvoidBottomInset;
  final bool dark;

  const PremiumAuthScaffold({
    super.key,
    required this.body,
    this.bottomNavigationBar,
    this.resizeToAvoidBottomInset = true,
    this.dark = false,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: dark ? AppColors.charcoal : AppColors.creamBackground,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Background Gradient
          Container(
            decoration: BoxDecoration(
              gradient: dark
                  ? const LinearGradient(
                      colors: [Color(0xFF19221B), Color(0xFF263128)],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    )
                  : AppColors.creamGradient,
            ),
          ),
          // Custom Painter for Organic Blobs and Line Art
          CustomPaint(
            painter: PremiumBackgroundPainter(dark: dark),
          ),
          // Content
          SafeArea(
            child: body,
          ),
        ],
      ),
      bottomNavigationBar: bottomNavigationBar,
    );
  }
}

/// Elegant, accessible Text Field with premium branding.
class PremiumTextField extends StatelessWidget {
  final String label;
  final String? hint;
  final TextEditingController? controller;
  final String? Function(String?)? validator;
  final TextInputType keyboardType;
  final TextInputAction textInputAction;
  final IconData? prefixIcon;
  final Widget? suffix;
  final void Function(String)? onChanged;
  final void Function(String)? onSubmitted;
  final FocusNode? focusNode;
  final bool dark;

  const PremiumTextField({
    super.key,
    required this.label,
    this.hint,
    this.controller,
    this.validator,
    this.keyboardType = TextInputType.text,
    this.textInputAction = TextInputAction.next,
    this.prefixIcon,
    this.suffix,
    this.onChanged,
    this.onSubmitted,
    this.focusNode,
    this.dark = false,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      onChanged: onChanged,
      onFieldSubmitted: onSubmitted,
      focusNode: focusNode,
      style: AppTypography.bodyMd.copyWith(
        color: dark ? AppColors.white : AppColors.charcoal,
      ),
      cursorColor: dark ? AppColors.warmGold : AppColors.oliveGreen,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        filled: true,
        fillColor: dark ? AppColors.white.withAlpha(15) : AppColors.warmIvory,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.lg,
        ),
        prefixIcon: prefixIcon != null
            ? Icon(
                prefixIcon,
                size: 20,
                color:
                    dark ? AppColors.white.withAlpha(165) : AppColors.mutedText,
              )
            : null,
        suffixIcon: suffix,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.input),
          borderSide: BorderSide(
            color: dark ? AppColors.white.withAlpha(28) : AppColors.softBorder,
            width: 1.2,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.input),
          borderSide: BorderSide(
            color: dark ? AppColors.white.withAlpha(28) : AppColors.softBorder,
            width: 1.2,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.input),
          borderSide: BorderSide(
            color: dark ? AppColors.warmGold : AppColors.oliveGreen,
            width: 1.6,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.input),
          borderSide: const BorderSide(color: AppColors.errorRed, width: 1.4),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.input),
          borderSide: const BorderSide(color: AppColors.errorRed, width: 1.6),
        ),
        labelStyle: AppTypography.bodyMd.copyWith(
          color: dark ? AppColors.white.withAlpha(140) : AppColors.mutedText,
        ),
        hintStyle: AppTypography.bodyMd.copyWith(
          color: dark
              ? AppColors.white.withAlpha(90)
              : AppColors.mutedText.withAlpha(150),
        ),
        errorStyle: AppTypography.bodySm.copyWith(
          color: AppColors.errorRed,
          fontWeight: FontWeight.w500,
        ),
        prefixIconColor:
            dark ? AppColors.white.withAlpha(165) : AppColors.mutedText,
        suffixIconColor:
            dark ? AppColors.white.withAlpha(165) : AppColors.mutedText,
      ),
    );
  }
}

/// Secure Password Text Field with togglable visibility.
class PremiumPasswordField extends StatefulWidget {
  final String label;
  final TextEditingController? controller;
  final String? Function(String?)? validator;
  final TextInputAction textInputAction;
  final void Function(String)? onSubmitted;
  final FocusNode? focusNode;
  final bool dark;

  const PremiumPasswordField({
    super.key,
    required this.label,
    this.controller,
    this.validator,
    this.textInputAction = TextInputAction.done,
    this.onSubmitted,
    this.focusNode,
    this.dark = false,
  });

  @override
  State<PremiumPasswordField> createState() => _PremiumPasswordFieldState();
}

class _PremiumPasswordFieldState extends State<PremiumPasswordField> {
  bool _obscured = true;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      validator: widget.validator,
      obscureText: _obscured,
      textInputAction: widget.textInputAction,
      onFieldSubmitted: widget.onSubmitted,
      focusNode: widget.focusNode,
      style: AppTypography.bodyMd.copyWith(
        color: widget.dark ? AppColors.white : AppColors.charcoal,
      ),
      cursorColor: widget.dark ? AppColors.warmGold : AppColors.oliveGreen,
      decoration: InputDecoration(
        labelText: widget.label,
        filled: true,
        fillColor:
            widget.dark ? AppColors.white.withAlpha(15) : AppColors.warmIvory,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.lg,
        ),
        prefixIcon: Icon(
          Icons.lock_outline_rounded,
          size: 20,
          color: widget.dark
              ? AppColors.white.withAlpha(165)
              : AppColors.mutedText,
        ),
        suffixIcon: IconButton(
          icon: Icon(
            _obscured
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
            size: 20,
            color: widget.dark
                ? AppColors.white.withAlpha(165)
                : AppColors.mutedText,
          ),
          onPressed: () => setState(() => _obscured = !_obscured),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.input),
          borderSide: BorderSide(
            color: widget.dark
                ? AppColors.white.withAlpha(28)
                : AppColors.softBorder,
            width: 1.2,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.input),
          borderSide: BorderSide(
            color: widget.dark
                ? AppColors.white.withAlpha(28)
                : AppColors.softBorder,
            width: 1.2,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.input),
          borderSide: BorderSide(
            color: widget.dark ? AppColors.warmGold : AppColors.oliveGreen,
            width: 1.6,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.input),
          borderSide: const BorderSide(color: AppColors.errorRed, width: 1.4),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.input),
          borderSide: const BorderSide(color: AppColors.errorRed, width: 1.6),
        ),
        labelStyle: AppTypography.bodyMd.copyWith(
          color: widget.dark
              ? AppColors.white.withAlpha(140)
              : AppColors.mutedText,
        ),
        errorStyle: AppTypography.bodySm.copyWith(
          color: AppColors.errorRed,
          fontWeight: FontWeight.w500,
        ),
        prefixIconColor:
            widget.dark ? AppColors.white.withAlpha(165) : AppColors.mutedText,
        suffixIconColor:
            widget.dark ? AppColors.white.withAlpha(165) : AppColors.mutedText,
      ),
    );
  }
}

/// Premium CTA button with custom scale-press animations and terracotta gradient.
class PremiumAuthButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;

  const PremiumAuthButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
  });

  @override
  State<PremiumAuthButton> createState() => _PremiumAuthButtonState();
}

class _PremiumAuthButtonState extends State<PremiumAuthButton> {
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null && !widget.isLoading;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.button);

    return AnimatedScale(
      scale: _pressed ? 0.975 : 1.0,
      duration: const Duration(milliseconds: 100),
      curve: Curves.easeOut,
      child: Container(
        width: double.infinity,
        height: 54,
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: _enabled
              ? const LinearGradient(
                  colors: [AppColors.burntTerracotta, AppColors.terracotta],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          color: _enabled ? null : AppColors.softBeige,
          boxShadow: _enabled
              ? [
                  BoxShadow(
                    color: AppColors.terracotta.withAlpha(60),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: _enabled ? widget.onPressed : null,
            onTapDown: _enabled ? (_) => setState(() => _pressed = true) : null,
            onTapUp: _enabled ? (_) => setState(() => _pressed = false) : null,
            onTapCancel:
                _enabled ? () => setState(() => _pressed = false) : null,
            borderRadius: radius,
            child: Center(
              child: widget.isLoading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: AppColors.white,
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          widget.label,
                          style: AppTypography.buttonText.copyWith(
                            color: _enabled
                                ? AppColors.white
                                : AppColors.mutedText,
                          ),
                        ),
                        if (widget.icon != null) ...[
                          const SizedBox(width: 8),
                          Icon(
                            widget.icon,
                            size: 18,
                            color: _enabled
                                ? AppColors.white
                                : AppColors.mutedText,
                          ),
                        ],
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Horizontal selector to switch between Client, Company, and Admin roles.
class RoleSelector extends StatelessWidget {
  final String activeRole;
  final ValueChanged<String> onRoleChanged;
  final bool dark;

  const RoleSelector({
    super.key,
    required this.activeRole,
    required this.onRoleChanged,
    this.dark = false,
  });

  @override
  Widget build(BuildContext context) {
    final roles = [
      ('client', 'Client', Icons.person_outline_rounded),
      ('company', 'Company', Icons.business_outlined),
      ('admin', 'Admin', Icons.shield_outlined),
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: dark
            ? AppColors.white.withAlpha(12)
            : AppColors.charcoal.withAlpha(15),
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        children: roles.map((role) {
          final isSelected = activeRole == role.$1;
          return Expanded(
            child: GestureDetector(
              onTap: () => onRoleChanged(role.$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.oliveGreen : Colors.transparent,
                  borderRadius: BorderRadius.circular(100),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: AppColors.oliveGreen.withAlpha(60),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      role.$3,
                      size: 15,
                      color: isSelected
                          ? AppColors.white
                          : (dark
                              ? AppColors.white.withAlpha(140)
                              : AppColors.mutedText),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      role.$2,
                      style: AppTypography.labelMd.copyWith(
                        color: isSelected
                            ? AppColors.white
                            : (dark
                                ? AppColors.white.withAlpha(200)
                                : AppColors.charcoal),
                        fontWeight:
                            isSelected ? FontWeight.w600 : FontWeight.w500,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
