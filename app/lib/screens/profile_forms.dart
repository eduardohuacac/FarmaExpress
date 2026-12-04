import 'package:material_ui/material_ui.dart';
import '../data.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';

class ProfileEditScreen extends StatefulWidget {
  const ProfileEditScreen({super.key});
  @override
  State<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends State<ProfileEditScreen> {
  final _form = GlobalKey<FormState>();
  late final UserProfile _p = AppState.instance.profile!;
  late final _first = TextEditingController(text: _p.firstName);
  late final _last = TextEditingController(text: _p.lastName);
  late final _phone = TextEditingController(text: _p.phone);
  late final _email = TextEditingController(text: _p.email);
  late final _dni = TextEditingController(text: _p.dni);
  late final _address = TextEditingController(text: _p.address);
  late String _district = _p.district;

  @override
  void dispose() {
    for (final c in [_first, _last, _phone, _email, _dni, _address]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    AppState.instance.updateProfile(UserProfile(
      firstName: _first.text.trim(),
      lastName: _last.text.trim(),
      phone: _phone.text.trim(),
      email: _email.text.trim(),
      dni: _dni.text.trim(),
      district: _district,
      address: _address.text.trim(),
    ));
    Navigator.of(context).pop();
    toast(context, 'Perfil actualizado');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Editar perfil')),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(20), children: [
          TextFormField(
            controller: _first,
            textCapitalization: TextCapitalization.words,
            decoration: fieldDecoration('Nombres', icon: Icons.person_outline),
            validator: (v) =>
                (v ?? '').trim().length < 2 ? 'Ingresa tu nombre' : null,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _last,
            textCapitalization: TextCapitalization.words,
            decoration: fieldDecoration('Apellidos', icon: Icons.badge_outlined),
            validator: (v) =>
                (v ?? '').trim().length < 2 ? 'Ingresa tus apellidos' : null,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            maxLength: 9,
            decoration: fieldDecoration('Celular', icon: Icons.phone_iphone)
                .copyWith(prefixText: '+51  ', counterText: ''),
            validator: (v) => RegExp(r'^9\d{8}$').hasMatch((v ?? '').trim())
                ? null
                : 'Celular de 9 dígitos que empiece con 9',
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: fieldDecoration('Correo', icon: Icons.mail_outline),
            validator: (v) {
              final t = (v ?? '').trim();
              if (t.isEmpty) return null;
              return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t)
                  ? null
                  : 'Correo no válido';
            },
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _dni,
            keyboardType: TextInputType.number,
            maxLength: 8,
            decoration: fieldDecoration('DNI (opcional)', icon: Icons.credit_card)
                .copyWith(counterText: ''),
            validator: (v) {
              final t = (v ?? '').trim();
              if (t.isEmpty) return null;
              return RegExp(r'^\d{8}$').hasMatch(t) ? null : 'El DNI tiene 8 dígitos';
            },
          ),
          const SizedBox(height: 14),
          PickerField(
            label: 'Distrito',
            value: _district,
            options: districts,
            icon: Icons.place_outlined,
            onChanged: (v) => setState(() => _district = v),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _address,
            decoration: fieldDecoration('Dirección de referencia (opcional)',
                icon: Icons.home_outlined),
          ),
          const SizedBox(height: 24),
          FilledButton(onPressed: _save, child: const Text('Guardar cambios')),
        ]),
      ),
    );
  }
}

class ChildFormScreen extends StatefulWidget {
  final Child? child;
  const ChildFormScreen({super.key, this.child});
  @override
  State<ChildFormScreen> createState() => _ChildFormScreenState();
}

class _ChildFormScreenState extends State<ChildFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.child?.name ?? '');
  late final _weight = TextEditingController(
      text: widget.child?.weightKg?.toStringAsFixed(1) ?? '');
  late final _allergies =
      TextEditingController(text: widget.child?.allergies ?? '');
  late final _notes = TextEditingController(text: widget.child?.notes ?? '');
  DateTime? _birth;
  late String _relation = widget.child?.relation ?? 'Hijo/a';

  bool get _editing => widget.child != null;

  @override
  void initState() {
    super.initState();
    _birth = widget.child?.birthDate;
  }

  @override
  void dispose() {
    for (final c in [_name, _weight, _allergies, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _birth ?? DateTime(now.year - 3, now.month, now.day),
      firstDate: DateTime(now.year - 110),
      lastDate: now,
      helpText: 'Fecha de nacimiento',
    );
    if (d != null) setState(() => _birth = d);
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    if (_birth == null) {
      toast(context, 'Selecciona la fecha de nacimiento');
      return;
    }
    final s = AppState.instance;
    s.saveChild(Child(
      id: widget.child?.id ?? s.newId(),
      name: _name.text.trim(),
      relation: _relation,
      birthDate: _birth!,
      weightKg: double.tryParse(_weight.text.trim().replaceAll(',', '.')),
      allergies: _allergies.text.trim(),
      notes: _notes.text.trim(),
    ));
    Navigator.of(context).pop();
    toast(context, _editing ? 'Datos actualizados' : 'Familiar registrado');
  }

  Future<void> _delete() async {
    final ok = await confirmDialog(context, 'Eliminar',
        '¿Eliminar a ${widget.child!.name} de tu perfil?',
        ok: 'Eliminar', danger: true);
    if (!ok || !mounted) return;
    AppState.instance.removeChild(widget.child!.id);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? 'Editar familiar' : 'Registrar familiar'),
        actions: [
          if (_editing)
            IconButton(
                tooltip: 'Eliminar',
                onPressed: _delete,
                icon: const Icon(Icons.delete_outline)),
        ],
      ),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(20), children: [
          TextFormField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: fieldDecoration('Nombre', icon: Icons.person_outline),
            validator: (v) =>
                (v ?? '').trim().isEmpty ? 'Ingresa el nombre' : null,
          ),
          const SizedBox(height: 14),
          PickerField(
            label: 'Parentesco',
            value: _relation,
            options: relations,
            icon: Icons.family_restroom,
            onChanged: (v) => setState(() => _relation = v),
          ),
          const SizedBox(height: 14),
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: _pickDate,
            child: InputDecorator(
              decoration: fieldDecoration('Fecha de nacimiento',
                  icon: Icons.cake_outlined),
              child: Text(_birth == null
                  ? 'Seleccionar'
                  : '${ddmmyyyy(_birth!)}  ·  ${Child(id: '', name: '', birthDate: _birth!).ageLabel}'),
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _weight,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: fieldDecoration('Peso en kg (opcional)',
                icon: Icons.monitor_weight_outlined),
            validator: (v) {
              final t = (v ?? '').trim();
              if (t.isEmpty) return null;
              final w = double.tryParse(t.replaceAll(',', '.'));
              return (w == null || w <= 0 || w > 250) ? 'Peso no válido' : null;
            },
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _allergies,
            decoration: fieldDecoration('Alergias a medicamentos',
                icon: Icons.warning_amber_rounded, hint: 'Ej.: penicilina'),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _notes,
            maxLines: 3,
            decoration: fieldDecoration('Notas (opcional)',
                icon: Icons.notes, hint: 'Ej.: hipertensión, asma'),
          ),
          const SizedBox(height: 10),
          const Text(
              'Estos datos ayudan al químico-farmacéutico a validar las recetas.',
              style: TextStyle(fontSize: 12, color: FxColors.grey)),
          const SizedBox(height: 20),
          FilledButton(
              onPressed: _save,
              child: Text(_editing ? 'Guardar cambios' : 'Registrar')),
        ]),
      ),
    );
  }
}
