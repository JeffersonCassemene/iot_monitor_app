library;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// ============================================================================
/// TEMA DO APP - DESIGN SYSTEM COMPLETO
/// ============================================================================
/// Design moderno, dark theme, com cores vibrantes e responsivo

class AppTheme {
  // ============================= CORES BASE =============================
  
  // Cores primárias
  static const Color primaryColor = Color(0xFF6366F1);      // Indigo vibrante
  static const Color secondaryColor = Color(0xFF8B5CF6);    // Purple
  static const Color accentColor = Color(0xFF06B6D4);       // Cyan
  
  // Background
  static const Color backgroundColor = Color(0xFF0F172A);   // Dark blue
  static const Color surfaceColor = Color(0xFF1E293B);      // Lighter dark
  static const Color cardColor = Color(0xFF1E293B);
  
  // Texto
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color textTertiary = Color(0xFF64748B);
  
  // ============================= CORES DE ALERTA =============================
  
  // Nível 0 - Normal
  static const Color normalColor = Color(0xFF10B981);       // Verde success
  static const Color normalLight = Color(0xFF34D399);
  static const Color normalDark = Color(0xFF059669);
  
  // Nível 1 - Alerta Moderado
  static const Color moderateColor = Color(0xFFF59E0B);     // Amarelo warning
  static const Color moderateLight = Color(0xFFFBBF24);
  static const Color moderateDark = Color(0xFFD97706);
  
  // Nível 2 - Alerta Grave
  static const Color severeColor = Color(0xFFEF4444);       // Vermelho danger
  static const Color severeLight = Color(0xFFF87171);
  static const Color severeDark = Color(0xFFDC2626);
  
  // Nível 3 - Emergência
  static const Color emergencyColor = Color(0xFFDC2626);    // Vermelho intenso
  static const Color emergencyLight = Color(0xFFEF4444);
  static const Color emergencyDark = Color(0xFFB91C1C);
  
  // ============================= GRADIENTES =============================
  
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  
  static const LinearGradient normalGradient = LinearGradient(
    colors: [Color(0xFF10B981), Color(0xFF059669)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  
  static const LinearGradient moderateGradient = LinearGradient(
    colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  
  static const LinearGradient severeGradient = LinearGradient(
    colors: [Color(0xFFEF4444), Color(0xFFDC2626)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  
  static const LinearGradient emergencyGradient = LinearGradient(
    colors: [Color(0xFFDC2626), Color(0xFFB91C1C)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  
  // ============================= ESPAÇAMENTOS =============================
  
  static const double paddingXS = 4.0;
  static const double paddingS = 8.0;
  static const double paddingM = 16.0;
  static const double paddingL = 24.0;
  static const double paddingXL = 32.0;
  
  // ============================= BORDER RADIUS =============================
  
  static const double radiusS = 8.0;
  static const double radiusM = 12.0;
  static const double radiusL = 16.0;
  static const double radiusXL = 24.0;
  static const double radiusRound = 999.0;
  
  // ============================= SOMBRAS =============================
  
  static List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.1),
      blurRadius: 10,
      offset: const Offset(0, 4),
    ),
  ];
  
  static List<BoxShadow> elevatedShadow = [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.2),
      blurRadius: 20,
      offset: const Offset(0, 8),
    ),
  ];
  
  // ============================= TEMA MATERIAL =============================
  
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      
      // Esquema de cores
      colorScheme: const ColorScheme.dark(
        primary: primaryColor,
        secondary: secondaryColor,
        surface: surfaceColor,
        error: severeColor,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: textPrimary,
        onError: Colors.white,
      ),
      
      // Scaffold
      scaffoldBackgroundColor: backgroundColor,
      
      // AppBar
      appBarTheme: AppBarTheme(
        backgroundColor: surfaceColor,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.poppins(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: textPrimary,
        ),
        iconTheme: const IconThemeData(color: textPrimary),
      ),
      
      // Cards
      cardTheme: CardThemeData(
        color: cardColor,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusM),
        ),
      ),
      
