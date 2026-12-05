import 'package:flutter/material.dart';

const Color kBrand = Color(0xFFFF781F);
const Color kBg = Color(0xFFF6F3EF);
const Color kIncome = Color(0xFF2E9E5B);
const Color kExpense = Color(0xFFE5484D);
const Color kTransfer = Color(0xFF3B82F6);
const Color kInk = Color(0xFF2B2B2B);
const Color kMuted = Color(0xFF8A8A8A);

BoxDecoration cardDecoration() {
  return BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(20),
    boxShadow: const [
      BoxShadow(color: Color(0x14000000), blurRadius: 12, offset: Offset(0, 4)),
    ],
  );
}
