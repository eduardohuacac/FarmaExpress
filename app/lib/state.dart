import 'dart:math';
import 'package:material_ui/material_ui.dart';
import 'data.dart';
import 'ocr/ocr_service.dart';

/// Estado global de la app (en memoria; aún sin base de datos).
/// El lado cliente y el lado farmacia comparten este mismo estado,
/// así una reserva hecha como cliente aparece en el panel de la farmacia.
class AppState extends ChangeNotifier {
  AppState._() {
    _seedPharmacyActivity();
  }
  static final instance = AppState._();

  /// Comisión referencial de FarmaExpress por venta concretada.
  static const commissionRate = 0.10;
  static const premiumFee = 50.0;

  // ── Sesión cliente ──
  bool loggedIn = false;
  UserProfile? profile;
  final List<Child> children = [];
  final Set<String> favorites = {};

  // ── Sesión farmacia ──
  Pharmacy? staffPharmacy;

  // ── Preferencias ──
  bool notifWhatsapp = true;
  bool notifReminders = true;
  bool notifPromos = false;
  String paymentMethod = 'Efectivo en farmacia';
  static const paymentMethods = [
    'Efectivo en farmacia',
    'Yape / Plin',
    'Tarjeta en farmacia',
  ];

  // ── Carrito (una farmacia a la vez) ──
  Pharmacy? cartPharmacy;
  final List<CartItem> cart = [];

  // ── Reservas, notificaciones y reseñas ──
  final List<Reservation> _reservations = [];
  final List<AppNotification> _notifications = [];
  final Map<String, List<Review>> _userReviews = {};

  void update(VoidCallback fn) {
    fn();
    notifyListeners();
  }

  // ───────── Sesión cliente ─────────

  bool isKnownPhone(String phone) => profile != null && profile!.phone == phone;

  void login() {
    loggedIn = true;
    notifyListeners();
  }

  void register(UserProfile p) {
    profile = p;
    children.clear();
    favorites.clear();
    _reservations.removeWhere((r) => r.mine);
    _notifications
      ..clear()
      ..add(AppNotification(
          '¡Bienvenida/o a FarmaExpress!',
          'Registra a tus familiares en tu perfil para agilizar la validación de recetas.',
          Icons.celebration_outlined,
          DateTime.now()));
    loggedIn = true;
    notifyListeners();
  }

  void loginDemo() {
    final now = DateTime.now();
    profile = UserProfile(
      firstName: 'Carolina',
      lastName: 'Quispe',
      phone: '984123456',
      email: 'carolina.quispe@correo.pe',
      district: 'Wanchaq',
      address: 'Urb. Santa Mónica, calle Los Olivos 120',
    );
    children
      ..clear()
      ..addAll([
        Child(
            id: 'c1',
            name: 'Mateo',
            relation: 'Hijo/a',
            birthDate: DateTime(now.year - 4, now.month, 1),
            weightKg: 17,
            allergies: 'Ninguna'),
        Child(
            id: 'c2',
            name: 'Rosa',
            relation: 'Padre / Madre',
            birthDate: DateTime(now.year - 63, 3, 12),
            weightKg: 64,
            allergies: 'Penicilina',
            notes: 'Hipertensión, toma losartán'),
      ]);
    favorites
      ..clear()
      ..addAll(['p3', 'p1']);
    _reservations.removeWhere((r) => r.mine);
    _userReviews.clear();
    final p1 = pharmacyById('p1'), p3 = pharmacyById('p3');
    Reservation past(String code, Pharmacy p, List<CartItem> items,
        String patient, int daysAgo, bool rx, int stars) {
      final t = now.subtract(Duration(days: daysAgo, hours: 2));
      return Reservation(
        code: code,
        pharmacy: p,
        items: items,
        patient: patient,
        clientName: 'Carolina Quispe',
        clientPhone: '984123456',
        mine: true,
        createdAt: t,
        pickupFrom: t,
        pickupBefore: t.add(const Duration(hours: 2)),
        requiresRx: rx,
        status: ReservationStatus.recogida,
      )
        ..closedAt = t.add(const Duration(minutes: 40))
        ..rating = stars;
    }

    _reservations.addAll([
      past('FX-3310', p3, [
        CartItem(offerAt(p3, medicineById('m31'))!, 1),
        CartItem(offerAt(p3, medicineById('m38'))!, 1),
      ], 'Rosa', 26, true, 4),
      past('FX-2841', p1, [CartItem(offerAt(p1, medicineById('m01'))!, 1)],
          'Mateo', 9, false, 5),
    ]);
    _notifications
      ..clear()
      ..addAll([
        AppNotification('Es momento de reponer el losartán de Rosa',
            'Tu última compra fue hace 26 días. ¿Quieres reservar otra vez?',
            Icons.event_repeat, now.subtract(const Duration(hours: 5))),
        AppNotification('Reserva FX-2841 entregada',
            'Gracias por calificar a Botica Santa Rosa.', Icons.done_all,
            now.subtract(const Duration(days: 9)),
            read: true),
      ]);
    loggedIn = true;
    notifyListeners();
  }

