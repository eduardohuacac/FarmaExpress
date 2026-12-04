import 'package:material_ui/material_ui.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import '../screens/profile.dart';
import 'assistant_chat.dart';
import 'assistant_service.dart';

/// Módulo "Asistencia y recomendaciones": punto de entrada al agente FarmIA.
class AssistanceScreen extends StatefulWidget {
  const AssistanceScreen({super.key});
  @override
  State<AssistanceScreen> createState() => _AssistanceScreenState();
}

class _AssistanceScreenState extends State<AssistanceScreen> {
  String _who = 'me';

  static const _quick = [
    ('Dolor de cabeza', 'Tengo dolor de cabeza desde esta mañana.'),
    ('Tos con flema', 'Tengo tos con flema desde hace 2 días, sin fiebre.'),
    ('Alergia', 'Tengo estornudos, picazón en la nariz y ojos llorosos.'),
    ('Acidez', 'Siento acidez y ardor en el estómago después de comer.'),
    ('Diarrea', 'Tengo diarrea desde ayer.'),
    ('Fiebre', 'Tengo fiebre de 38 °C.'),
  ];

  void _open(BuildContext context, {String? initial}) {
    final s = AppState.instance;
    String label;
    String? age;
    String? allergies;
    if (_who == 'me') {
      label = 'Para mí';
    } else {
      final c = s.children.firstWhere((c) => c.id == _who,
          orElse: () => s.children.first);
      label = '${c.name} (${c.relation.toLowerCase()})';
      age = c.ageLabel;
      allergies = c.allergies;
    }
    go(
        context,
        AssistantChatScreen(
            patientLabel: label,
            age: age,
            allergies: allergies,
            initialMessage: initial));
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.instance;
    return Scaffold(
      appBar: AppBar(title: const Text('Asistencia y recomendaciones')),
      body: ListenableBuilder(
        listenable: s,
        builder: (context, _) {
          if (_who != 'me' && !s.children.any((c) => c.id == _who)) _who = 'me';
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: heroDecoration(),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14)),
                          child: const Icon(Icons.auto_awesome,
                              color: FxColors.maroon),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('FarmIA',
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800)),
                                Text('Tu asistente de orientación',
                                    style: TextStyle(color: FxColors.pink)),
                              ]),
                        ),
                      ]),
                      const SizedBox(height: 12),
                      const Text(
                          'Cuéntame tu malestar y te sugiero productos de venta libre del catálogo. Si hace falta, te digo a qué especialista acudir.',
                          style: TextStyle(color: Colors.white, height: 1.4)),
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: FxColors.maroon,
                            minimumSize: const Size.fromHeight(46)),
                        onPressed: () => _open(context),
                        icon: const Icon(Icons.chat_bubble_outline),
                        label: const Text('Iniciar conversación'),
                      ),
                    ]),
              ),
              if (!FarmiaService.isConfigured)
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: cardDecoration(color: FxColors.cream),
                  child: const Text(
                      'Configuración pendiente: pega la URL del webhook de n8n en lib/assistant/assistant_config.dart.',
                      style: TextStyle(fontSize: 12.5, color: FxColors.dark)),
                ),
              const SectionTitle('¿Para quién es la consulta?'),
              Wrap(spacing: 8, runSpacing: 8, children: [
                ChoiceChip(
                  label: const Text('Para mí'),
                  selected: _who == 'me',
                  onSelected: (_) => setState(() => _who = 'me'),
                ),
                for (final c in s.children)
                  ChoiceChip(
                    label: Text('${c.name} · ${c.ageLabel}'),
                    selected: _who == c.id,
                    onSelected: (_) => setState(() => _who = c.id),
                  ),
              ]),
              const SizedBox(height: 6),
              const Text(
                  'Si eliges un familiar, FarmIA recibe su edad y alergias para orientar mejor.',
                  style: TextStyle(fontSize: 12, color: FxColors.grey)),
              const SectionTitle('Consultas frecuentes'),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final (label, text) in _quick)
                  ActionChip(
                    avatar: const Icon(Icons.bolt, size: 16, color: FxColors.maroon),
                    label: Text(label),
                    onPressed: () => _open(context, initial: text),
                  ),
              ]),
              const SectionTitle('Qué hace FarmIA'),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: cardDecoration(),
                child: const Column(children: [
                  _Can(true, 'Sugiere productos de venta libre según tu malestar'),
                  _Can(true, 'Explica para qué sirve un producto y sus precauciones'),
                  _Can(true, 'Detecta señales de alarma y te deriva al especialista'),
                  _Can(true, 'Resuelve dudas sobre reservas y recetas'),
                  _Can(false, 'No receta antibióticos ni medicamentos con receta'),
                  _Can(false, 'No diagnostica ni reemplaza la consulta médica'),
                ]),
              ),
              const SectionTitle('Otras formas de ayuda'),
              Container(
                decoration: cardDecoration(),
                child: Column(children: [
                  ListTile(
                    leading: const Icon(Icons.medical_services_outlined,
                        color: FxColors.maroon),
                    title: const Text('Hablar con un químico-farmacéutico'),
                    subtitle: const Text('Por WhatsApp, en horario de atención'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => toast(context, 'Conectando con un químico-farmacéutico…'),
                  ),
                  ListTile(
                    leading: const Icon(Icons.emergency_outlined, color: FxColors.red),
                    title: const Text('Emergencias'),
                    subtitle: const Text('Llama al 106 (SAMU)'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => toast(context, 'Llamando al 106…'),
                  ),
                  ListTile(
                    leading: const Icon(Icons.quiz_outlined, color: FxColors.maroon),
                    title: const Text('Preguntas frecuentes'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => go(context, const FaqScreen()),
                  ),
                ]),
              ),
              const Disclaimer(),
            ],
          );
        },
      ),
    );
  }
}

class _Can extends StatelessWidget {
  final bool yes;
  final String text;
  const _Can(this.yes, this.text);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Icon(yes ? Icons.check_circle : Icons.block,
              size: 18, color: yes ? FxColors.green : FxColors.red),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13.5))),
        ]),
      );
}
