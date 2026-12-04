import 'dart:math';
import 'package:material_ui/material_ui.dart';
import 'data.dart';
import 'state.dart';
import 'theme.dart';
import 'screens/pharmacy_detail.dart';
import 'screens/cart.dart';

void go(BuildContext context, Widget page) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

void toast(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg)));
}

Future<bool> confirmDialog(BuildContext context, String title, String body,
    {String ok = 'Aceptar', bool danger = false}) async {
  final res = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar')),
        FilledButton(
          style: danger
              ? FilledButton.styleFrom(backgroundColor: FxColors.red)
              : null,
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(ok),
        ),
      ],
    ),
  );
  return res ?? false;
}

class FxLogo extends StatelessWidget {
  final double size;
  const FxLogo({super.key, this.size = 40});
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          gradient: FxColors.gradient,
          borderRadius: BorderRadius.circular(size * 0.3),
          boxShadow: [
            BoxShadow(
                color: FxColors.maroon.withValues(alpha: 0.3),
                blurRadius: 8,
                offset: const Offset(0, 3)),
          ],
        ),
        child: Icon(Icons.local_pharmacy_rounded, color: Colors.white, size: size * 0.6),
      );
}

class Pill extends StatelessWidget {
  final String text;
  final Color color;
  final IconData? icon;
  const Pill(this.text, {super.key, required this.color, this.icon});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 4),
          ],
          Text(text,
              style: TextStyle(
                  color: color, fontSize: 11.5, fontWeight: FontWeight.w600)),
        ]),
      );
}

class AvailabilityPill extends StatelessWidget {
  final Availability a;
  const AvailabilityPill(this.a, {super.key});
  @override
  Widget build(BuildContext context) => switch (a) {
        Availability.disponible => const Pill('Disponible',
            color: FxColors.green, icon: Icons.check_circle),
        Availability.pocas => const Pill('Pocas unidades',
            color: FxColors.amber, icon: Icons.error_outline),
        Availability.noDisponible => const Pill('Agotado',
            color: FxColors.grey, icon: Icons.remove_circle_outline),
      };
}

class RxPill extends StatelessWidget {
  final bool requiresRx;
  const RxPill(this.requiresRx, {super.key});
  @override
  Widget build(BuildContext context) => requiresRx
      ? const Pill('Requiere receta',
          color: FxColors.maroon, icon: Icons.description_outlined)
      : const Pill('Venta libre', color: FxColors.green, icon: Icons.bolt);
}

Color availabilityColor(Availability a) => switch (a) {
      Availability.disponible => FxColors.green,
      Availability.pocas => FxColors.amber,
      Availability.noDisponible => FxColors.grey,
    };

/// Texto y color del horario actual de la farmacia.
(String, Color) openStatus(Pharmacy p) {
  if (p.is24h) return ('Abierto 24 h', FxColors.green);
  if (p.isOpenNow) {
    return ('Abierto · cierra ${p.closeHour}:00', FxColors.green);
  }
  return ('Cerrado · abre ${p.openHour}:00', FxColors.red);
}

class OpenStatusText extends StatelessWidget {
  final Pharmacy p;
  const OpenStatusText(this.p, {super.key});
  @override
  Widget build(BuildContext context) {
    final (txt, color) = openStatus(p);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(Icons.circle, size: 8, color: color),
      const SizedBox(width: 5),
      Text(txt,
          style: TextStyle(
              fontSize: 12.5, color: color, fontWeight: FontWeight.w600)),
    ]);
  }
}

class Stars extends StatelessWidget {
  final double rating;
  final double size;
  const Stars(this.rating, {super.key, this.size = 16});
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 1; i <= 5; i++)
          Icon(
            rating >= i
                ? Icons.star_rounded
                : (rating >= i - 0.5
                    ? Icons.star_half_rounded
                    : Icons.star_outline_rounded),
            size: size,
            color: FxColors.amber,
          ),
      ]);
}

