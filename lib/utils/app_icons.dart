import 'package:flutter/material.dart';

/// أيقونات ثابتة (const) حتى يعمل tree-shaking في بناء release.
const Map<String, IconData> kIconMap = {
  'food': Icons.restaurant,
  'veg': Icons.eco,
  'transport': Icons.directions_bus,
  'home': Icons.home,
  'utilities': Icons.bolt,
  'health': Icons.local_hospital,
  'clothes': Icons.checkroom,
  'education': Icons.school,
  'telecom': Icons.wifi,
  'fun': Icons.movie,
  'shopping': Icons.shopping_bag,
  'other': Icons.category,
  'salary': Icons.payments,
  'freelance': Icons.laptop_mac,
  'trade': Icons.store,
  'gift': Icons.card_giftcard,
  'extra': Icons.add_card,
  'savings': Icons.savings,
  'coffee': Icons.coffee,
  'pets': Icons.pets,
  'fitness': Icons.fitness_center,
  'travel': Icons.flight,
  'car': Icons.car_repair,
  'kids': Icons.child_care,
};

IconData iconFor(String key) => kIconMap[key] ?? Icons.category;

const Map<String, String> kAccountKinds = {
  'cash': 'نقدي',
  'bank': 'بنكي',
  'wallet': 'محفظة إلكترونية',
};

IconData accountIcon(String kind) {
  switch (kind) {
    case 'bank':
      return Icons.account_balance;
    case 'wallet':
      return Icons.account_balance_wallet;
    default:
      return Icons.payments;
  }
}

const List<int> kPalette = [
  0xFFFF8A3D, 0xFF4CAF50, 0xFF3B82F6, 0xFF9C6ADE,
  0xFFE5484D, 0xFF14B8A6, 0xFFEAB308, 0xFFEC4899,
  0xFF8D6E63, 0xFF607D8B, 0xFF84CC16, 0xFF0EA5E9,
];
