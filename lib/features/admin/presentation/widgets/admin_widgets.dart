import 'package:material_ui/material_ui.dart';
import 'package:ulin/core/constants/colors_theme.dart';
import 'package:ulin/core/constants/custom_widgets/error_text.dart';
import 'package:ulin/core/constants/custom_widgets/text_custom.dart';

class AdminCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const AdminCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: WarnaApp.wrWhite,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: WarnaApp.wrGreen3.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

class AdminSectionTitle extends StatelessWidget {
  final String text;
  final IconData? icon;

  const AdminSectionTitle(this.text, {super.key, this.icon});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (icon != null) ...[
          Icon(icon, size: 18, color: WarnaApp.wrGreen3),
          const SizedBox(width: 8),
        ],
        TextCustom(text, fontSize: 16, fontWeight: FontWeight.w600),
      ],
    );
  }
}

class AdminTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final IconData? icon;
  final Widget? suffix;
  final int maxLines;
  final TextInputType keyboardType;
  final TextInputAction? textInputAction;
  final String? errorText;
  final ValueChanged<String>? onSubmitted;

  const AdminTextField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.icon,
    this.suffix,
    this.maxLines = 1,
    this.keyboardType = TextInputType.text,
    this.textInputAction,
    this.errorText,
    this.onSubmitted,
  });

  OutlineInputBorder _border(double alpha, double width) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(
        color: WarnaApp.wrGreen3.withValues(alpha: alpha),
        width: width,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextCustom(
          label,
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: WarnaApp.wrGreen3,
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          onSubmitted: onSubmitted,
          style: const TextStyle(fontSize: 14),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              fontSize: 13,
              color: WarnaApp.wrBlack.withValues(alpha: 0.3),
            ),
            prefixIcon: icon == null
                ? null
                : Icon(icon, size: 20, color: WarnaApp.wrGreen3),
            suffixIcon: suffix,
            filled: true,
            fillColor: WarnaApp.wrWhite,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            border: _border(0.3, 1),
            enabledBorder: _border(0.3, 1),
            focusedBorder: _border(1, 1.5),
          ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: 4),
          ErrorText(errorText!),
        ],
      ],
    );
  }
}

class AdminButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool isLoading;
  final IconData? icon;
  final bool outlined;
  final double? width;
  final double height;

  const AdminButton({
    super.key,
    required this.label,
    required this.onTap,
    this.isLoading = false,
    this.icon,
    this.outlined = false,
    this.width,
    this.height = 52,
  });

  @override
  Widget build(BuildContext context) {
    final foreground = outlined ? WarnaApp.wrGreen3 : WarnaApp.wrWhite;

    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: Container(
        width: width ?? double.infinity,
        height: height,
        decoration: BoxDecoration(
          color: outlined ? WarnaApp.wrWhite : WarnaApp.wrGreen3,
          borderRadius: BorderRadius.circular(16),
          border: outlined ? Border.all(color: WarnaApp.wrGreen3) : null,
        ),
        child: Center(
          child: isLoading
              ? SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: foreground,
                  ),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 18, color: foreground),
                      const SizedBox(width: 8),
                    ],
                    TextCustom(
                      label,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: foreground,
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