  void logout() {
    loggedIn = false;
    cart.clear();
    cartPharmacy = null;
    notifyListeners();
  }

  void updateProfile(UserProfile p) {
    profile = p;
    notifyListeners();
  }

  // ───────── Sesión farmacia ─────────

  void loginPharmacy(Pharmacy p) {
    staffPharmacy = p;
    notifyListeners();
  }

  void logoutPharmacy() {
    staffPharmacy = null;
    notifyListeners();
  }

  // ───────── Familia ─────────

  void saveChild(Child c) {
    final i = children.indexWhere((x) => x.id == c.id);
    if (i >= 0) {
      children[i] = c;
    } else {
      children.add(c);
    }
    notifyListeners();
  }

  void removeChild(String id) {
    children.removeWhere((c) => c.id == id);
    notifyListeners();
  }

  String newId() => 'id${DateTime.now().microsecondsSinceEpoch}';

  // ───────── Favoritos ─────────

  bool isFavorite(Pharmacy p) => favorites.contains(p.id);

  void toggleFavorite(Pharmacy p) {
    if (!favorites.remove(p.id)) favorites.add(p.id);
    notifyListeners();
  }

  // ───────── Carrito ─────────

  int get cartCount => cart.fold(0, (a, i) => a + i.qty);
  double get cartTotal => cart.fold(0.0, (a, i) => a + i.subtotal);
  bool get cartNeedsRx => cart.any((i) => i.offer.medicine.requiresRx);

  bool canAddFrom(Pharmacy p) =>
      cart.isEmpty || cartPharmacy == null || cartPharmacy!.id == p.id;

  int qtyInCart(Offer o) {
    if (cartPharmacy?.id != o.pharmacy.id) return 0;
    for (final i in cart) {
      if (i.offer.medicine.id == o.medicine.id) return i.qty;
    }
    return 0;
  }

  void setQty(Offer o, int qty) {
    if (!canAddFrom(o.pharmacy)) clearCart(notify: false);
    cartPharmacy = o.pharmacy;
    final i = cart.indexWhere((x) => x.offer.medicine.id == o.medicine.id);
    final q = qty.clamp(0, o.maxQty);
    if (q == 0) {
      if (i >= 0) cart.removeAt(i);
    } else if (i >= 0) {
      cart[i].qty = q;
    } else {
      cart.add(CartItem(o, q));
    }
    if (cart.isEmpty) cartPharmacy = null;
    notifyListeners();
  }

  void clearCart({bool notify = true}) {
    cart.clear();
    cartPharmacy = null;
    if (notify) notifyListeners();
  }

  // ───────── Reservas (cliente) ─────────

  List<Reservation> get _mine => _reservations.where((r) => r.mine).toList()
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  List<Reservation> get reservations => _mine;
  List<Reservation> get activeReservations => _mine
      .where((r) =>
          r.status == ReservationStatus.lista ||
          r.status == ReservationStatus.porValidar)
      .toList();
  List<Reservation> get pastReservations => _mine
      .where((r) =>
          r.status != ReservationStatus.lista &&
          r.status != ReservationStatus.porValidar)
      .toList();

  (DateTime, DateTime) _pickupWindow(Pharmacy p, DateTime now) {
    if (p.isOpenAt(now)) {
      var before = now.add(const Duration(hours: 2));
      if (!p.is24h) {
        final close = DateTime(now.year, now.month, now.day, p.closeHour);
        if (before.isAfter(close)) before = close;
      }
      return (now, before);
    }
    final today = DateTime(now.year, now.month, now.day, p.openHour);
    final from =
        now.hour < p.openHour ? today : today.add(const Duration(days: 1));
    return (from, from.add(const Duration(hours: 3)));
  }

