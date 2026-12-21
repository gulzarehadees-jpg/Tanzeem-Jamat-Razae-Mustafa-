import 'package:flutter/material.dart';

const Color brandGreen = Color(0xFF176B45);
const Color brandGold = Color(0xFFD6B15E);

ThemeData buildTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: brandGreen),
    scaffoldBackgroundColor: const Color(0xFFF6F7F5),
    appBarTheme: const AppBarTheme(
      backgroundColor: brandGreen,
      foregroundColor: Colors.white,
      centerTitle: false,
    ),
    navigationBarTheme: const NavigationBarThemeData(
      indicatorColor: Color(0xFFCFE8D9),
    ),
  );
}

/// Small green circle with a gold icon, used in lists and cards.
class BrandAvatar extends StatelessWidget {
  const BrandAvatar({super.key, required this.icon, this.radius = 20});

  final IconData icon;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: brandGreen,
      child: Icon(icon, color: brandGold),
    );
  }
}
