import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class BloodTypeBadge extends StatelessWidget {
  final String bloodType;
  final double size;
  final bool highlighted;

  const BloodTypeBadge({
    super.key,
    required this.bloodType,
    this.size = 48,
    this.highlighted = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: highlighted ? AppTheme.primaryRed : const Color(0xFFFFEBEE),
        shape: BoxShape.circle,
        border: Border.all(
          color: AppTheme.primaryRed,
          width: 1.5,
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        bloodType,
        textDirection: TextDirection.ltr,
        style: TextStyle(
          color: highlighted ? Colors.white : AppTheme.primaryRed,
          fontWeight: FontWeight.bold,
          fontSize: size * 0.34,
        ),
      ),
    );
  }
}