class FavoriteButton extends StatelessWidget {
  final Pharmacy p;
  final Color? color;
  const FavoriteButton(this.p, {super.key, this.color});
  @override
  Widget build(BuildContext context) {
    final s = AppState.instance;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) => IconButton(
        tooltip: 'Favorita',
        onPressed: () {
          s.toggleFavorite(p);
          toast(context,
              s.isFavorite(p) ? 'Agregada a favoritas' : 'Quitada de favoritas');
        },
        icon: Icon(s.isFavorite(p) ? Icons.favorite : Icons.favorite_border,
            color: color ?? FxColors.maroon),
      ),
    );
  }
}

class PharmacyCard extends StatelessWidget {
  final Pharmacy p;
  const PharmacyCard(this.p, {super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppState.instance;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: PressScale(
      child: Material(
      color: Colors.transparent,
      child: InkWell(
      borderRadius: cardRadius,
      onTap: () => go(context, PharmacyDetailScreen(p)),
      child: Ink(
        padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
        decoration: cardDecoration(),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          IconTile(Icons.storefront_rounded,
              size: 54,
              filled: p.verified,
              color: p.verified ? FxColors.maroon : FxColors.grey),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(
                  child: Text(p.name,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: FxColors.dark)),
                ),
                if (p.verified) ...[
                  const SizedBox(width: 4),
                  const Icon(Icons.verified, size: 16, color: FxColors.maroon),
                ],
              ]),
              const SizedBox(height: 2),
              Text(p.address,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5, color: FxColors.grey)),
              const SizedBox(height: 6),
              ListenableBuilder(
                listenable: s,
                builder: (context, _) => Wrap(
                    spacing: 10,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.directions_walk,
                            size: 15, color: FxColors.grey),
                        Text(' ${p.distanceKm.toStringAsFixed(1)} km',
                            style: const TextStyle(fontSize: 12.5)),
                      ]),
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.star_rounded,
                            size: 16, color: FxColors.amber),
                        Text(' ${s.ratingFor(p).toStringAsFixed(1)}',
                            style: const TextStyle(fontSize: 12.5)),
                      ]),
                      OpenStatusText(p),
                    ]),
              ),
              const SizedBox(height: 6),
              Wrap(spacing: 6, runSpacing: 4, children: [
                if (!p.verified)
                  const Pill('Afiliación en proceso', color: FxColors.grey),
                if (p.qfOnDuty)
                  const Pill('Q.F. de guardia',
                      color: FxColors.maroon, icon: Icons.medical_services_outlined),
                if (p.specialty != null)
                  Pill(p.specialty!, color: FxColors.blue, icon: Icons.inventory_2_outlined),
              ]),
            ]),
          ),
          FavoriteButton(p),
        ]),
      ),
      ),
      ),
      ),
    );
  }
}

class QtyStepper extends StatelessWidget {
  final int value;
  final int max;
  final ValueChanged<int> onChanged;
  const QtyStepper(
      {super.key, required this.value, required this.max, required this.onChanged});
  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
            color: FxColors.light, borderRadius: BorderRadius.circular(24)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: value > 0 ? () => onChanged(value - 1) : null,
            icon: Icon(value == 1 ? Icons.delete_outline : Icons.remove,
                size: 20, color: FxColors.maroon),
          ),
          Text('$value',
              style: const TextStyle(
                  fontWeight: FontWeight.w800, color: FxColors.dark)),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: value < max ? () => onChanged(value + 1) : null,
            icon: const Icon(Icons.add, size: 20, color: FxColors.maroon),
          ),
        ]),
      );
}

