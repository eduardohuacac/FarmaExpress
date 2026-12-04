import 'package:material_ui/material_ui.dart';
import '../data.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late final List<AppNotification> _items = AppState.instance.notifications;
  late final Set<AppNotification> _unread = {
    for (final n in _items)
      if (!n.read) n
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance
        .addPostFrameCallback((_) => AppState.instance.markAllRead());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notificaciones')),
      body: _items.isEmpty
          ? const EmptyState(
              icon: Icons.notifications_none,
              title: 'Sin notificaciones',
              subtitle: 'Aquí verás el estado de tus recetas y reservas.')
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              itemCount: _items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final n = _items[i];
                final isNew = _unread.contains(n);
                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration:
                      cardDecoration(color: isNew ? FxColors.light : Colors.white),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    CircleAvatar(
                      backgroundColor: isNew ? FxColors.maroon : FxColors.light,
                      child: Icon(n.icon,
                          color: isNew ? Colors.white : FxColors.maroon, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(n.title,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: FxColors.dark)),
                            const SizedBox(height: 2),
                            Text(n.body,
                                style: const TextStyle(
                                    fontSize: 13, color: FxColors.dark)),
                            const SizedBox(height: 4),
                            Text('${relativeDay(n.date)} · ${hhmm(n.date)}',
                                style: const TextStyle(
                                    fontSize: 11.5, color: FxColors.grey)),
                          ]),
                    ),
                  ]),
                );
              },
            ),
    );
  }
}
