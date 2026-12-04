import 'package:material_ui/material_ui.dart';

/// Paleta "azul clínico": azul acero con degradado celeste, fondos azul muy
/// claro y texto azul marino. (Se conservan los nombres de las constantes
/// para no tocar las pantallas: "maroon" es ahora el azul primario.)
class FxColors {
  static const maroon = Color(0xFF4F6BA8); // primario (azul acero)
  static const deep = Color(0xFF1C2F57); // primario oscuro / títulos
  static const dark = Color(0xFF172B4D); // texto
  static const grey = Color(0xFF6B7A90); // texto secundario
  static const pink = Color(0xFFCFDDF0); // texto/íconos suaves sobre primario
  static const light = Color(0xFFE6EEF8); // acento suave (fondos de íconos)
  static const cream = Color(0xFFFFF4DE); // avisos
  static const bg = Color(0xFFF1F5FB); // fondo
  static const line = Color(0xFFE1E8F2); // bordes
  static const sky = Color(0xFF7FA8D3); // celeste del degradado
  static const green = Color(0xFF2F8F5B);
  static const amber = Color(0xFFB7791F);
  static const red = Color(0xFFC24848);
  static const blue = Color(0xFF3F7FBF);

  /// Degradado de marca (tarjetas destacadas, encabezados, logo).
  static const gradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF4F6BA8), Color(0xFF7FA8D3)],
  );
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: FxColors.maroon,
    primary: FxColors.maroon,
    secondary: FxColors.sky,
    surface: Colors.white,
  );
  const radius = 16.0;
  WidgetStateProperty<T> by<T>(T normal, T pressed) =>
      WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.pressed) ? pressed : normal);

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: FxColors.bg,
    dividerColor: FxColors.line,
    splashFactory: InkSparkle.splashFactory,
    splashColor: FxColors.maroon.withValues(alpha: 0.14),
    highlightColor: FxColors.maroon.withValues(alpha: 0.06),
    appBarTheme: const AppBarTheme(
      backgroundColor: FxColors.bg,
      foregroundColor: FxColors.deep,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
          color: FxColors.deep, fontSize: 19, fontWeight: FontWeight.w800),
    ),
    // Botones: se oscurecen, pierden sombra y "se hunden" al presionarlos.
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: FxColors.maroon,
        foregroundColor: Colors.white,
        disabledBackgroundColor: FxColors.line,
        minimumSize: const Size(64, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
        textStyle: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
        animationDuration: const Duration(milliseconds: 120),
      ).copyWith(
        backgroundColor: WidgetStateProperty.resolveWith((s) {
          if (s.contains(WidgetState.disabled)) return FxColors.line;
          if (s.contains(WidgetState.pressed)) return FxColors.deep;
          return FxColors.maroon;
        }),
        elevation: WidgetStateProperty.resolveWith((s) {
          if (s.contains(WidgetState.disabled)) return 0;
          return s.contains(WidgetState.pressed) ? 0 : 4;
        }),
        shadowColor: WidgetStatePropertyAll(FxColors.maroon.withValues(alpha: 0.45)),
        overlayColor: WidgetStatePropertyAll(Colors.white.withValues(alpha: 0.12)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: FxColors.maroon,
        backgroundColor: Colors.white,
        minimumSize: const Size(64, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
        textStyle: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
        animationDuration: const Duration(milliseconds: 120),
      ).copyWith(
        backgroundColor: by<Color?>(Colors.white, FxColors.light),
        side: by<BorderSide?>(const BorderSide(color: FxColors.line, width: 1.2),
            const BorderSide(color: FxColors.maroon, width: 1.6)),
        overlayColor: WidgetStatePropertyAll(FxColors.maroon.withValues(alpha: 0.08)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: FxColors.maroon,
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ).copyWith(
        backgroundColor: by<Color?>(Colors.transparent, FxColors.light),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        highlightColor: FxColors.maroon.withValues(alpha: 0.14),
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: FxColors.maroon,
      foregroundColor: Colors.white,
      elevation: 4,
      highlightElevation: 0,
    ),
    chipTheme: ChipThemeData(
      side: const BorderSide(color: FxColors.line),
      backgroundColor: Colors.white,
      selectedColor: FxColors.maroon,
      checkmarkColor: Colors.white,
      secondaryLabelStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
      labelStyle: const TextStyle(color: FxColors.dark, fontWeight: FontWeight.w600),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      pressElevation: 0,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      trackColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? FxColors.maroon : FxColors.line),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? FxColors.maroon : Colors.transparent),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
    ),
    radioTheme: const RadioThemeData(
      fillColor: WidgetStatePropertyAll(FxColors.maroon),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: FxColors.maroon),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: FxColors.deep,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 8,
      shadowColor: FxColors.deep.withValues(alpha: 0.12),
      height: 70,
      indicatorColor: FxColors.light,
      indicatorShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
          color: s.contains(WidgetState.selected) ? FxColors.maroon : FxColors.grey)),
      labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: s.contains(WidgetState.selected) ? FxColors.maroon : FxColors.grey)),
    ),
  );
}

const cardRadius = BorderRadius.all(Radius.circular(20));

BoxDecoration cardDecoration({Color color = Colors.white}) => BoxDecoration(
      color: color,
      borderRadius: cardRadius,
      border: color == Colors.white
          ? Border.all(color: FxColors.line.withValues(alpha: 0.7))
          : null,
      boxShadow: [
        BoxShadow(
          color: FxColors.deep.withValues(alpha: 0.06),
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
      ],
    );

/// Recuadro redondeado con un ícono, como en el diseño.
class IconTile extends StatelessWidget {
  final IconData icon;
  final double size;
  final Color color;
  final bool filled;
  const IconTile(this.icon,
      {super.key, this.size = 48, this.color = FxColors.maroon, this.filled = false});
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: filled ? null : color.withValues(alpha: 0.12),
          gradient: filled ? FxColors.gradient : null,
          borderRadius: BorderRadius.circular(size * 0.32),
        ),
        child: Icon(icon, size: size * 0.5, color: filled ? Colors.white : color),
      );
}

/// Envuelve una tarjeta o botón: se encoge un poco al presionarlo.
class PressScale extends StatefulWidget {
  final Widget child;
  final double scale;
  const PressScale({super.key, required this.child, this.scale = 0.96});
  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;
  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) => Listener(
        onPointerDown: (_) => _set(true),
        onPointerUp: (_) => _set(false),
        onPointerCancel: (_) => _set(false),
        child: AnimatedScale(
          scale: _down ? widget.scale : 1,
          duration: const Duration(milliseconds: 110),
          curve: Curves.easeOut,
          child: widget.child,
        ),
      );
}

/// Bloque destacado con el degradado de marca (encabezados y tarjetas hero).
BoxDecoration heroDecoration() => BoxDecoration(
      gradient: FxColors.gradient,
      borderRadius: cardRadius,
      boxShadow: [
        BoxShadow(
          color: FxColors.maroon.withValues(alpha: 0.28),
          blurRadius: 18,
          offset: const Offset(0, 8),
        ),
      ],
    );
