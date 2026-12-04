import 'package:material_ui/material_ui.dart';
import '../data.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';

class InventoryScreen extends StatefulWidget {
  final Pharmacy p;
  const InventoryScreen(this.p, {super.key});
  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  final _ctrl = TextEditingController();
  Availability? _filter;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _editPrice(Offer o) async {
    final ctrl = TextEditingController(text: o.price.toStringAsFixed(2));
    final v = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(o.medicine.name),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: fieldDecoration('Precio (S/)', icon: Icons.sell_outlined),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancelar')),
          FilledButton(
            onPressed: () {
              final p = double.tryParse(ctrl.text.replaceAll(',', '.'));
              if (p != null && p > 0) Navigator.of(ctx).pop(p);
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (v != null) {
      AppState.instance.setPrice(o, double.parse(v.toStringAsFixed(2)));
      if (mounted) toast(context, 'Precio actualizado');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.instance;
    return Scaffold(
      appBar: AppBar(title: const Text('Inventario')),
      body: ListenableBuilder(
        listenable: s,
        builder: (context, _) {
          final stock = stockOf(widget.p);
          int count(Availability a) =>
              stock.where((o) => o.availability == a).length;
          final q = _ctrl.text.trim().toLowerCase();
          final list = stock.where((o) {
            if (_filter != null && o.availability != _filter) return false;
            return q.isEmpty ||
                o.medicine.name.toLowerCase().contains(q) ||
                o.medicine.category.toLowerCase().contains(q);
          }).toList()
            ..sort((a, b) => a.medicine.name.compareTo(b.medicine.name));
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              Row(children: [
                _count('Disponibles', count(Availability.disponible), FxColors.green),
                const SizedBox(width: 8),
                _count('Pocas', count(Availability.pocas), FxColors.amber),
                const SizedBox(width: 8),
                _count('Agotados', count(Availability.noDisponible), FxColors.red),
              ]),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: cardDecoration(color: FxColors.light),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Row(children: [
                    Icon(Icons.sync_alt, color: FxColors.maroon, size: 20),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text('Disponibilidad sincronizada',
                          style: TextStyle(
                              fontWeight: FontWeight.w700, color: FxColors.dark)),
                    ),
                  ]),
                  const SizedBox(height: 4),
                  const Text(
                      'Se actualiza sola desde el sistema de tu farmacia (base de datos o Excel) mediante la API de FarmaExpress. Solo se comparte el estado, nunca las cantidades exactas.',
                      style: TextStyle(fontSize: 12.5, color: FxColors.dark)),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(
                      child: Text(
                          'Última sincronización: ${ago(s.lastSync(widget.p))} · automática cada 5 min',
                          style: const TextStyle(fontSize: 12, color: FxColors.grey)),
                    ),
                    s.isSyncing(widget.p)
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : TextButton.icon(
                            onPressed: () async {
                              final n = await s.syncStock(widget.p);
                              if (context.mounted) {
                                toast(context,
                                    n == 0 ? 'Sin cambios en tu stock' : '$n producto(s) actualizados');
                              }
                            },
                            icon: const Icon(Icons.refresh, size: 18),
                            label: const Text('Sincronizar'),
                          ),
                  ]),
                ]),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _ctrl,
                onChanged: (_) => setState(() {}),
                decoration: fieldDecoration('Buscar producto', icon: Icons.search),
              ),
              const SizedBox(height: 8),
              Wrap(spacing: 8, children: [
                ChoiceChip(
                  label: const Text('Todos'),
                  selected: _filter == null,
                  onSelected: (_) => setState(() => _filter = null),
                ),
                for (final a in Availability.values)
                  ChoiceChip(
                    label: Text(availabilityLabel(a)),
                    selected: _filter == a,
                    onSelected: (_) => setState(() => _filter = a),
                  ),
              ]),
              const SizedBox(height: 10),
              for (final o in list) _row(o),
            ],
          );
        },
      ),
    );
  }

  Widget _count(String label, int n, Color c) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: cardDecoration(),
          child: Column(children: [
            Text('$n',
                style: TextStyle(
                    fontSize: 20, fontWeight: FontWeight.w800, color: c)),
            Text(label,
                style: const TextStyle(fontSize: 12, color: FxColors.grey)),
          ]),
        ),
      );

  Widget _row(Offer o) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: cardDecoration(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(o.medicine.icon, size: 20, color: FxColors.maroon),
          const SizedBox(width: 8),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(o.medicine.name,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, color: FxColors.dark)),
              Text(o.medicine.presentation,
                  style: const TextStyle(fontSize: 12, color: FxColors.grey)),
            ]),
          ),
          TextButton.icon(
            onPressed: () => _editPrice(o),
            icon: const Icon(Icons.edit_outlined, size: 16),
            label: Text(soles(o.price)),
          ),
        ]),
        const SizedBox(height: 6),
        AvailabilityPill(o.availability),
      ]),
    );
  }
}
