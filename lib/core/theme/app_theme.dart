import 'package:flutter/material.dart';

@immutable
class ProxViewThemeColors extends ThemeExtension<ProxViewThemeColors> {
  final bool isDark;
  final Color bgMain;
  final Color bgCard;
  final Color bgSurface;
  final Color borderColor;
  final Color inputFocusBorder;
  final Color textMain;
  final Color textSecondary;
  final Color textMuted;
  final Color textHint;
  final Color gridLineColor;

  const ProxViewThemeColors({
    required this.isDark,
    required this.bgMain,
    required this.bgCard,
    required this.bgSurface,
    required this.borderColor,
    required this.inputFocusBorder,
    required this.textMain,
    required this.textSecondary,
    required this.textMuted,
    required this.textHint,
    required this.gridLineColor,
  });

  static final ProxViewThemeColors light = ProxViewThemeColors(
    isDark: false,
    bgMain: AppTheme.lightBg,
    bgCard: AppTheme.lightCard,
    bgSurface: AppTheme.lightSurface,
    borderColor: AppTheme.lightBorder,
    inputFocusBorder: AppTheme.lightInputFocusBorder,
    textMain: AppTheme.lightText,
    textSecondary: AppTheme.lightTextSecondary,
    textMuted: AppTheme.lightTextMuted,
    textHint: AppTheme.lightTextHint,
    gridLineColor: Colors.black.withValues(alpha: 0.05),
  );

  static final ProxViewThemeColors dark = ProxViewThemeColors(
    isDark: true,
    bgMain: AppTheme.background,
    bgCard: AppTheme.cardBackground,
    bgSurface: AppTheme.surfaceBackground,
    borderColor: AppTheme.borderSubtle,
    inputFocusBorder: AppTheme.darkInputFocusBorder,
    textMain: AppTheme.darkTextMain,
    textSecondary: AppTheme.darkTextSecondary,
    textMuted: AppTheme.darkTextMuted,
    textHint: AppTheme.darkTextHint,
    gridLineColor: Colors.white.withValues(alpha: 0.07),
  );

  @override
  ProxViewThemeColors copyWith({
    bool? isDark,
    Color? bgMain,
    Color? bgCard,
    Color? bgSurface,
    Color? borderColor,
    Color? inputFocusBorder,
    Color? textMain,
    Color? textSecondary,
    Color? textMuted,
    Color? textHint,
    Color? gridLineColor,
  }) {
    return ProxViewThemeColors(
      isDark: isDark ?? this.isDark,
      bgMain: bgMain ?? this.bgMain,
      bgCard: bgCard ?? this.bgCard,
      bgSurface: bgSurface ?? this.bgSurface,
      borderColor: borderColor ?? this.borderColor,
      inputFocusBorder: inputFocusBorder ?? this.inputFocusBorder,
      textMain: textMain ?? this.textMain,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      textHint: textHint ?? this.textHint,
      gridLineColor: gridLineColor ?? this.gridLineColor,
    );
  }

  @override
  ProxViewThemeColors lerp(ThemeExtension<ProxViewThemeColors>? other, double t) {
    if (other is! ProxViewThemeColors) return this;
    return ProxViewThemeColors(
      isDark: t < 0.5 ? isDark : other.isDark,
      bgMain: Color.lerp(bgMain, other.bgMain, t) ?? bgMain,
      bgCard: Color.lerp(bgCard, other.bgCard, t) ?? bgCard,
      bgSurface: Color.lerp(bgSurface, other.bgSurface, t) ?? bgSurface,
      borderColor: Color.lerp(borderColor, other.borderColor, t) ?? borderColor,
      inputFocusBorder:
          Color.lerp(inputFocusBorder, other.inputFocusBorder, t) ??
              inputFocusBorder,
      textMain: Color.lerp(textMain, other.textMain, t) ?? textMain,
      textSecondary:
          Color.lerp(textSecondary, other.textSecondary, t) ?? textSecondary,
      textMuted: Color.lerp(textMuted, other.textMuted, t) ?? textMuted,
      textHint: Color.lerp(textHint, other.textHint, t) ?? textHint,
      gridLineColor:
          Color.lerp(gridLineColor, other.gridLineColor, t) ?? gridLineColor,
    );
  }
}

class AppTheme {
  static bool isDark = false;

