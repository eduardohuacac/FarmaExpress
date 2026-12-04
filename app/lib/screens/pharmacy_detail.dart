import 'package:material_ui/material_ui.dart';
import '../data.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'product_detail.dart';

class PharmacyDetailScreen extends StatelessWidget {
  final Pharmacy p;
  const PharmacyDetailScreen(this.p, {super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppState.instance;
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        body: NestedScrollView(
          headerSliverBuilder: (context, inner) => [
            SliverAppBar(
              pinned: true,
              expandedHeight: 270,
              backgroundColor: FxColors.maroon,
              foregroundColor: Colors.white,
              title: Text(p.name,
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w700)),
              actions: [FavoriteButton(p, color: Colors.white)],
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  decoration: const BoxDecoration(gradient: FxColors.gradient),
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 62),
                  alignment: Alignment.bottomLeft,
                  child: ListenableBuilder(
                    listenable: s,
                    builder: (context, _) => Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Container(
                            width: 54,
                            height: 54,
                            decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16)),
                            child: const Icon(Icons.storefront,
                                color: FxColors.maroon, size: 30),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(children: [
                                    Stars(s.ratingFor(p), size: 17),
                                    Text(
                                        '  ${s.ratingFor(p).toStringAsFixed(1)} (${s.reviewsCountFor(p)})',
                                        style: const TextStyle(
                                            color: Colors.white, fontSize: 13)),
                                  ]),
                                  const SizedBox(height: 4),
                                  Text(
                                      '${p.distanceKm.toStringAsFixed(1)} km · ${p.address}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          color: FxColors.light, fontSize: 12.5)),
                                ]),
                          ),
                        ]),
                        const SizedBox(height: 12),
                        Wrap(spacing: 6, runSpacing: 6, children: [
                          _whitePill(openStatus(p).$1,
                              p.isOpenNow ? Icons.schedule : Icons.lock_clock),
                          if (p.verified)
                            _whitePill('Verificada', Icons.verified)
                          else
                            _whitePill('Afiliación en proceso', Icons.hourglass_empty),
                          if (p.qfOnDuty)
                            _whitePill('Q.F. de guardia',
                                Icons.medical_services_outlined),
                        ]),
                      ],
                    ),
                  ),
                ),
              ),
              bottom: const TabBar(
                labelColor: Colors.white,
                unselectedLabelColor: FxColors.pink,
                indicatorColor: FxColors.cream,
                indicatorWeight: 3,
                tabs: [
                  Tab(text: 'Productos'),
                  Tab(text: 'Información'),
                  Tab(text: 'Reseñas'),
                ],
              ),
            ),
          ],
          body: TabBarView(children: [
            _ProductsTab(p),
            _InfoTab(p),
            _ReviewsTab(p),
          ]),
        ),
        bottomNavigationBar: const CartBar(),
      ),
    );
  }

  Widget _whitePill(String text, IconData icon) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 5),
          Text(text,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600)),
        ]),
      );
}

class _ProductsTab extends StatefulWidget {
  final Pharmacy p;
  const _ProductsTab(this.p);
  @override
  State<_ProductsTab> createState() => _ProductsTabState();
}

