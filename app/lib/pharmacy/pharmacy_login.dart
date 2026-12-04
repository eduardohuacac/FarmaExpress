import 'package:material_ui/material_ui.dart';
import '../data.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';

class PharmacyLoginScreen extends StatefulWidget {
  const PharmacyLoginScreen({super.key});
  @override
  State<PharmacyLoginScreen> createState() => _PharmacyLoginScreenState();
}

class _PharmacyLoginScreenState extends State<PharmacyLoginScreen> {
  Pharmacy? _selected;
  final _code = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _enter() {
    if (_selected == null) {
      setState(() => _error = 'Selecciona tu farmacia');
      return;
    }
    if (!RegExp(r'^\d{6}$').hasMatch(_code.text.trim())) {
      setState(() => _error = 'Ingresa el código de acceso de 6 dígitos');
      return;
    }
    AppState.instance.loginPharmacy(_selected!);
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Acceso para farmacias')),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: cardDecoration(color: FxColors.light),
          child: const Row(children: [
            Icon(Icons.storefront_outlined, color: FxColors.maroon, size: 30),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                  'Gestiona tus reservas, valida recetas, entrega con código QR y actualiza tu inventario.',
                  style: TextStyle(color: FxColors.dark)),
            ),
          ]),
        ),
        const SectionTitle('Selecciona tu farmacia'),
        Container(
          decoration: cardDecoration(),
          child: Column(children: [
            for (final p in pharmacies)
              ListTile(
                enabled: p.verified,
                onTap: () => setState(() {
                  _selected = p;
                  _error = null;
                }),
                leading: Icon(
                  _selected?.id == p.id
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: _selected?.id == p.id ? FxColors.maroon : FxColors.grey,
                ),
                title: Text(p.name),
                subtitle: Text(p.verified ? p.address : 'Afiliación en proceso'),
              ),
          ]),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _code,
          keyboardType: TextInputType.number,
          maxLength: 6,
          obscureText: true,
          decoration: fieldDecoration('Código de acceso', icon: Icons.lock_outline)
              .copyWith(counterText: '', errorText: _error),
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
        ),
        const SizedBox(height: 6),
        const Text('Demo: cualquier código de 6 dígitos es válido.',
            style: TextStyle(fontSize: 12, color: FxColors.grey)),
        const SizedBox(height: 20),
        FilledButton(onPressed: _enter, child: const Text('Ingresar al panel')),
      ]),
    );
  }
}