  static ProxViewThemeColors of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<ProxViewThemeColors>() ??
        (theme.brightness == Brightness.dark
            ? ProxViewThemeColors.dark
            : ProxViewThemeColors.light);
  }

  static const Color background = Color(0xFF0B0F19);
  static const Color cardBackground = Color(0xFF111827);
  static const Color surfaceBackground = Color(0xFF1E293B);
  static const Color elevatedBackground = Color(0xFF26334D);
  static const Color borderSubtle = Color(0xFF26334D);
  static const Color borderHighlight = Color(0xFF334155);
  static const Color darkInputFocusBorder = Color(0xFF475569);
  static const Color darkTextMain = Color(0xFFF8FAFC);
  static const Color darkTextSecondary = Color(0xFFCBD5E1);
  static const Color darkTextMuted = Color(0xFF94A3B8);
  static const Color darkTextHint = Color(0xFF64748B);

  static const Color lightBg = Color(0xFFF8F9FA);
  static const Color lightCard = Colors.white;
  static const Color lightSurface = Color(0xFFF1F5F9);
  static const Color lightBorder = Color(0xFFE2E8F0);
  static const Color lightInputFocusBorder = Color(0xFFCBD5E1);
  static const Color lightText = Color(0xFF0F172A);
  static const Color lightTextSecondary = Color(0xFF475569);
  static const Color lightTextMuted = Color(0xFF64748B);
  static const Color lightTextHint = Color(0xFF94A3B8);

  static Color get bgMain => isDark ? background : lightBg;
  static Color get bgCard => isDark ? cardBackground : lightCard;
  static Color get bgSurface => isDark ? surfaceBackground : lightSurface;
  static Color get borderColor => isDark ? borderSubtle : lightBorder;
  static Color get inputFocusBorder =>
      isDark ? darkInputFocusBorder : lightInputFocusBorder;
  static Color get textMain => isDark ? darkTextMain : lightText;
  static Color get textSecondary => isDark ? darkTextSecondary : lightTextSecondary;
  static Color get textMuted => isDark ? darkTextMuted : lightTextMuted;
  static Color get textHint => isDark ? darkTextHint : lightTextHint;
  static Color get gridLineColor => isDark
      ? Colors.white.withValues(alpha: 0.07)
      : Colors.black.withValues(alpha: 0.05);

  static const Color statusTeal = Color(0xFF10B981);
  static const Color statusWarning = Color(0xFFFBBF24);
  static const Color statusCritical = Color(0xFFFB923C);
  static const Color statusDown = Color(0xFFF43F5E);
  static const Color statusRecovered = Color(0xFF38BDF8);

  static ThemeData get lightTheme {
    return ThemeData(
      brightness: Brightness.light,
      scaffoldBackgroundColor: lightBg,
      primaryColor: statusTeal,
      cardColor: lightCard,
      colorScheme: const ColorScheme.light(
        primary: statusTeal,
        secondary: statusTeal,
        surface: lightCard,
        error: statusDown,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: lightBg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        toolbarHeight: 64,
        iconTheme: IconThemeData(color: lightText),
        titleTextStyle: TextStyle(
              fontWeight: FontWeight.w900,
          letterSpacing: -0.5,
          fontSize: 19,
          color: lightText,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: lightCard,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: lightBorder),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: lightCard,
        contentTextStyle: const TextStyle(
              color: lightText,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: lightBorder),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: lightBorder,
        thickness: 1,
        space: 1,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: lightTextSecondary,
        selectionColor: lightTextHint.withValues(alpha: 0.25),
        selectionHandleColor: lightTextSecondary,
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: lightBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: lightBorder),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: lightBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: lightInputFocusBorder, width: 1.2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: lightInputFocusBorder),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: lightInputFocusBorder, width: 1.2),
        ),
      ),
      extensions: <ThemeExtension<dynamic>>[
        ProxViewThemeColors.light,
      ],
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: background,
      primaryColor: statusTeal,
      cardColor: cardBackground,
      colorScheme: const ColorScheme.dark(
        primary: statusTeal,
        secondary: statusTeal,
        surface: cardBackground,
        error: statusDown,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        toolbarHeight: 64,
        iconTheme: IconThemeData(color: Colors.white),
        titleTextStyle: TextStyle(
              fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
          fontSize: 19,
          color: Colors.white,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cardBackground,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: borderSubtle),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: cardBackground,
        contentTextStyle: const TextStyle(
              color: darkTextMain,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: borderSubtle),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: borderSubtle,
        thickness: 1,
        space: 1,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: darkTextSecondary,
        selectionColor: darkTextMuted.withValues(alpha: 0.25),
        selectionHandleColor: darkTextSecondary,
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: borderSubtle),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: borderSubtle),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: borderSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: darkInputFocusBorder, width: 1.2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: darkInputFocusBorder),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: darkInputFocusBorder, width: 1.2),
        ),
      ),
      extensions: <ThemeExtension<dynamic>>[
        ProxViewThemeColors.dark,
      ],
    );
  }

  static Color severityColor(String severity) {
    final upper = severity.trim().toUpperCase();
    if (upper.contains('WARNING') || upper.contains('WARN')) {
      return statusWarning;
    }
    if (upper.contains('CRITICAL') || upper.contains('CRIT')) {
      return statusCritical;
    }
    if (upper.contains('DOWN') ||
        upper.contains('ERROR') ||
        upper.contains('ERR') ||
        upper.contains('OFFLINE') ||
        upper.contains('STOPPED') ||
        upper.contains('FAIL')) {
      return statusDown;
    }
    if (upper.contains('PENANGANAN') ||
        upper.contains('PROGRES') ||
        upper.contains('PROGRESS') ||
        upper.contains('INFO')) {
      return statusRecovered;
    }
    if (upper.contains('RECOVERED') ||
        upper.contains('SELESAI') ||
        upper.contains('RESOLVED') ||
        upper.contains('UP') ||
        upper.contains('OK') ||
        upper.contains('ACTIVE') ||
        upper.contains('ONLINE') ||
        upper.contains('RUNNING') ||
        upper.contains('TERHUBUNG')) {
      return statusTeal;
    }
    return const Color(0xFF94A3B8);
  }

  static IconData severityIcon(String severity) {
    final upper = severity.trim().toUpperCase();
    if (upper.contains('WARNING') || upper.contains('WARN')) {
      return Icons.warning_amber_rounded;
    }
    if (upper.contains('CRITICAL') || upper.contains('CRIT')) {
      return Icons.report_problem_rounded;
    }
    if (upper.contains('DOWN') ||
        upper.contains('ERROR') ||
        upper.contains('OFFLINE') ||
        upper.contains('FAIL')) {
      return Icons.error_outline_rounded;
    }
    if (upper.contains('PENANGANAN') ||
        upper.contains('PROGRES') ||
        upper.contains('INFO')) {
      return Icons.info_outline_rounded;
    }
    if (upper.contains('RECOVERED') ||
        upper.contains('SELESAI') ||
        upper.contains('UP') ||
        upper.contains('OK') ||
        upper.contains('ONLINE') ||
        upper.contains('RUNNING')) {
      return Icons.check_circle_outline_rounded;
    }
    return Icons.info_outline_rounded;
  }
}