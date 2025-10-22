import 'package:flutter/material.dart';

class OceanOpsTheme {
  static ThemeData get theme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: Colors.indigo,   // 🌊 OceanOps primary color
        brightness: Brightness.light,
      ),
      fontFamily: 'Roboto',

      // ✅ AppBar
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        elevation: 2,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),

      // ✅ Buttons
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: Colors.indigo,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: Colors.indigo,
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),

      // ✅ Floating Action Button
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),

      // ✅ Input fields
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        filled: true,
        fillColor: Colors.grey.shade50,
        labelStyle: const TextStyle(color: Colors.indigo),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.indigo, width: 2),
        ),
      ),

      // ✅ ListTiles
      listTileTheme: const ListTileThemeData(
        iconColor: Colors.indigo,
        textColor: Colors.black87,
        titleTextStyle: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        subtitleTextStyle: TextStyle(fontSize: 14, color: Colors.black54),
      ),

      // ✅ Divider
      dividerTheme: const DividerThemeData(
        color: Colors.black26,
        thickness: 1,
      ),
    );
  }
}
