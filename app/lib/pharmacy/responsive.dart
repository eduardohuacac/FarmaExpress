import 'package:material_ui/material_ui.dart';

/// Ancho a partir del cual el panel de farmacia usa el diseño de escritorio.
const desktopBreakpoint = 900.0;

bool isWide(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= desktopBreakpoint;

/// Centra el contenido con un ancho máximo (pantallas grandes).
class DesktopCenter extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  const DesktopCenter({super.key, required this.child, this.maxWidth = 960});
  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: child,
        ),
      );
}
