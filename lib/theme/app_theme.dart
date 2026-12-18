import 'package:flutter/material.dart';

/// Cores e formas do app num lugar so.
class AppTheme {
  AppTheme._();

  static const Color azul = Color(0xFF1D4ED8);
  static const Color fundo = Color(0xFFF7F7F8);
  static const Color borda = Color(0xFFE2E4E9);
  static const Color texto = Color(0xFF16181D);
  static const Color textoSuave = Color(0xFF626976);

  static const Color sucesso = Color(0xFF166534);
  static const Color alerta = Color(0xFF9A5B00);
  static const Color erro = Color(0xFFB42318);

  static ThemeData get claro {
    final esquema = ColorScheme.fromSeed(seedColor: azul)
        .copyWith(primary: azul, surface: Colors.white);
    final raio = BorderRadius.circular(10);

    OutlineInputBorder borderCampo(Color cor, [double largura = 1]) =>
        OutlineInputBorder(
          borderRadius: raio,
          borderSide: BorderSide(color: cor, width: largura),
        );

    return ThemeData(
      useMaterial3: true,
      colorScheme: esquema,
      scaffoldBackgroundColor: fundo,
      appBarTheme: const AppBarTheme(
        backgroundColor: fundo,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: texto,
        titleTextStyle: TextStyle(
          color: texto,
          fontSize: 19,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: borda),
        ),
      ),
      dividerTheme: const DividerThemeData(color: borda, space: 1, thickness: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: borderCampo(borda),
        enabledBorder: borderCampo(borda),
        focusedBorder: borderCampo(azul, 1.6),
        errorBorder: borderCampo(erro),
        focusedErrorBorder: borderCampo(erro, 1.6),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: raio),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          elevation: 0,
          backgroundColor: azul,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: raio),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 46),
          foregroundColor: texto,
          side: const BorderSide(color: borda),
          shape: RoundedRectangleBorder(borderRadius: raio),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