  Reservation createReservation(String patient) {
    final p = cartPharmacy!;
    final now = DateTime.now();
    final (from, before) = _pickupWindow(p, now);
    final rx = cartNeedsRx;
    final r = Reservation(
      code: _newCode(),
      pharmacy: p,
      items: [for (final i in cart) CartItem(i.offer, i.qty)],
      patient: patient,
      clientName: profile?.fullName ?? 'Cliente',
      clientPhone: profile?.phone ?? '',
      mine: true,
      createdAt: now,
      pickupFrom: from,
      pickupBefore: before,
      requiresRx: rx,
      status: rx ? ReservationStatus.porValidar : ReservationStatus.lista,
    );
    _reservations.add(r);
    if (rx) {
      _notify('Receta enviada a ${p.name}',
          'El químico-farmacéutico revisará la receta de $patient. Te avisaremos al aprobarla.',
          Icons.hourglass_top);
    } else {
      _notify('Reserva ${r.code} confirmada',
          'Recógela en ${p.name} ${relativeDay(from).toLowerCase()} antes de las ${hhmm(before)}.',
          Icons.qr_code_2);
    }
    clearCart(notify: false);
    notifyListeners();
    return r;
  }

  String _newCode() {
    final used = {for (final r in _reservations) r.code};
    final rnd = Random();
    var c = '';
    do {
      c = 'FX-${1000 + rnd.nextInt(9000)}';
    } while (used.contains(c));
    return c;
  }

  void cancelReservation(Reservation r) {
    r.status = ReservationStatus.cancelada;
    r.closedAt = DateTime.now();
    if (r.mine) {
      _notify('Reserva ${r.code} cancelada',
          'Liberamos los productos en ${r.pharmacy.name}.', Icons.cancel_outlined);
    }
    notifyListeners();
  }

  void markPicked(Reservation r) {
    r.status = ReservationStatus.recogida;
    r.closedAt = DateTime.now();
    if (r.mine) {
      _notify('Reserva ${r.code} entregada',
          '¡Gracias por usar FarmaExpress! Cuéntanos cómo te atendieron.',
          Icons.done_all);
    }
    notifyListeners();
  }

  void rate(Reservation r, int stars, String comment) {
    r.rating = stars;
    final author = profile == null
        ? 'Usuario'
        : '${profile!.firstName} ${profile!.lastName.isNotEmpty ? '${profile!.lastName[0]}.' : ''}';
    _userReviews.putIfAbsent(r.pharmacy.id, () => []).insert(
        0,
        Review(author, stars,
            comment.trim().isEmpty ? 'Reserva ${r.code} sin comentarios.' : comment.trim(),
            DateTime.now()));
    notifyListeners();
  }

  int reorder(Reservation r) {
    clearCart(notify: false);
    var added = 0;
    for (final i in r.items) {
      final o = offerAt(r.pharmacy, i.offer.medicine);
      if (o != null && o.canReserve) {
        cartPharmacy = r.pharmacy;
        cart.add(CartItem(o, i.qty.clamp(1, o.maxQty)));
        added++;
      }
    }
    notifyListeners();
    return added;
  }

  // ───────── Reservas (farmacia) ─────────

  List<Reservation> reservationsAt(Pharmacy p) =>
      _reservations.where((r) => r.pharmacy.id == p.id).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<Reservation> byStatus(Pharmacy p, ReservationStatus s) =>
      reservationsAt(p).where((r) => r.status == s).toList();

  Reservation? findByCode(Pharmacy p, String code) {
    final c = code.trim().toUpperCase().replaceAll(' ', '');
    final norm = c.startsWith('FX-') ? c : 'FX-$c';
    for (final r in reservationsAt(p)) {
      if (r.code == norm) return r;
    }
    return null;
  }

  void approve(Reservation r) {
    final (from, before) = _pickupWindow(r.pharmacy, DateTime.now());
    r.pickupFrom = from;
    r.pickupBefore = before;
    r.status = ReservationStatus.lista;
    final ocrId = r.ocrId;
    if (ocrId != null) OcrService.decide(ocrId, true).ignore();
    if (r.mine) {
      _notify('Receta aprobada · ${r.code}',
          'El químico-farmacéutico de ${r.pharmacy.name} aprobó la receta de ${r.patient}. Ya puedes recoger tu pedido.',
          Icons.verified_user_outlined);
    }
    notifyListeners();
  }

