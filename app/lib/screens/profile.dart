import 'package:material_ui/material_ui.dart';
import '../data.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'pharmacy_detail.dart';
import 'profile_forms.dart';
import '../pharmacy/pharmacy_login.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  void _info(BuildContext context, String title, String body) =>
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(title),
          content: SingleChildScrollView(child: Text(body)),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Entendido')),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final s = AppState.instance;
    return Scaffold(
      appBar: AppBar(title: const Text('Mi perfil')),
      body: ListenableBuilder(
        listenable: s,
        builder: (context, _) {
          final p = s.profile!;
          final favs = pharmacies.where(s.isFavorite).toList();
          final done = s.reservations
              .where((r) => r.status == ReservationStatus.recogida)
              .length;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: heroDecoration(),
                child: Column(children: [
                  Row(children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: FxColors.pink,
                      child: Text(p.initials,
                          style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: FxColors.dark)),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p.fullName,
                                style: const TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white)),
                            Text('+51 ${p.phone}',
                                style: const TextStyle(color: FxColors.light)),
                            Text('${p.district}, Cusco',
                                style: const TextStyle(color: FxColors.light)),
                          ]),
                    ),
                    IconButton(
                      tooltip: 'Editar perfil',
                      onPressed: () => go(context, const ProfileEditScreen()),
                      icon: const Icon(Icons.edit_outlined, color: Colors.white),
                    ),
                  ]),
                  const SizedBox(height: 14),
                  Row(children: [
                    _stat('${s.children.length}', 'Familiares'),
                    _stat('$done', 'Compras'),
                    _stat('${favs.length}', 'Favoritas'),
                  ]),
                ]),
              ),
              SectionTitle('Mi familia',
                  trailing: TextButton.icon(
                    onPressed: () => go(context, const ChildFormScreen()),
                    icon: const Icon(Icons.add),
                    label: const Text('Agregar'),
                  )),
              if (s.children.isEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: cardDecoration(),
                  child: const Text(
                      'Registra a tus familiares para que sus datos aparezcan al validar recetas.',
                      style: TextStyle(color: FxColors.grey)),
                ),
              for (final c in s.children)
                InkWell(
                  borderRadius: cardRadius,
                  onTap: () => go(context, ChildFormScreen(child: c)),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: cardDecoration(),
                    child: Row(children: [
                      const CircleAvatar(
                        backgroundColor: FxColors.light,
                        child: Icon(Icons.person_outline, color: FxColors.maroon),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${c.name} · ${c.relation} · ${c.ageLabel}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: FxColors.dark)),
                              Text(
                                  [
                                    if (c.weightKg != null)
                                      'Peso: ${c.weightKg!.toStringAsFixed(1)} kg',
                                    'Alergias: ${c.allergies.isEmpty ? 'no registradas' : c.allergies}',
                                  ].join(' · '),
                                  style: const TextStyle(
                                      fontSize: 12.5, color: FxColors.grey)),
                            ]),
                      ),
                      const Icon(Icons.edit_outlined,
                          size: 20, color: FxColors.grey),
                    ]),
                  ),
                ),
              const SectionTitle('Farmacias favoritas'),
              if (favs.isEmpty)
                const Text('Toca el corazón de una farmacia para guardarla aquí.',
                    style: TextStyle(color: FxColors.grey))
              else
                Container(
                  decoration: cardDecoration(),
                  child: Column(children: [
                    for (final f in favs)
                      ListTile(
                        leading: const Icon(Icons.favorite, color: FxColors.maroon),
                        title: Text(f.name),
                        subtitle: Text('${f.distanceKm.toStringAsFixed(1)} km · ${f.hoursLabel}'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => go(context, PharmacyDetailScreen(f)),
                      ),
                  ]),
                ),
              const SectionTitle('Preferencias'),
              Container(
                decoration: cardDecoration(),
                child: Column(children: [
                  SwitchListTile(
                    value: s.notifWhatsapp,
                    onChanged: (v) => s.update(() => s.notifWhatsapp = v),
                    secondary: const Icon(Icons.chat_outlined,
                        color: FxColors.maroon),
                    title: const Text('Avisos por WhatsApp'),
                    subtitle: const Text('Estado de la receta y de la reserva'),
                  ),
                  SwitchListTile(
                    value: s.notifReminders,
                    onChanged: (v) => s.update(() => s.notifReminders = v),
                    secondary: const Icon(Icons.alarm, color: FxColors.maroon),
                    title: const Text('Recordatorios de recojo'),
                    subtitle: const Text('10 minutos antes de la hora límite'),
                  ),
                  SwitchListTile(
                    value: s.notifPromos,
                    onChanged: (v) => s.update(() => s.notifPromos = v),
                    secondary: const Icon(Icons.local_offer_outlined,
                        color: FxColors.maroon),
                    title: const Text('Novedades y consejos'),
                    subtitle: const Text('Consejos de salud y novedades'),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
                    child: PickerField(
                      label: 'Método de pago preferido',
                      value: s.paymentMethod,
                      options: AppState.paymentMethods,
                      icon: Icons.payments_outlined,
                      onChanged: (v) => s.update(() => s.paymentMethod = v),
                    ),
                  ),
                ]),
              ),
              const SectionTitle('Ayuda y legal'),
              Container(
                decoration: cardDecoration(),
                child: Column(children: [
                  ListTile(
                    leading: const Icon(Icons.storefront_outlined,
                        color: FxColors.maroon),
                    title: const Text('Entrar como farmacia (demo)'),
                    subtitle: const Text('Panel para farmacias afiliadas'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => go(context, const PharmacyLoginScreen()),
                  ),
                  ListTile(
                    leading:
                        const Icon(Icons.quiz_outlined, color: FxColors.maroon),
                    title: const Text('Preguntas frecuentes'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => go(context, const FaqScreen()),
                  ),
                  ListTile(
                    leading: const Icon(Icons.support_agent,
                        color: FxColors.maroon),
                    title: const Text('Hablar con soporte'),
                    subtitle: const Text('WhatsApp Business · 7:00 a 23:00'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => toast(context, 'Abriendo chat de soporte…'),
                  ),
                  ListTile(
                    leading: const Icon(Icons.privacy_tip_outlined,
                        color: FxColors.maroon),
                    title: const Text('Política de privacidad'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _info(context, 'Política de privacidad',
                        'Tus datos personales, los de tus familiares y las imágenes de recetas se usan solo para validar y gestionar tus reservas.\n\n• Se almacenan cifrados.\n• Solo el químico-farmacéutico de la farmacia elegida ve tu receta.\n• No se comparten con terceros sin tu consentimiento.\n• Puedes solicitar la eliminación de tus datos en cualquier momento.'),
                  ),
                  ListTile(
                    leading:
                        const Icon(Icons.info_outline, color: FxColors.maroon),
                    title: const Text('Acerca de FarmaExpress'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _info(context, 'FarmaExpress',
                        'Marketplace que conecta a las personas con farmacias verificadas del Cusco. Inicia en Wanchaq y crecerá a toda la ciudad.\n\nVersión 1.1 (MVP). OCR, mapas y base de datos se simulan en esta versión.'),
                  ),
                ]),
              ),
              const SizedBox(height: 18),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                    foregroundColor: FxColors.red,
                    side: BorderSide(color: FxColors.red)),
                onPressed: () async {
                  final ok = await confirmDialog(
                      context, 'Cerrar sesión', '¿Deseas salir de tu cuenta?',
                      ok: 'Cerrar sesión', danger: true);
                  if (ok) s.logout();
                },
                icon: const Icon(Icons.logout),
                label: const Text('Cerrar sesión'),
              ),
              const Disclaimer(),
            ],
          );
        },
      ),
    );
  }

  Widget _stat(String value, String label) => Expanded(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14)),
          child: Column(children: [
            Text(value,
                style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Colors.white)),
            Text(label,
                style: const TextStyle(fontSize: 12, color: FxColors.light)),
          ]),
        ),
      );
}

