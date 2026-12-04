import 'package:material_ui/material_ui.dart';
import '../data.dart';
import '../theme.dart';

/// Texto, color e ícono de cada estado de reserva (cliente y farmacia).
(String, Color, IconData) statusInfo(ReservationStatus s) => switch (s) {
      ReservationStatus.porValidar =>
        ('Receta en validación', FxColors.amber, Icons.hourglass_top),
      ReservationStatus.lista =>
        ('Lista para recoger', FxColors.green, Icons.storefront),
      ReservationStatus.recogida =>
        ('Entregada', FxColors.grey, Icons.done_all),
      ReservationStatus.cancelada =>
        ('Cancelada', FxColors.red, Icons.cancel_outlined),
      ReservationStatus.rechazada =>
        ('Receta observada', FxColors.red, Icons.report_gmailerrorred),
    };