class _ProductsTabState extends State<_ProductsTab>
    with AutomaticKeepAliveClientMixin {
  final _ctrl = TextEditingController();
  String? _category;
  bool _onlyAvailable = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final stock = stockOf(widget.p);
    final q = _ctrl.text.trim().toLowerCase();
    final cats = {for (final o in stock) o.medicine.category}.toList();
    final list = stock.where((o) {
      final m = o.medicine;
      if (_category != null && m.category != _category) return false;
      if (_onlyAvailable && o.availability == Availability.noDisponible) {
        return false;
      }
      return q.isEmpty ||
          m.name.toLowerCase().contains(q) ||
          m.presentation.toLowerCase().contains(q) ||
          m.category.toLowerCase().contains(q);
    }).toList();

    return ListenableBuilder(
      listenable: AppState.instance,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: [
          TextField(
            controller: _ctrl,
            onChanged: (_) => setState(() {}),
            decoration: fieldDecoration('Buscar en ${widget.p.name}',
                    icon: Icons.search)
                .copyWith(
              suffixIcon: _ctrl.text.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () => setState(_ctrl.clear),
                      icon: const Icon(Icons.close)),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 40,
            child: ListView(scrollDirection: Axis.horizontal, children: [
              _chip('Todo', _category == null, () => _category = null),
              for (final c in cats)
                _chip(c, _category == c, () => _category = c),
            ]),
          ),
          Row(children: [
            Text('${list.length} productos',
                style: const TextStyle(color: FxColors.grey)),
            const Spacer(),
            const Text('Solo disponibles', style: TextStyle(fontSize: 13)),
            Switch(
              value: _onlyAvailable,
              onChanged: (v) => setState(() => _onlyAvailable = v),
            ),
          ]),
          if (!widget.p.verified)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: FxColors.cream.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(14)),
              child: const Text(
                  'Esta farmacia está en proceso de verificación. Puedes ver su catálogo, pero aún no recibe reservas.',
                  style: TextStyle(fontSize: 13, color: FxColors.dark)),
            ),
          if (list.isEmpty)
            const EmptyState(
                icon: Icons.search_off,
                title: 'Sin resultados',
                subtitle: 'Prueba con otro nombre o categoría.'),
          for (final o in list) ProductTile(o),
        ],
      ),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(label),
          selected: selected,
          onSelected: (_) => setState(onTap),
          showCheckmark: false,
          selectedColor: FxColors.maroon,
          backgroundColor: Colors.white,
          side: const BorderSide(color: FxColors.light),
          labelStyle: TextStyle(
              color: selected ? Colors.white : FxColors.dark,
              fontWeight: FontWeight.w600),
        ),
      );
}

class ProductTile extends StatelessWidget {
  final Offer o;
  const ProductTile(this.o, {super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppState.instance;
    final m = o.medicine;
    final qty = s.qtyInCart(o);
    return InkWell(
      borderRadius: cardRadius,
      onTap: () => go(context, ProductDetailScreen(m, pharmacy: o.pharmacy)),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: cardDecoration(),
        child: Row(children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: FxColors.light,
            child: Icon(m.icon, color: FxColors.maroon),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(m.name,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: FxColors.dark)),
              Text(m.presentation,
                  style: const TextStyle(fontSize: 12.5, color: FxColors.grey)),
              const SizedBox(height: 6),
              Wrap(spacing: 6, runSpacing: 4, children: [
                AvailabilityPill(o.availability),
                if (m.requiresRx) const RxPill(true),
              ]),
            ]),
          ),
          const SizedBox(width: 8),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(soles(o.price),
                style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: FxColors.maroon)),
            const SizedBox(height: 6),
            if (qty == 0)
              IconButton.filled(
                tooltip: 'Agregar',
                onPressed: o.canReserve
                    ? () async {
                        final ok = await setCartQty(context, o, 1);
                        if (ok && context.mounted) {
                          toast(context, '${m.name} agregado al carrito');
                        }
                      }
                    : null,
                icon: const Icon(Icons.add),
              )
            else
              QtyStepper(
                value: qty,
                max: o.maxQty,
                onChanged: (v) => s.setQty(o, v),
              ),
          ]),
        ]),
      ),
    );
  }
}

