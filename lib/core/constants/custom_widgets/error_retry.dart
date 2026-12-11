import 'package:flutter/material.dart';
import 'package:ulin/core/constants/colors_theme.dart';
import 'package:ulin/core/constants/custom_widgets/text_custom.dart';

class ErrorRetry extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const ErrorRetry({super.key, required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextCustom(
            message,
            fontSize: 13,
            textAlign: TextAlign.center,
            color: WarnaApp.wrBlack.withValues(alpha: 0.6),
          ),
          SizedBox(height: 10),
          GestureDetector(
            onTap: onRetry,
            child: TextCustom(
              "Try again",
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: WarnaApp.wrBlue,
            ),
          ),
        ],
      ),
    );
  }
}
