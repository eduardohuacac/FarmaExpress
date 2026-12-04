import 'package:material_ui/material_ui.dart';
import '../data.dart';
import '../theme.dart';
import '../widgets.dart';
import 'pharmacy_detail.dart';
import 'product_detail.dart';

class SearchScreen extends StatefulWidget {
  final String? initialCategory;
  const SearchScreen({super.key, this.initialCategory});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _ctrl = TextEditingController();
  String? _category;
  bool _rxFilter = false;
  bool _otcFilter = false;

  @override
  void initState() {
    super.initState();
    _category = widget.initialCategory;
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _ctrl.text.trim().toLowerCase();
    final meds = medicines.where((m) {
      if (_category != null && m.category != _category) return false;
      if (_rxFilter && !m.requiresRx) return false;
      if (_otcFilter && m.requiresRx) return false;
      return q.isEmpty ||
          m.name.toLowerCase().contains(q) ||
          m.presentation.toLowerCase().contains(q) ||
          m.category.toLowerCase().contains(q) ||
          m.description.toLowerCase().contains(q);
    }).toList();
    final pharmas = q.length < 2
        ? <Pharmacy>[]
        : pharmacies
            .where((p) =>
                p.name.toLowerCase().contains(q) ||
                p.address.toLowerCase().contains(q))
            .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Buscar')),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
          child: TextField(
            controller: _ctrl,
            autofocus: widget.initialCategory == null,
            onChanged: (_) => setState(() {}),
            decoration: fieldDecoration('Medicamento, síntoma o farmacia',
                    icon: Icons.search)
                .copyWith(
              suffixIcon: _ctrl.text.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () => setState(_ctrl.clear),
                      icon: const Icon(Icons.close)),
            ),
          ),
        ),
        SizedBox(
          height: 42,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            children: [
              _chip('Todas', _category == null, () => _category = null),
              for (final c in categoryIcons.keys)
                _chip(c, _category == c, () => _category = c),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
          child: Row(children: [
            FilterChip(
              label: const Text('Venta libre'),
              selected: _otcFilter,
              onSelected: (v) => setState(() {
                _otcFilter = v;
                if (v) _rxFilter = false;
              }),
            ),
            const SizedBox(width: 8),
            FilterChip(
              label: const Text('Con receta'),
              selected: _rxFilter,
              onSelected: (v) => setState(() {
                _rxFilter = v;
                if (v) _otcFilter = false;
              }),
            ),
          ]),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
            children: [
              if (pharmas.isNotEmpty) ...[
                const SectionTitle('Farmacias'),
                for (final p in pharmas)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(
                        backgroundColor: FxColors.light,
                        child: Icon(Icons.storefront, color: FxColors.maroon)),
                    title: Text(p.name),
                    subtitle: Text('${p.distanceKm.toStringAsFixed(1)} km · ${p.address}',
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => go(context, PharmacyDetailScreen(p)),
                  ),
                const SectionTitle('Medicamentos'),
              ],
              if (meds.isEmpty)
                const EmptyState(
                    icon: Icons.search_off,
                    title: 'No encontramos resultados',
                    subtitle: 'Revisa la escritura o prueba con otra categoría.'),
              for (final m in meds) _MedicineResult(m),
            ],
          ),
        ),
      ]),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(label),
          selected: selected,
          onSelected: (_) => setState(onTap),
          selectedColor: FxColors.maroon,
          labelStyle: TextStyle(
              color: selected ? Colors.white : FxColors.dark,
              fontWeight: FontWeight.w600),
          backgroundColor: Colors.white,
          side: const BorderSide(color: FxColors.light),
          showCheckmark: false,
        ),
      );
}

class _MedicineResult extends StatelessWidget {
  final Medicine m;
  const _MedicineResult(this.m);
  @override
  Widget build(BuildContext context) {
    final offers = offersFor(m).where((o) => o.canReserve).toList();
    final minPrice = offers.isEmpty
        ? null
        : offers.map((o) => o.price).reduce((a, b) => a < b ? a : b);
    return InkWell(
      borderRadius: cardRadius,
      onTap: () => go(context, ProductDetailScreen(m)),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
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
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: FxColors.dark)),
              Text(m.presentation,
                  style: const TextStyle(fontSize: 12.5, color: FxColors.grey)),
              const SizedBox(height: 6),
              Wrap(spacing: 6, runSpacing: 4, children: [
                RxPill(m.requiresRx),
                Pill(
                    offers.isEmpty
                        ? 'Sin stock cercano'
                        : 'En ${offers.length} farmacias',
                    color: offers.isEmpty ? FxColors.grey : FxColors.dark,
                    icon: Icons.storefront),
              ]),
            ]),
          ),
          if (minPrice != null)
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              const Text('desde',
                  style: TextStyle(fontSize: 11, color: FxColors.grey)),
              Text(soles(minPrice),
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, color: FxColors.maroon)),
            ]),
        ]),
      ),
    );
  }
}