  void reject(Reservation r, String reason) {
    r.status = ReservationStatus.rechazada;
    r.rejectReason = reason;
    r.closedAt = DateTime.now();
    final ocrId = r.ocrId;
    if (ocrId != null) OcrService.decide(ocrId, false, note: reason).ignore();
    if (r.mine) {
      _notify('Receta observada · ${r.code}',
          '${r.pharmacy.name} no pudo validar la receta: $reason.',
          Icons.report_gmailerrorred);
    }
    notifyListeners();
  }

  // ───────── Inventario y perfil de farmacia ─────────

  // La disponibilidad NO se edita a mano: llega del sistema de la farmacia
  // (base de datos, Excel u otro) mediante la API de integración.
  final Map<String, DateTime> _lastSync = {};
  final Set<String> _syncing = {};

  DateTime lastSync(Pharmacy p) => _lastSync.putIfAbsent(
      p.id, () => DateTime.now().subtract(const Duration(minutes: 3)));
  bool isSyncing(Pharmacy p) => _syncing.contains(p.id);

  /// Simula una sincronización con el sistema de la farmacia:
  /// algunos productos cambian de estado según su stock real.
  Future<int> syncStock(Pharmacy p) async {
    _syncing.add(p.id);
    notifyListeners();
    await Future.delayed(const Duration(milliseconds: 1400));
    final rnd = Random();
    final stock = stockOf(p);
    var changed = 0;
    for (var k = 0; k < 2 + rnd.nextInt(3); k++) {
      final o = stock[rnd.nextInt(stock.length)];
      final next = Availability.values[rnd.nextInt(3)];
      if (next != o.availability) {
        o.availability = next;
        changed++;
      }
    }
    _lastSync[p.id] = DateTime.now();
    _syncing.remove(p.id);
    notifyListeners();
    return changed;
  }

  void setPrice(Offer o, double price) {
    o.price = price;
    notifyListeners();
  }

  // ───────── Métricas de farmacia ─────────

  List<Reservation> _delivered(Pharmacy p) =>
      byStatus(p, ReservationStatus.recogida);

  double salesOn(Pharmacy p, DateTime day) => _delivered(p)
      .where((r) => r.closedAt != null && sameDay(r.closedAt!, day))
      .fold(0.0, (a, r) => a + r.total);

  int deliveriesOn(Pharmacy p, DateTime day) => _delivered(p)
      .where((r) => r.closedAt != null && sameDay(r.closedAt!, day))
      .length;

  double salesThisMonth(Pharmacy p) {
    final now = DateTime.now();
    return _delivered(p)
        .where((r) =>
            r.closedAt != null &&
            r.closedAt!.year == now.year &&
            r.closedAt!.month == now.month)
        .fold(0.0, (a, r) => a + r.total);
  }

  int deliveriesThisMonth(Pharmacy p) {
    final now = DateTime.now();
    return _delivered(p)
        .where((r) =>
            r.closedAt != null &&
            r.closedAt!.year == now.year &&
            r.closedAt!.month == now.month)
        .length;
  }

