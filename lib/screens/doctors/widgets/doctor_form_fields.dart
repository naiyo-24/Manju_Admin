import 'package:flutter/material.dart';
import '../../../themes/app_theme.dart';

class DoctorNeumorphicTextField extends StatelessWidget {
  final String hint;
  final IconData icon;
  final int maxLines;
  final TextEditingController? controller;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final Widget? suffixIcon;
  final ValueChanged<String>? onSubmitted;

  const DoctorNeumorphicTextField({
    super.key,
    required this.hint,
    required this.icon,
    this.maxLines = 1,
    this.controller,
    this.keyboardType,
    this.validator,
    this.suffixIcon,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    final isMultiline = maxLines > 1;
    final iconWidget = Icon(
      icon,
      color: AppTheme.primaryGreen.withValues(alpha: 0.8),
      size: 22,
    );

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: AppTheme.shadowInsetDark,
            offset: Offset(3, 3),
            blurRadius: 6,
            spreadRadius: -2,
          ),
          BoxShadow(
            color: Colors.white,
            offset: Offset(-3, -3),
            blurRadius: 6,
            spreadRadius: 1,
          ),
        ],
      ),
      child: isMultiline
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 16, top: 16, right: 12),
                  child: iconWidget,
                ),
                Expanded(
                  child: TextFormField(
                    controller: controller,
                    maxLines: maxLines,
                    keyboardType: keyboardType,
                    validator: validator,
                    onFieldSubmitted: onSubmitted,
                    style: const TextStyle(
                      fontWeight: FontWeight.w500,
                      color: AppTheme.textPrimary,
                    ),
                    decoration: InputDecoration(
                      suffixIcon: suffixIcon,
                      hintText: hint,
                      hintStyle: TextStyle(
                        color: AppTheme.textSecondary.withValues(alpha: 0.6),
                        fontWeight: FontWeight.normal,
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.fromLTRB(0, 16, 16, 16),
                    ),
                  ),
                ),
              ],
            )
          : TextFormField(
              controller: controller,
              maxLines: maxLines,
              keyboardType: keyboardType,
              validator: validator,
              onFieldSubmitted: onSubmitted,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                color: AppTheme.textPrimary,
              ),
              decoration: InputDecoration(
                prefixIcon: Padding(
                  padding: const EdgeInsets.only(left: 16, right: 12),
                  child: iconWidget,
                ),
                prefixIconConstraints: const BoxConstraints(minWidth: 48),
                suffixIcon: suffixIcon,
                hintText: hint,
                hintStyle: TextStyle(
                  color: AppTheme.textSecondary.withValues(alpha: 0.6),
                  fontWeight: FontWeight.normal,
                ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.only(
                  left: 0,
                  right: 16,
                  top: 20,
                  bottom: 20,
                ),
              ),
            ),
    );
  }
}