      // Botões
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(
            horizontal: paddingL,
            vertical: paddingM,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusM),
          ),
          textStyle: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryColor,
          side: const BorderSide(color: primaryColor, width: 2),
          padding: const EdgeInsets.symmetric(
            horizontal: paddingL,
            vertical: paddingM,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusM),
          ),
          textStyle: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primaryColor,
          textStyle: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      
      // Input Fields
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusM),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusM),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusM),
          borderSide: const BorderSide(color: primaryColor, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusM),
          borderSide: const BorderSide(color: severeColor, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: paddingL,
          vertical: paddingM,
        ),
        hintStyle: GoogleFonts.poppins(
          color: textTertiary,
          fontSize: 14,
        ),
        labelStyle: GoogleFonts.poppins(
          color: textSecondary,
          fontSize: 14,
        ),
      ),
      
      // Tipografia
      textTheme: GoogleFonts.poppinsTextTheme(
        const TextTheme(
          // Headings
          displayLarge: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.bold,
            color: textPrimary,
          ),
          displayMedium: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: textPrimary,
          ),
          displaySmall: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: textPrimary,
          ),
          
          // Titles
          titleLarge: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: textPrimary,
          ),
          titleMedium: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: textPrimary,
          ),
          titleSmall: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: textPrimary,
          ),
          
          // Body
          bodyLarge: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.normal,
            color: textPrimary,
          ),
          bodyMedium: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.normal,
            color: textSecondary,
          ),
          bodySmall: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.normal,
            color: textTertiary,
          ),
          
          // Labels
          labelLarge: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: textPrimary,
          ),
          labelMedium: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: textSecondary,
          ),
          labelSmall: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: textTertiary,
          ),
        ),
      ),
      
      // Divider
      dividerTheme: const DividerThemeData(
        color: Color(0xFF334155),
        thickness: 1,
        space: 1,
      ),
      
      // Icon
      iconTheme: const IconThemeData(
        color: textSecondary,
        size: 24,
      ),
    );
  }
  
  // ============================= HELPERS =============================
  
  /// Retorna cor baseada no nível de alerta
  static Color getAlertColor(int level) {
    switch (level) {
      case 0:
        return normalColor;
      case 1:
        return moderateColor;
      case 2:
        return severeColor;
      case 3:
        return emergencyColor;
      default:
        return normalColor;
    }
  }
  
  /// Retorna gradiente baseado no nível de alerta
  static LinearGradient getAlertGradient(int level) {
    switch (level) {
      case 0:
        return normalGradient;
      case 1:
        return moderateGradient;
      case 2:
        return severeGradient;
      case 3:
        return emergencyGradient;
      default:
        return normalGradient;
    }
  }
  
  /// Retorna texto do status baseado no nível
  static String getAlertText(int level) {
    switch (level) {
      case 0:
        return 'NORMAL';
      case 1:
        return 'ALERTA MODERADO';
      case 2:
        return 'ALERTA GRAVE';
      case 3:
        return 'EMERGÊNCIA';
      default:
        return 'DESCONHECIDO';
    }
  }
  
  /// Retorna ícone baseado no nível
  static IconData getAlertIcon(int level) {
    switch (level) {
      case 0:
        return Icons.check_circle;
      case 1:
        return Icons.warning_amber_rounded;
      case 2:
        return Icons.error;
      case 3:
        return Icons.emergency;
      default:
        return Icons.help;
    }
  }
}

/// ============================================================================
/// EXTENSÕES PARA RESPONSIVIDADE
/// ============================================================================

extension ResponsiveExtension on BuildContext {
  /// Largura da tela
  double get screenWidth => MediaQuery.of(this).size.width;
  
  /// Altura da tela
  double get screenHeight => MediaQuery.of(this).size.height;
  
  /// É mobile? (< 600px)
  bool get isMobile => screenWidth < 600;
  
  /// É tablet? (600px - 1024px)
  bool get isTablet => screenWidth >= 600 && screenWidth < 1024;
  
  /// É desktop? (>= 1024px)
  bool get isDesktop => screenWidth >= 1024;
  
  /// Padding horizontal responsivo
  double get horizontalPadding {
    if (isMobile) return AppTheme.paddingM;
    if (isTablet) return AppTheme.paddingL;
    return AppTheme.paddingXL;
  }
  
  /// Espaçamento entre cards
  double get cardSpacing {
    if (isMobile) return AppTheme.paddingM;
    return AppTheme.paddingL;
  }
}


