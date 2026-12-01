import 'package:flutter/widgets.dart';

/// Whiskword colours: a warm bakery counter with tomato and basil accents.
abstract final class KitchenPalette {
  static const cream = Color(0xFFFFF4E0);
  static const flour = Color(0xFFFFFBF3);
  static const butter = Color(0xFFF6C453);
  static const tomato = Color(0xFFE2553B);
  static const basil = Color(0xFF3F8F5A);
  static const cocoa = Color(0xFF4A2C21);
  static const cinnamon = Color(0xFF8B5A3C);
  static const copper = Color(0xFFC9733A);
  static const steel = Color(0xFF7D8B99);
  static const steelLight = Color(0xFFC9D3DC);
  static const tileFace = Color(0xFFFFE7B8);
  static const shadow = Color(0x334A2C21);
  static const veil = Color(0xB34A2C21);
}

abstract final class KitchenType {
  static const body = TextStyle(
    fontSize: 16,
    color: KitchenPalette.cocoa,
    height: 1.25,
    decoration: TextDecoration.none,
    fontWeight: FontWeight.w500,
  );
  static TextStyle get title => body.copyWith(
    fontSize: 44,
    fontWeight: FontWeight.w900,
    letterSpacing: 1.5,
  );
  static TextStyle get heading =>
      body.copyWith(fontSize: 26, fontWeight: FontWeight.w800);
  static TextStyle get label =>
      body.copyWith(fontSize: 18, fontWeight: FontWeight.w700);
  static TextStyle get small => body.copyWith(fontSize: 14);
}
