import 'package:material_ui/material_ui.dart';
import '../data.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'pharmacy_detail.dart';
import 'validation.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});
  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  String? _patient;

  @override
  Widget build(BuildContext context) {
    final s = AppState.instance;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mi carrito'),
        actions: [
          ListenableBuilder(
            listenable: s,
            builder: (context, _) => s.cart.isEmpty
                ? const SizedBox.shrink()
                : TextButton(
                    onPressed: () async {
                      final ok = await confirmDialog(
                          context, 'Vaciar carrito', '¿Quitar todos los productos?',
                          ok: 'Vaciar', danger: true);
                      if (ok) s.clearCart();
                    },
                    child: const Text('Vaciar')),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: s,
        builder: (context, _) {
          if (s.cart.isEmpty) {
            return EmptyState(
              icon: Icons.shopping_bag_outlined,
              title: 'Tu carrito está vacío',
              subtitle: 'Entra a una farmacia y agrega los productos que necesitas.',
              action: FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Seguir buscando'),
              ),
            );
          }
          final p = s.cartPharmacy!;
          final me = s.profile?.firstName ?? 'Mí';
          final patients = [
            'Para mí ($me)',
            for (final c in s.children) c.name,
            'Otra persona',
          ];
          _patient ??= patients.first;
          if (!patients.contains(_patient)) _patient = patients.first;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              InkWell(
                borderRadius: cardRadius,
                onTap: () => go(context, PharmacyDetailScreen(p)),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: cardDecoration(color: FxColors.light),
                  child: Row(children: [
                    const Icon(Icons.storefront, color: FxColors.maroon),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: FxColors.dark)),
                            Text(p.address,
                                style: const TextStyle(
                                    fontSize: 12.5, color: FxColors.grey)),
                            const SizedBox(height: 4),
                            OpenStatusText(p),
                          ]),
                    ),
                    const Text('+ Agregar',
                        style: TextStyle(
                            color: FxColors.maroon, fontWeight: FontWeight.w700)),
                  ]),
                ),
              ),
              const SizedBox(height: 12),
              for (final i in s.cart) _CartRow(i),
              if (s.cartNeedsRx)
                Container(
                  margin: const EdgeInsets.only(top: 4),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                      color: FxColors.cream.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(14)),
                  child: const Row(children: [
                    Icon(Icons.description_outlined, color: FxColors.dark),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                          'Tu pedido incluye productos con receta. En el siguiente paso adjuntarás la receta para su validación.',
                          style: TextStyle(fontSize: 13, color: FxColors.dark)),
                    ),
                  ]),
                ),
              const SectionTitle('¿Para quién es?'),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final name in patients)
                  ChoiceChip(
                    label: Text(name),
                    selected: _patient == name,
                    onSelected: (_) => setState(() => _patient = name),
                    avatar: Icon(
                        name == 'Otra persona'
                            ? Icons.person_add_alt
                            : Icons.person_outline,
                        size: 18),
                  ),
              ]),
              if (s.children.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text('Tip: registra a tus familiares en tu perfil.',
                      style: TextStyle(fontSize: 12, color: FxColors.grey)),
                ),
              const SectionTitle('Pago'),
              PickerField(
                label: 'Método de pago (se paga al recoger)',
                value: s.paymentMethod,
                options: AppState.paymentMethods,
                icon: Icons.payments_outlined,
                onChanged: (v) => s.update(() => s.paymentMethod = v),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: cardDecoration(),
                child: Column(children: [
                  _sum('Productos (${s.cartCount})', soles(s.cartTotal)),
                  _sum('Reserva y validación', 'Gratis'),
                  const Divider(height: 22),
                  _sum('Total a pagar en farmacia', soles(s.cartTotal),
                      bold: true),
                ]),
              ),
              const Disclaimer(),
            ],
          );
        },
      ),
      bottomNavigationBar: ListenableBuilder(
        listenable: s,
        builder: (context, _) => s.cart.isEmpty
            ? const SizedBox.shrink()
            : SafeArea(
                minimum: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: FilledButton.icon(
                  onPressed: () =>
                      go(context, ValidationScreen(patient: (_patient ?? 'Otra persona').startsWith('Para mí') ? (s.profile?.firstName ?? 'Titular') : _patient!)),
                  icon: Icon(s.cartNeedsRx
                      ? Icons.document_scanner_outlined
                      : Icons.bolt),
                  label: Text(s.cartNeedsRx
                      ? 'Continuar: adjuntar receta'
                      : 'Continuar: validación express'),
                ),
              ),
      ),
    );
  }

  Widget _sum(String k, String v, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          Expanded(
            child: Text(k,
                style: TextStyle(
                    color: bold ? FxColors.dark : FxColors.grey,
                    fontWeight: bold ? FontWeight.w800 : FontWeight.w500)),
          ),
          Text(v,
              style: TextStyle(
                  fontSize: bold ? 18 : 14,
                  color: bold ? FxColors.maroon : FxColors.dark,
                  fontWeight: bold ? FontWeight.w800 : FontWeight.w600)),
        ]),
      );
}

class _CartRow extends StatelessWidget {
  final CartItem i;
  const _CartRow(this.i);
  @override
  Widget build(BuildContext context) {
    final m = i.offer.medicine;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: cardDecoration(),
      child: Row(children: [
        CircleAvatar(
          backgroundColor: FxColors.light,
          child: Icon(m.icon, color: FxColors.maroon),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(m.name,
                style: const TextStyle(
                    fontWeight: FontWeight.w700, color: FxColors.dark)),
            Text(m.presentation,
                style: const TextStyle(fontSize: 12, color: FxColors.grey)),
            const SizedBox(height: 4),
            Row(children: [
              Text('${soles(i.offer.price)} c/u',
                  style: const TextStyle(fontSize: 12.5, color: FxColors.dark)),
              if (m.requiresRx) ...[
                const SizedBox(width: 6),
                const RxPill(true),
              ],
            ]),
          ]),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(soles(i.subtotal),
              style: const TextStyle(
                  fontWeight: FontWeight.w800, color: FxColors.maroon)),
          QtyStepper(
            value: i.qty,
            max: i.offer.maxQty,
            onChanged: (v) => AppState.instance.setQty(i.offer, v),
          ),
        ]),
      ]),
    );
  }
}
