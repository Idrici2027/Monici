import 'package:flutter/material.dart';

const Color kSky = Color(0xFF2196F3);
const Color kBrand = Color(0xFF2196F3);
const Color kBg = Color(0xFFF2F7FD);
const Color kIncome = Color(0xFF2E9E5B);
const Color kExpense = Color(0xFFE5484D);
const Color kTransfer = Color(0xFF3B82F6);
const Color kInk = Color(0xFF1A1A1A);
const Color kMuted = Color(0xFF6B7280);

/// تدرج الخلفية: أزرق سماوي في الأعلى ← أبيض في الأسفل.
const LinearGradient kBackgroundGradient = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [kSky, Colors.white],
  stops: [0.0, 0.85],
);

/// معامل التصغير المتجاوب مع ارتفاع الشاشة (دائماً أقل من 1).
double uiScale(BuildContext context) {
  final h = MediaQuery.sizeOf(context).height;
  return (h / 820).clamp(0.74, 0.88).toDouble();
}

BoxDecoration cardDecoration() {
  return BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(20),
    boxShadow: const [
      BoxShadow(color: Color(0x14000000), blurRadius: 12, offset: Offset(0, 4)),
    ],
  );
}