/// Barra inferior con el resumen del carrito.
class CartBar extends StatelessWidget {
  const CartBar({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppState.instance;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        if (s.cart.isEmpty) return const SizedBox.shrink();
        return SafeArea(
          minimum: const EdgeInsets.fromLTRB(16, 6, 16, 12),
          child: Material(
            color: FxColors.maroon,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => go(context, const CartScreen()),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                child: Row(children: [
                  Badge(
                    label: Text('${s.cartCount}'),
                    backgroundColor: FxColors.cream,
                    textColor: FxColors.dark,
                    child: const Icon(Icons.shopping_bag_outlined,
                        color: Colors.white),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(s.cartPharmacy?.name ?? '',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: FxColors.light)),
                  ),
                  Text('${soles(s.cartTotal)}  ·  Ver carrito',
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w700)),
                ]),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Agrega al carrito; si hay productos de otra farmacia, pregunta antes.
Future<bool> setCartQty(BuildContext context, Offer o, int qty) async {
  final s = AppState.instance;
  if (!s.canAddFrom(o.pharmacy)) {
    final ok = await confirmDialog(
      context,
      '¿Empezar un carrito nuevo?',
      'Tu carrito tiene productos de ${s.cartPharmacy!.name}. Cada reserva es de una sola farmacia. ¿Quieres vaciarlo y agregar este producto?',
      ok: 'Vaciar y agregar',
    );
    if (!ok) return false;
  }
  s.setQty(o, qty);
  return true;
}

class MapPin {
  final Offset pos;
  final Color color;
  final VoidCallback? onTap;
  const MapPin(this.pos, this.color, {this.onTap});
}

/// Mapa ilustrativo de Wanchaq (sin servicio de mapas real).
class MiniMap extends StatelessWidget {
  final List<MapPin> pins;
  final double height;
  final String label;
  const MiniMap(this.pins,
      {super.key, this.height = 180, this.label = 'Tú estás aquí · Wanchaq'});

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: cardRadius,
        child: SizedBox(
          height: height,
          child: LayoutBuilder(builder: (context, c) {
            final w = c.maxWidth, h = c.maxHeight;
            return Stack(children: [
              Positioned.fill(child: CustomPaint(painter: _MapPainter())),
              Positioned(
                left: w * 0.5 - 11,
                top: h * 0.5 - 11,
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: FxColors.blue,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                    boxShadow: [
                      BoxShadow(
                          color: FxColors.blue.withValues(alpha: 0.3),
                          spreadRadius: 9),
                    ],
                  ),
                ),
              ),
              for (final pin in pins)
                Positioned(
                  left: pin.pos.dx * w - 16,
                  top: pin.pos.dy * h - 30,
                  child: GestureDetector(
                    onTap: pin.onTap,
                    child: Icon(Icons.location_on, size: 32, color: pin.color),
                  ),
                ),
              Positioned(
                left: 10,
                bottom: 10,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(12)),
                  child: Text(label,
                      style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: FxColors.dark)),
                ),
              ),
            ]);
          }),
        ),
      );
}

class _MapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawRect(Offset.zero & s, Paint()..color = const Color(0xFFEAF0F8));
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(s.width * 0.42, s.height * 0.6, s.width * 0.16,
                s.height * 0.22),
            const Radius.circular(10)),
        Paint()..color = const Color(0xFFD9EEDF));
    final small = Paint()
      ..color = Colors.white
      ..strokeWidth = 5;
    for (final f in [0.22, 0.5, 0.8]) {
      canvas.drawLine(
          Offset(0, s.height * f), Offset(s.width, s.height * f), small);
    }
    for (final f in [0.15, 0.4, 0.62, 0.85]) {
      canvas.drawLine(
          Offset(s.width * f, 0), Offset(s.width * f, s.height), small);
    }
    canvas.drawLine(
        Offset(0, s.height * 0.95),
        Offset(s.width, s.height * 0.05),
        Paint()
          ..color = const Color(0xFFCFDDF0)
          ..strokeWidth = 9
          ..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Código QR ilustrativo para el prototipo.
class FakeQr extends StatelessWidget {
  final String data;
  final double size;
  const FakeQr(this.data, {super.key, this.size = 200});
  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _QrPainter(data)),
      );
}

class _QrPainter extends CustomPainter {
  final String data;
  _QrPainter(this.data);

