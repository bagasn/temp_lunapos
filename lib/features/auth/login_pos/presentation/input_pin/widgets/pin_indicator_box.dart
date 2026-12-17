import 'package:flutter/material.dart';

class PinIndicatorBox extends StatelessWidget {
  final bool isFilled;
  final double size;

  const PinIndicatorBox({super.key, required this.isFilled, this.size = 72});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: Colors.white.withValues(alpha: 0.10),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.3),
          width: 1.5,
        ),
      ),
      alignment: Alignment.center,
      child: isFilled
          ? Icon(Icons.circle, color: Colors.white, size: size * 0.34)
          : null,
    );
  }
}
