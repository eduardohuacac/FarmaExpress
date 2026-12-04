import 'package:material_ui/material_ui.dart';
import '../data.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'pharmacy_detail.dart';

class ProductDetailScreen extends StatefulWidget {
  final Medicine medicine;
  final Pharmacy? pharmacy;
  const ProductDetailScreen(this.medicine, {super.key, this.pharmacy});
  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  int _qty = 1;

  @override
  Widget build(BuildContext context) {
    final m = widget.medicine;
    final p = widget.pharmacy;
    final s = AppState.instance;
    final offer = p == null ? null : offerAt(p, m);
    final others = offersFor(m).where((o) => o.pharmacy.id != p?.id).toList();
    final available =
        offersFor(m).where((o) => o.canReserve).map((o) => o.price).toList();

    return Scaffold(
      appBar: AppBar(title: Text(p == null ? 'Producto' : p.name)),
      body: ListenableBuilder(
        listenable: s,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: cardDecoration(),
              child: Column(children: [
                Container(
                  width: 96,
                  height: 96,
                  decoration: const BoxDecoration(
                      color: FxColors.light, shape: BoxShape.circle),
                  child: Icon(m.icon, size: 46, color: FxColors.maroon),
                ),
                const SizedBox(height: 12),
                Text(m.name,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: FxColors.dark)),
                Text(m.presentation,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: FxColors.grey)),
                const SizedBox(height: 10),
                Wrap(spacing: 6, alignment: WrapAlignment.center, children: [
                  RxPill(m.requiresRx),
                  Pill(m.category, color: FxColors.dark, icon: m.icon),
                ]),
              ]),
            ),
            if (offer != null) ..._offerSection(context, offer),
            if (p != null && offer == null)
              const Padding(
                padding: EdgeInsets.only(top: 14),
                child: EmptyState(
                    icon: Icons.inventory_2_outlined,
                    title: 'Esta farmacia no tiene este producto',
                    subtitle: 'Mira abajo otras farmacias cercanas que sí lo tienen.'),
              ),
            if (p == null && available.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: cardDecoration(color: FxColors.light),
                  child: Text(
                      'Disponible en ${available.length} farmacias desde ${soles(available.reduce((a, b) => a < b ? a : b))}',
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, color: FxColors.dark)),
                ),
              ),
            const SectionTitle('Descripción'),
            Text(m.description,
                style: const TextStyle(color: FxColors.dark, height: 1.4)),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: FxColors.cream.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(14)),
              child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(Icons.info_outline, color: FxColors.dark),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                      'La dosis depende de la edad, el peso y la indicación médica. Sigue siempre lo indicado por tu médico.',
                      style: TextStyle(fontSize: 13, color: FxColors.dark)),
                ),
              ]),
            ),
            if (m.requiresRx) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                    color: FxColors.light,
                    borderRadius: BorderRadius.circular(14)),
                child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(Icons.description_outlined, color: FxColors.maroon),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                        'Requiere receta médica: al reservar la adjuntarás y será validada por OCR y por el químico-farmacéutico.',
                        style: TextStyle(fontSize: 13, color: FxColors.dark)),
                  ),
                ]),
              ),
            ],
            SectionTitle(p == null ? 'Dónde encontrarlo' : 'Compara en otras farmacias'),
            if (others.isEmpty)
              const Text('No hay otras farmacias con este producto.',
                  style: TextStyle(color: FxColors.grey)),
            for (final o in others) _OtherOffer(o),
            const Disclaimer(),
          ],
        ),
      ),
      bottomNavigationBar: const CartBar(),
    );
  }

  List<Widget> _offerSection(BuildContext context, Offer o) {
    final s = AppState.instance;
    final inCart = s.qtyInCart(o);
    final max = o.maxQty;
    if (_qty > max && max > 0) _qty = max;
    return [
      const SizedBox(height: 14),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: cardDecoration(),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Text(soles(o.price),
                  style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: FxColors.maroon)),
            ),
            AvailabilityPill(o.availability),
          ]),
          const SizedBox(height: 4),
          InkWell(
            onTap: () => go(context, PharmacyDetailScreen(o.pharmacy)),
            child: Row(children: [
              const Icon(Icons.storefront, size: 16, color: FxColors.grey),
              Text(' ${o.pharmacy.name} · ',
                  style: const TextStyle(color: FxColors.grey)),
              OpenStatusText(o.pharmacy),
            ]),
          ),
          if (o.availability == Availability.pocas)
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text('Quedan pocas unidades: máximo 2 por reserva.',
                  style: TextStyle(fontSize: 12.5, color: FxColors.amber)),
            ),
          const SizedBox(height: 14),
          if (!o.canReserve)
            Text(
                o.pharmacy.verified
                    ? 'Producto agotado en esta farmacia.'
                    : 'Esta farmacia aún no recibe reservas.',
                style: const TextStyle(color: FxColors.grey))
          else if (inCart > 0)
            Row(children: [
              const Icon(Icons.check_circle, color: FxColors.green),
              const SizedBox(width: 6),
              const Expanded(
                  child: Text('En tu carrito',
                      style: TextStyle(
                          fontWeight: FontWeight.w700, color: FxColors.dark))),
              QtyStepper(
                  value: inCart, max: max, onChanged: (v) => s.setQty(o, v)),
            ])
          else
            Row(children: [
              QtyStepper(
                  value: _qty,
                  max: max,
                  onChanged: (v) => setState(() => _qty = v < 1 ? 1 : v)),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () async {
                    final ok = await setCartQty(context, o, _qty);
                    if (ok && context.mounted) {
                      toast(context, 'Agregado al carrito');
                    }
                  },
                  icon: const Icon(Icons.add_shopping_cart),
                  label: Text('Agregar · ${soles(o.price * _qty)}'),
                ),
              ),
            ]),
        ]),
      ),
    ];
  }
}

class _OtherOffer extends StatelessWidget {
  final Offer o;
  const _OtherOffer(this.o);
  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: cardRadius,
        onTap: () => go(context,
            ProductDetailScreen(o.medicine, pharmacy: o.pharmacy)),
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: cardDecoration(),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Flexible(
                    child: Text(o.pharmacy.name,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, color: FxColors.dark)),
                  ),
                  if (o.pharmacy.verified) ...[
                    const SizedBox(width: 4),
                    const Icon(Icons.verified, size: 15, color: FxColors.maroon),
                  ],
                ]),
                const SizedBox(height: 2),
                Text('${o.pharmacy.distanceKm.toStringAsFixed(1)} km',
                    style: const TextStyle(fontSize: 12.5, color: FxColors.grey)),
                const SizedBox(height: 6),
                Wrap(spacing: 6, runSpacing: 4, children: [
                  if (o.pharmacy.verified)
                    AvailabilityPill(o.availability)
                  else
                    const Pill('Afiliación en proceso', color: FxColors.grey),
                  OpenStatusText(o.pharmacy),
                ]),
              ]),
            ),
            Text(soles(o.price),
                style: const TextStyle(
                    fontWeight: FontWeight.w800, color: FxColors.maroon)),
            const Icon(Icons.chevron_right, color: FxColors.grey),
          ]),
        ),
      );
}
