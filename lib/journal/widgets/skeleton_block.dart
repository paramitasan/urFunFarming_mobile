// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Figma: Mobile / Skeleton block. A grey shape with a lighter band near
/// the left, standing in for text or a photo while data loads.
class SkeletonBlock extends StatelessWidget {
  const SkeletonBlock({
    super.key,
    this.width = double.infinity,
    required this.height,
    required this.radius,
  });

  /// Fills the width when left out.
  final double width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: const LinearGradient(
          colors: [Color(0xFFDBE7D2), Color(0xFFEEF5E8), Color(0xFFDBE7D2)],
          stops: [0, 0.1, 0.4],
        ),
      ),
    );
  }
}
