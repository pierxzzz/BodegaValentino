import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

const brandRed = Color(0xffb42318);
const brandDark = Color(0xff7f1d1d);
const brandGold = Color(0xffe7b15b);
const brandGreen = Color(0xff28724f);
const brandAmber = Color(0xffb26b00);
const brandBlue = Color(0xff2f5fa7);
const yapePurple = Color(0xff790699);
const yapeDeep = Color(0xff4d0466);
const yapeTeal = Color(0xff13c8b0);
const cream = Color(0xfff7f3ee);
const sidebar = Color(0xff2a0f14);

// Semáforo de stock
const stockGreen = Color(0xff1f9d55);
const stockYellow = Color(0xffd99a00);
const stockOrange = Color(0xffec6a12);
const stockRed = Color(0xffd62828);

/// Imagen de fondo del login (puedes cambiarla por otra URL o un asset).
const loginImageUrl =
    'https://images.unsplash.com/photo-1604719312566-8912e9227c6a?auto=format&fit=crop&w=1600&q=70';

class CatStyle {
  const CatStyle(this.color, this.icon);
  final Color color;
  final IconData icon;
}

const catStyles = <String, CatStyle>{
  'Bebidas': CatStyle(Color(0xffffb703), Icons.local_drink),
  'Abarrotes': CatStyle(Color(0xffc8a96b), Icons.rice_bowl),
  'Licores': CatStyle(Color(0xff8e3b46), Icons.sports_bar),
  'Snacks': CatStyle(Color(0xffff7b29), Icons.fastfood),
  'Helados': CatStyle(Color(0xffe968a8), Icons.icecream),
  'Lácteos': CatStyle(Color(0xff4aa3df), Icons.egg_alt),
  'Limpieza': CatStyle(Color(0xff2bb3a3), Icons.cleaning_services),
  'Cuidado personal': CatStyle(Color(0xff395c9d), Icons.spa),
  'Mascotas': CatStyle(Color(0xff8d5a3b), Icons.pets),
  'Panadería': CatStyle(Color(0xffd08a3c), Icons.bakery_dining),
  'Golosinas': CatStyle(Color(0xffd63384), Icons.cake),
  'Frutas y verduras': CatStyle(Color(0xff4c9a2a), Icons.eco),
  'Carnes y embutidos': CatStyle(Color(0xffc0392b), Icons.kebab_dining),
  'Útiles y papelería': CatStyle(Color(0xff3f51b5), Icons.edit_note),
  'Hogar y cocina': CatStyle(Color(0xff00897b), Icons.home_outlined),
  'Otros': CatStyle(Color(0xff6b7280), Icons.category),
};

final categories = catStyles.keys.toList();
CatStyle catStyle(String c) => catStyles[c] ?? catStyles['Otros']!;

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: brandRed, brightness: Brightness.light);
  final base = ThemeData(colorScheme: scheme, useMaterial3: true, scaffoldBackgroundColor: cream);
  final text = GoogleFonts.interTextTheme(base.textTheme);
  final headline = GoogleFonts.poppins;
  return base.copyWith(
    textTheme: text.copyWith(
      headlineMedium: headline(textStyle: text.headlineMedium, fontWeight: FontWeight.w800),
      headlineSmall: headline(textStyle: text.headlineSmall, fontWeight: FontWeight.w800),
      titleLarge: headline(textStyle: text.titleLarge, fontWeight: FontWeight.w700),
      titleMedium: headline(textStyle: text.titleMedium, fontWeight: FontWeight.w600),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 1,
      titleTextStyle: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.w800, color: brandRed),
      iconTheme: const IconThemeData(color: brandRed),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Color(0xffece5dc))),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xfffbf8f4),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xffe4dbd0))),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xffe4dbd0))),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: brandRed, width: 1.6)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: brandRed,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: brandRed.withValues(alpha: .14),
      labelTextStyle: WidgetStatePropertyAll(GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600)),
    ),
    dialogTheme: DialogThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24))),
  );
}