class _InfoTab extends StatelessWidget {
  final Pharmacy p;
  const _InfoTab(this.p);
  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
      children: [
        MiniMap([MapPin(p.mapPos, FxColors.maroon)],
            height: 160, label: p.address),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => toast(context,
                  'Rutas con mapas reales: disponible en la siguiente versión'),
              icon: const Icon(Icons.directions),
              label: const Text('Cómo llegar'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => toast(context, 'Llamando a ${p.phone}…'),
              icon: const Icon(Icons.call),
              label: const Text('Llamar'),
            ),
          ),
        ]),
        const SizedBox(height: 14),
        _card([
          _info(Icons.place_outlined, 'Dirección', p.address),
          _info(Icons.call_outlined, 'Teléfono', p.phone),
          _info(Icons.directions_walk, 'Distancia',
              '${p.distanceKm.toStringAsFixed(1)} km de tu ubicación'),
        ]),
        const SizedBox(height: 12),
        _card([
          _info(Icons.schedule, 'Horario', p.hoursLabel),
          _info(Icons.today_outlined, 'Hoy',
              p.isOpenAt(now) ? 'Abierta ahora' : 'Cerrada en este momento'),
        ]),
        const SectionTitle('Servicios'),
        Wrap(spacing: 8, runSpacing: 8, children: [
          const Pill('Recojo con código QR',
              color: FxColors.maroon, icon: Icons.qr_code_2),
          const Pill('Validación de recetas',
              color: FxColors.maroon, icon: Icons.document_scanner_outlined),
          if (p.qfOnDuty)
            const Pill('Químico-farmacéutico de guardia',
                color: FxColors.maroon, icon: Icons.medical_services_outlined),
          if (p.specialty != null)
            Pill(p.specialty!, color: FxColors.blue, icon: Icons.inventory_2_outlined),
          const Pill('Delivery: próximamente',
              color: FxColors.grey, icon: Icons.delivery_dining),
        ]),
        const SectionTitle('Medios de pago en farmacia'),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final m in p.payments)
            Pill(m, color: FxColors.dark, icon: Icons.payments_outlined),
        ]),
        const SectionTitle('Licencia'),
        _card([
          _info(
              p.verified ? Icons.verified : Icons.hourglass_empty,
              p.verified ? 'Licencia sanitaria verificada' : 'En verificación',
              p.verified
                  ? 'FarmaExpress revisó la licencia de funcionamiento y la habilitación del químico-farmacéutico.'
                  : 'La farmacia aún no completa la verificación de documentos.'),
        ]),
      ],
    );
  }

  Widget _card(List<Widget> children) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: cardDecoration(),
        child: Column(children: children),
      );

  Widget _info(IconData icon, String title, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: FxColors.maroon, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, color: FxColors.dark)),
              Text(value,
                  style: const TextStyle(fontSize: 13, color: FxColors.grey)),
            ]),
          ),
        ]),
      );
}

class _ReviewsTab extends StatelessWidget {
  final Pharmacy p;
  const _ReviewsTab(this.p);
  @override
  Widget build(BuildContext context) {
    final s = AppState.instance;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final reviews = s.reviewsFor(p);
        final rating = s.ratingFor(p);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: cardDecoration(),
              child: Row(children: [
                Text(rating.toStringAsFixed(1),
                    style: const TextStyle(
                        fontSize: 44,
                        fontWeight: FontWeight.w800,
                        color: FxColors.dark)),
                const SizedBox(width: 14),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Stars(rating, size: 22),
                  Text('${s.reviewsCountFor(p)} calificaciones',
                      style: const TextStyle(color: FxColors.grey)),
                ]),
              ]),
            ),
            const SizedBox(height: 6),
            const Text(
                'Solo pueden calificar los usuarios que recogieron una reserva.',
                style: TextStyle(fontSize: 12, color: FxColors.grey)),
            const SizedBox(height: 10),
            for (final r in reviews)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: cardDecoration(),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: FxColors.light,
                      child: Text(r.author[0],
                          style: const TextStyle(
                              color: FxColors.maroon,
                              fontWeight: FontWeight.w700)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(r.author,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: FxColors.dark)),
                    ),
                    Text(relativeDay(r.date),
                        style:
                            const TextStyle(fontSize: 12, color: FxColors.grey)),
                  ]),
                  const SizedBox(height: 6),
                  Stars(r.stars.toDouble()),
                  const SizedBox(height: 4),
                  Text(r.text, style: const TextStyle(color: FxColors.dark)),
                ]),
              ),
          ],
        );
      },
    );
  }
}