  @override
  void paint(Canvas canvas, Size size) {
    const n = 25;
    final cell = size.width / n;
    final dark = Paint()..color = FxColors.dark;
    final white = Paint()..color = Colors.white;
    final rnd = Random(data.codeUnits.fold<int>(3, (a, b) => a * 17 + b));
    bool inFinder(int x, int y) {
      bool f(int ox, int oy) => x >= ox && x < ox + 8 && y >= oy && y < oy + 8;
      return f(0, 0) || f(n - 8, 0) || f(0, n - 8);
    }

    for (var y = 0; y < n; y++) {
      for (var x = 0; x < n; x++) {
        if (!inFinder(x, y) && rnd.nextBool()) {
          canvas.drawRect(
              Rect.fromLTWH(x * cell, y * cell, cell + 0.5, cell + 0.5), dark);
        }
      }
    }
    void finder(int ox, int oy) {
      canvas.drawRect(
          Rect.fromLTWH(ox * cell, oy * cell, 7 * cell, 7 * cell), dark);
      canvas.drawRect(Rect.fromLTWH((ox + 1) * cell, (oy + 1) * cell,
          5 * cell, 5 * cell), white);
      canvas.drawRect(Rect.fromLTWH((ox + 2) * cell, (oy + 2) * cell,
          3 * cell, 3 * cell), dark);
    }

    finder(0, 0);
    finder(n - 7, 0);
    finder(0, n - 7);
  }

  @override
  bool shouldRepaint(covariant _QrPainter old) => old.data != data;
}

class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.trailing});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 10),
        child: Row(children: [
          Expanded(
            child: Text(text,
                style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: FxColors.dark)),
          ),
          ?trailing,
        ]),
      );
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;
  const EmptyState(
      {super.key, required this.icon, required this.title, this.subtitle, this.action});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          IconTile(icon, size: 84, filled: true),
          const SizedBox(height: 16),
          Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: FxColors.dark)),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(subtitle!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: FxColors.grey)),
          ],
          if (action != null) ...[const SizedBox(height: 16), action!],
        ]),
      );
}

class Disclaimer extends StatelessWidget {
  const Disclaimer({super.key});
  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Row(children: [
          Icon(Icons.info_outline, size: 16, color: FxColors.grey),
          SizedBox(width: 6),
          Expanded(
            child: Text(
              'FarmaExpress no sustituye la indicación médica. Consulta siempre a tu médico.',
              style: TextStyle(fontSize: 12, color: FxColors.grey),
            ),
          ),
        ]),
      );
}

/// Campo de selección simple (abre un diálogo con opciones).
class PickerField extends StatelessWidget {
  final String label;
  final String value;
  final List<String> options;
  final ValueChanged<String> onChanged;
  final IconData? icon;
  const PickerField(
      {super.key,
      required this.label,
      required this.value,
      required this.options,
      required this.onChanged,
      this.icon});

  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () async {
          final v = await showDialog<String>(
            context: context,
            builder: (ctx) => SimpleDialog(
              title: Text(label),
              children: [
                for (final o in options)
                  SimpleDialogOption(
                    onPressed: () => Navigator.of(ctx).pop(o),
                    child: Row(children: [
                      Icon(o == value ? Icons.check_circle : Icons.circle_outlined,
                          color: o == value ? FxColors.maroon : FxColors.grey,
                          size: 20),
                      const SizedBox(width: 12),
                      Expanded(child: Text(o)),
                    ]),
                  ),
              ],
            ),
          );
          if (v != null) onChanged(v);
        },
        child: InputDecorator(
          decoration: fieldDecoration(label, icon: icon),
          child: Row(children: [
            Expanded(child: Text(value)),
            const Icon(Icons.arrow_drop_down, color: FxColors.grey),
          ]),
        ),
      );
}

InputDecoration fieldDecoration(String label, {IconData? icon, String? hint}) =>
    InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: icon == null ? null : Icon(icon, color: FxColors.maroon),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: FxColors.light)),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: FxColors.light, width: 1.5)),
    );