  /// Ventas de los últimos [days] días, del más antiguo a hoy.
  List<(DateTime, double)> salesSeries(Pharmacy p, int days) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return [
      for (var i = days - 1; i >= 0; i--)
        (today.subtract(Duration(days: i)),
            salesOn(p, today.subtract(Duration(days: i))))
    ];
  }

  /// Productos más reservados en la farmacia.
  List<(Medicine, int)> topProducts(Pharmacy p, {int n = 5}) {
    final counts = <String, int>{};
    for (final r in reservationsAt(p)) {
      for (final i in r.items) {
        counts.update(i.offer.medicine.id, (v) => v + i.qty,
            ifAbsent: () => i.qty);
      }
    }
    final list = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return [for (final e in list.take(n)) (medicineById(e.key), e.value)];
  }

  /// Demanda que la farmacia pierde: productos que reservan en otras
  /// farmacias de la zona y que aquí están agotados o no se venden.
  List<(Medicine, int)> lostDemand(Pharmacy p, {int n = 5}) {
    final counts = <String, int>{};
    for (final r in _reservations) {
      if (r.pharmacy.id == p.id) continue;
      for (final i in r.items) {
        final here = offerAt(p, i.offer.medicine);
        if (here == null || here.availability == Availability.noDisponible) {
          counts.update(i.offer.medicine.id, (v) => v + i.qty,
              ifAbsent: () => i.qty);
        }
      }
    }
    final list = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return [for (final e in list.take(n)) (medicineById(e.key), e.value)];
  }

  // ───────── Reseñas ─────────

  List<Review> reviewsFor(Pharmacy p) =>
      [...?_userReviews[p.id], ...seedReviews(p.id)];

  double ratingFor(Pharmacy p) {
    final mine = _userReviews[p.id] ?? const <Review>[];
    if (mine.isEmpty) return p.rating;
    final sum = p.rating * p.reviewsCount + mine.fold(0, (a, r) => a + r.stars);
    return sum / (p.reviewsCount + mine.length);
  }

  int reviewsCountFor(Pharmacy p) =>
      p.reviewsCount + (_userReviews[p.id]?.length ?? 0);

  // ───────── Notificaciones (cliente) ─────────

  List<AppNotification> get notifications =>
      [..._notifications]..sort((a, b) => b.date.compareTo(a.date));
  int get unreadCount => _notifications.where((n) => !n.read).length;

  void markAllRead() {
    if (unreadCount == 0) return;
    for (final n in _notifications) {
      n.read = true;
    }
    notifyListeners();
  }

  void _notify(String title, String body, IconData icon) =>
      _notifications.add(AppNotification(title, body, icon, DateTime.now()));

  // ───────── Datos de demostración de otras reservas ─────────

  static const _clients = [
    ('Lucía Mamani', '984551203'),
    ('Jorge Paredes', '951778014'),
    ('Rosa Quispe', '974120336'),
    ('Diego Huamán', '962004871'),
    ('Milagros Ccahua', '984667120'),
    ('Kevin Huallpa', '973559802'),
    ('Andrea Villena', '951320447'),
    ('Sonia Rojas', '984909315'),
  ];

  void _seedPharmacyActivity() {
    final now = DateTime.now();
    var n = 5000;
    for (final p in pharmacies.where((p) => p.verified)) {
      final rnd = Random(p.id.codeUnits.fold<int>(11, (a, b) => a * 7 + b));
      final stock =
          stockOf(p).where((o) => o.availability != Availability.noDisponible).toList();
      if (stock.isEmpty) continue;
      List<CartItem> items({bool? rx}) {
        final pool = rx == null
            ? stock
            : stock.where((o) => o.medicine.requiresRx == rx).toList();
        final src = pool.isEmpty ? stock : pool;
        final k = 1 + rnd.nextInt(2);
        final picked = <Offer>{};
        for (var i = 0; i < k; i++) {
          picked.add(src[rnd.nextInt(src.length)]);
        }
        return [for (final o in picked) CartItem(o, 1 + rnd.nextInt(2))];
      }

      Reservation make(DateTime t, ReservationStatus s, {bool? rx}) {
        final c = _clients[rnd.nextInt(_clients.length)];
        final its = items(rx: rx);
        return Reservation(
          code: 'FX-${n++}',
          pharmacy: p,
          items: its,
          patient: c.$1.split(' ').first,
          clientName: c.$1,
          clientPhone: c.$2,
          mine: false,
          createdAt: t,
          pickupFrom: t,
          pickupBefore: t.add(const Duration(hours: 2)),
          requiresRx: its.any((i) => i.offer.medicine.requiresRx),
          status: s,
        );
      }

      // Historial de 30 días
      for (var d = 30; d >= 1; d--) {
        final perDay = 2 + rnd.nextInt(5);
        for (var k = 0; k < perDay; k++) {
          final t = DateTime(now.year, now.month, now.day - d,
              8 + rnd.nextInt(12), rnd.nextInt(60));
          final cancelled = rnd.nextInt(12) == 0;
          final r = make(t,
              cancelled ? ReservationStatus.cancelada : ReservationStatus.recogida)
            ..closedAt = t.add(Duration(minutes: 20 + rnd.nextInt(80)));
          _reservations.add(r);
        }
      }
      // Hoy
      for (var k = 0; k < 2; k++) {
        final t = now.subtract(Duration(minutes: 30 + rnd.nextInt(180)));
        _reservations.add(make(t, ReservationStatus.recogida)
          ..closedAt = t.add(const Duration(minutes: 25)));
      }
      _reservations.add(make(now.subtract(const Duration(minutes: 7)),
          ReservationStatus.porValidar,
          rx: true));
      _reservations.add(make(now.subtract(const Duration(minutes: 18)),
          ReservationStatus.porValidar,
          rx: true));
      for (var k = 0; k < 2; k++) {
        final t = now.subtract(Duration(minutes: 10 + rnd.nextInt(50)));
        _reservations.add(make(t, ReservationStatus.lista, rx: false)
          ..pickupBefore = t.add(const Duration(hours: 2)));
      }
    }
  }
}