class FaqScreen extends StatelessWidget {
  const FaqScreen({super.key});
  static const _faq = [
    ('¿Cuánto cuesta usar FarmaExpress?',
        'Buscar y reservar es gratis para los usuarios. Solo pagas el precio de los productos en la farmacia al recogerlos.'),
    ('¿Cómo se valida mi receta?',
        'La app lee la receta (OCR) y luego el químico-farmacéutico de la farmacia la revisa. Normalmente toma menos de 15 minutos.'),
    ('¿Qué es la Validación Express?',
        'Para productos de venta libre no se necesita receta: la reserva se aprueba al instante.'),
    ('¿Cuánto tiempo tengo para recoger?',
        'Tu reserva se guarda hasta 2 horas (o hasta el cierre de la farmacia). Si la farmacia está cerrada, podrás recogerla al día siguiente desde su apertura.'),
    ('¿Puedo cancelar una reserva?',
        'Sí, desde "Mis reservas" antes de recogerla. Los productos se liberan para otros usuarios.'),
    ('¿Las farmacias son confiables?',
        'Solo trabajamos con farmacias con licencia sanitaria vigente. Las verificadas muestran el sello «Plataforma Verificada».'),
    ('¿Hacen delivery?',
        'Aún no. El recojo en farmacia es la modalidad inicial; el delivery llegará en una siguiente etapa.'),
  ];
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Preguntas frecuentes')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            for (final (q, a) in _faq)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: cardDecoration(),
                child: ExpansionTile(
                  shape: const Border(),
                  collapsedShape: const Border(),
                  title: Text(q,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, color: FxColors.dark)),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  children: [Text(a, style: const TextStyle(height: 1.4))],
                ),
              ),
          ],
        ),
      );
}
