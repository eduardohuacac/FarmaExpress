import 'dart:math';
import 'package:material_ui/material_ui.dart';

// ───────────────────────── Modelos ─────────────────────────

enum Availability { disponible, pocas, noDisponible }

String availabilityLabel(Availability a) => switch (a) {
      Availability.disponible => 'Disponible',
      Availability.pocas => 'Pocas unidades',
      Availability.noDisponible => 'Agotado',
    };

const categoryIcons = <String, IconData>{
  'Fiebre y dolor': Icons.thermostat,
  'Tos y respiratorio': Icons.air,
  'Alergias': Icons.local_florist_outlined,
  'Antibióticos': Icons.medication_liquid,
  'Crónicos': Icons.monitor_heart_outlined,
  'Digestivo': Icons.water_drop_outlined,
  'Vitaminas': Icons.wb_sunny_outlined,
  'Piel': Icons.healing,
  'Botiquín': Icons.medical_services_outlined,
};

class Medicine {
  final String id;
  final String name;
  final String presentation;
  final String category;
  final String description;
  final bool requiresRx;
  final double basePrice;
  const Medicine({
    required this.id,
    required this.name,
    required this.presentation,
    required this.category,
    required this.description,
    required this.requiresRx,
    required this.basePrice,
  });
  IconData get icon => categoryIcons[category] ?? Icons.medication;
}

class Review {
  final String author;
  final int stars;
  final String text;
  final DateTime date;
  Review(this.author, this.stars, this.text, this.date);
}

class Pharmacy {
  final String id;
  final String name;
  final String address;
  final String phone;
  final double distanceKm;
  final double rating;
  final int reviewsCount;
  final bool verified;
  final String? specialty;
  final Offset mapPos;
  final List<String> payments;
  int openHour;
  int closeHour;
  bool qfOnDuty;
  bool premium;
  Pharmacy({
    required this.id,
    required this.name,
    required this.address,
    required this.phone,
    required this.distanceKm,
    required this.rating,
    required this.reviewsCount,
    required this.verified,
    required this.openHour,
    required this.closeHour,
    required this.qfOnDuty,
    this.specialty,
    required this.mapPos,
    this.payments = const ['Efectivo', 'Yape / Plin', 'Tarjeta'],
    this.premium = false,
  });

  bool get is24h => openHour == 0 && closeHour == 24;
  bool isOpenAt(DateTime t) =>
      is24h || (t.hour >= openHour && t.hour < closeHour);
  bool get isOpenNow => isOpenAt(DateTime.now());
  String get hoursLabel =>
      is24h ? 'Abierto las 24 horas' : '${hh(openHour)} – ${hh(closeHour)}';
}

String hh(int h) => '${h.toString().padLeft(2, '0')}:00';

/// Producto en el stock de una farmacia (la farmacia puede editarlo).
class Offer {
  final Pharmacy pharmacy;
  final Medicine medicine;
  Availability availability;
  double price;
  Offer(this.pharmacy, this.medicine, this.availability, this.price);
  int get maxQty => switch (availability) {
        Availability.disponible => 5,
        Availability.pocas => 2,
        Availability.noDisponible => 0,
      };
  bool get canReserve =>
      pharmacy.verified && availability != Availability.noDisponible;
}

class CartItem {
  final Offer offer;
  int qty;
  final double unitPrice;
  CartItem(this.offer, this.qty, {double? unitPrice})
      : unitPrice = unitPrice ?? offer.price;
  double get subtotal => unitPrice * qty;
}

/// Familiar registrado por el usuario (hijo/a, pareja, padre, etc.).
class Child {
  final String id;
  String name;
  String relation;
  DateTime birthDate;
  double? weightKg;
  String allergies;
  String notes;
  Child({
    required this.id,
    required this.name,
    this.relation = 'Hijo/a',
    required this.birthDate,
    this.weightKg,
    this.allergies = '',
    this.notes = '',
  });

  String get ageLabel {
    final now = DateTime.now();
    var months = (now.year - birthDate.year) * 12 + now.month - birthDate.month;
    if (now.day < birthDate.day) months--;
    if (months < 0) months = 0;
    if (months < 24) return '$months ${months == 1 ? 'mes' : 'meses'}';
    return '${months ~/ 12} años';
  }
}

const relations = ['Hijo/a', 'Pareja', 'Padre / Madre', 'Abuelo/a', 'Otro'];

class UserProfile {
  String firstName;
  String lastName;
  String phone;
  String email;
  String dni;
  String district;
  String address;
  UserProfile({
    required this.firstName,
    required this.lastName,
    required this.phone,
    this.email = '',
    this.dni = '',
    this.district = 'Wanchaq',
    this.address = '',
  });
  String get fullName => '$firstName $lastName'.trim();
  String get initials {
    final a = firstName.isNotEmpty ? firstName[0] : '';
    final b = lastName.isNotEmpty ? lastName[0] : '';
    return (a + b).toUpperCase();
  }
}

enum ReservationStatus { porValidar, lista, recogida, cancelada, rechazada }

class Reservation {
  final String code;
  final Pharmacy pharmacy;
  final List<CartItem> items;
  final String patient;
  final String clientName;
  final String clientPhone;
  final bool mine; // true = del usuario de la app; false = otros clientes (demo)
  final DateTime createdAt;
  DateTime pickupFrom;
  DateTime pickupBefore;
  final bool requiresRx;
  ReservationStatus status;
  String? rejectReason;
  DateTime? closedAt;
  int? rating;
  // Receta real validada por el servidor OCR (null en el modo simulado)
  String? rxImagePath;
  int? ocrId;
  List<String> ocrMeds = const [];
  double? ocrConfidence;
  double? ocrSharpness;
  String? ocrDetector;
  Reservation({
    required this.code,
    required this.pharmacy,
    required this.items,
    required this.patient,
    required this.clientName,
    required this.clientPhone,
    required this.mine,
    required this.createdAt,
    required this.pickupFrom,
    required this.pickupBefore,
    required this.requiresRx,
    this.status = ReservationStatus.lista,
  });
  double get total => items.fold(0.0, (a, i) => a + i.subtotal);
  int get units => items.fold(0, (a, i) => a + i.qty);
  String get title => items.length == 1
      ? items.first.offer.medicine.name
      : '${items.first.offer.medicine.name} y ${items.length - 1} más';
}

class AppNotification {
  final String title;
  final String body;
  final IconData icon;
  final DateTime date;
  bool read;
  AppNotification(this.title, this.body, this.icon, this.date,
      {this.read = false});
}

// ───────────────────────── Catálogo ─────────────────────────

const districts = [
  'Wanchaq',
  'Cusco',
  'San Sebastián',
  'San Jerónimo',
  'Santiago',
];

const medicines = <Medicine>[
  Medicine(id: 'm01', name: 'Paracetamol jarabe', presentation: 'Jarabe 120 mg/5 ml · 60 ml', category: 'Fiebre y dolor', requiresRx: false, basePrice: 7.5,
      description: 'Analgésico y antipirético en presentación líquida, para aliviar la fiebre y el dolor leve a moderado.'),
  Medicine(id: 'm02', name: 'Paracetamol gotas', presentation: 'Gotas 100 mg/ml · 15 ml', category: 'Fiebre y dolor', requiresRx: false, basePrice: 9.9,
      description: 'Presentación en gotas con gotero dosificador.'),
  Medicine(id: 'm03', name: 'Ibuprofeno suspensión', presentation: 'Suspensión 100 mg/5 ml · 100 ml', category: 'Fiebre y dolor', requiresRx: false, basePrice: 12.5,
      description: 'Antiinflamatorio que ayuda a bajar la fiebre y aliviar dolores e inflamación.'),
  Medicine(id: 'm27', name: 'Paracetamol 500 mg', presentation: 'Tabletas · caja x 20', category: 'Fiebre y dolor', requiresRx: false, basePrice: 4.5,
      description: 'Analgésico y antipirético para dolor de cabeza, dolor muscular y fiebre.'),
  Medicine(id: 'm28', name: 'Ibuprofeno 400 mg', presentation: 'Tabletas · blíster x 10', category: 'Fiebre y dolor', requiresRx: false, basePrice: 3.5,
      description: 'Antiinflamatorio para dolor dental, muscular, menstrual y fiebre.'),
  Medicine(id: 'm29', name: 'Naproxeno 550 mg', presentation: 'Tabletas · blíster x 10', category: 'Fiebre y dolor', requiresRx: false, basePrice: 6.0,
      description: 'Antiinflamatorio de acción prolongada para dolores e inflamación.'),
  Medicine(id: 'm04', name: 'Amoxicilina suspensión', presentation: 'Suspensión 250 mg/5 ml · 60 ml', category: 'Antibióticos', requiresRx: true, basePrice: 14.9,
      description: 'Antibiótico de amplio espectro para infecciones bacterianas. Solo con receta médica.'),
  Medicine(id: 'm37', name: 'Amoxicilina 500 mg', presentation: 'Cápsulas · caja x 21', category: 'Antibióticos', requiresRx: true, basePrice: 12.0,
      description: 'Antibiótico de amplio espectro para infecciones bacterianas. Solo con receta médica.'),
  Medicine(id: 'm05', name: 'Amoxicilina + ác. clavulánico', presentation: 'Suspensión 250/62.5 mg/5 ml · 60 ml', category: 'Antibióticos', requiresRx: true, basePrice: 32.0,
      description: 'Antibiótico combinado para infecciones resistentes. Solo con receta médica.'),
  Medicine(id: 'm06', name: 'Azitromicina suspensión', presentation: 'Suspensión 200 mg/5 ml · 15 ml', category: 'Antibióticos', requiresRx: true, basePrice: 18.5,
      description: 'Antibiótico para infecciones respiratorias y de oído. Solo con receta médica.'),
  Medicine(id: 'm36', name: 'Azitromicina 500 mg', presentation: 'Tabletas · caja x 3', category: 'Antibióticos', requiresRx: true, basePrice: 9.5,
      description: 'Antibiótico para infecciones respiratorias. Solo con receta médica.'),
  Medicine(id: 'm07', name: 'Cefalexina', presentation: 'Suspensión 250 mg/5 ml · 60 ml', category: 'Antibióticos', requiresRx: true, basePrice: 16.0,
      description: 'Antibiótico para infecciones de piel y vías urinarias. Solo con receta médica.'),
  Medicine(id: 'm31', name: 'Losartán 50 mg', presentation: 'Tabletas · caja x 30', category: 'Crónicos', requiresRx: true, basePrice: 12.0,
      description: 'Antihipertensivo para el control de la presión arterial. Tratamiento de uso continuo.'),
  Medicine(id: 'm34', name: 'Amlodipino 5 mg', presentation: 'Tabletas · caja x 30', category: 'Crónicos', requiresRx: true, basePrice: 8.0,
      description: 'Antihipertensivo de uso continuo.'),
  Medicine(id: 'm32', name: 'Metformina 850 mg', presentation: 'Tabletas · caja x 30', category: 'Crónicos', requiresRx: true, basePrice: 9.0,
      description: 'Medicamento para el control de la glucosa en diabetes tipo 2.'),
  Medicine(id: 'm33', name: 'Atorvastatina 20 mg', presentation: 'Tabletas · caja x 30', category: 'Crónicos', requiresRx: true, basePrice: 18.0,
      description: 'Reduce el colesterol. Tratamiento de uso continuo.'),
  Medicine(id: 'm08', name: 'Salbutamol inhalador', presentation: 'Inhalador 100 mcg/dosis · 200 dosis', category: 'Tos y respiratorio', requiresRx: true, basePrice: 22.0,
      description: 'Broncodilatador para crisis de asma y bronquitis obstructiva.'),
  Medicine(id: 'm09', name: 'Prednisolona', presentation: 'Jarabe 15 mg/5 ml · 60 ml', category: 'Tos y respiratorio', requiresRx: true, basePrice: 19.0,
      description: 'Corticoide oral para procesos inflamatorios y alérgicos. Solo con receta médica.'),
  Medicine(id: 'm10', name: 'Ambroxol', presentation: 'Jarabe 15 mg/5 ml · 120 ml', category: 'Tos y respiratorio', requiresRx: false, basePrice: 10.5,
      description: 'Mucolítico que ayuda a eliminar las flemas en la tos productiva.'),
  Medicine(id: 'm11', name: 'Suero fisiológico nasal', presentation: 'Gotas 0.9 % · 30 ml', category: 'Tos y respiratorio', requiresRx: false, basePrice: 6.5,
      description: 'Solución salina para limpieza y descongestión nasal.'),
  Medicine(id: 'm12', name: 'Cetirizina gotas', presentation: 'Gotas 10 mg/ml · 20 ml', category: 'Alergias', requiresRx: false, basePrice: 11.0,
      description: 'Antihistamínico para rinitis alérgica, picazón y urticaria.'),
  Medicine(id: 'm35', name: 'Loratadina 10 mg', presentation: 'Tabletas · blíster x 10', category: 'Alergias', requiresRx: false, basePrice: 3.0,
      description: 'Antihistamínico que no produce somnolencia.'),
  Medicine(id: 'm13', name: 'Loratadina jarabe', presentation: 'Jarabe 5 mg/5 ml · 60 ml', category: 'Alergias', requiresRx: false, basePrice: 9.0,
      description: 'Antihistamínico en presentación líquida.'),
  Medicine(id: 'm14', name: 'Desloratadina', presentation: 'Jarabe 2.5 mg/5 ml · 60 ml', category: 'Alergias', requiresRx: false, basePrice: 21.0,
      description: 'Antihistamínico de acción prolongada para alergias estacionales.'),
  Medicine(id: 'm30', name: 'Omeprazol 20 mg', presentation: 'Cápsulas · caja x 30', category: 'Digestivo', requiresRx: false, basePrice: 7.0,
      description: 'Reduce la acidez estomacal y protege la mucosa gástrica.'),
  Medicine(id: 'm15', name: 'Sales de rehidratación oral', presentation: 'Sobre 27.9 g · sabor fresa', category: 'Digestivo', requiresRx: false, basePrice: 2.5,
      description: 'Reponen líquidos y electrolitos en casos de diarrea o vómitos.'),
  Medicine(id: 'm16', name: 'Probiótico', presentation: 'Sobres · caja x 10', category: 'Digestivo', requiresRx: false, basePrice: 28.0,
      description: 'Ayuda a restablecer la flora intestinal durante y después de la diarrea.'),
  Medicine(id: 'm17', name: 'Simeticona gotas', presentation: 'Gotas 80 mg/ml · 15 ml', category: 'Digestivo', requiresRx: false, basePrice: 13.0,
      description: 'Alivia los gases y cólicos.'),
  Medicine(id: 'm18', name: 'Sulfato ferroso', presentation: 'Gotas 25 mg/ml · 30 ml', category: 'Vitaminas', requiresRx: false, basePrice: 8.0,
      description: 'Suplemento de hierro para prevenir y tratar la anemia.'),
  Medicine(id: 'm19', name: 'Vitamina D3', presentation: 'Gotas 400 UI · 10 ml', category: 'Vitaminas', requiresRx: false, basePrice: 24.0,
      description: 'Suplemento para la salud ósea.'),
  Medicine(id: 'm20', name: 'Multivitamínico', presentation: 'Jarabe · 120 ml', category: 'Vitaminas', requiresRx: false, basePrice: 26.0,
      description: 'Complejo de vitaminas y minerales.'),
  Medicine(id: 'm21', name: 'Óxido de zinc', presentation: 'Crema 25 % · 60 g', category: 'Piel', requiresRx: false, basePrice: 12.0,
      description: 'Protege y alivia irritaciones de la piel y la dermatitis del pañal.'),
  Medicine(id: 'm22', name: 'Mupirocina', presentation: 'Ungüento 2 % · 15 g', category: 'Piel', requiresRx: true, basePrice: 27.0,
      description: 'Antibiótico tópico para infecciones de la piel. Solo con receta médica.'),
  Medicine(id: 'm23', name: 'Calamina', presentation: 'Loción · 120 ml', category: 'Piel', requiresRx: false, basePrice: 9.5,
      description: 'Alivia la picazón por picaduras, varicela o irritaciones leves.'),
  Medicine(id: 'm24', name: 'Termómetro digital', presentation: 'Punta flexible · 1 unidad', category: 'Botiquín', requiresRx: false, basePrice: 18.0,
      description: 'Medición de temperatura en 10 segundos con alarma de fiebre.'),
  Medicine(id: 'm25', name: 'Jeringa dosificadora oral', presentation: '5 ml · 1 unidad', category: 'Botiquín', requiresRx: false, basePrice: 2.0,
      description: 'Para administrar jarabes con precisión. Graduada cada 0.5 ml.'),
  Medicine(id: 'm26', name: 'Aerocámara', presentation: 'Con mascarilla · 1 unidad', category: 'Botiquín', requiresRx: false, basePrice: 45.0,
      description: 'Facilita el uso de inhaladores.'),
  Medicine(id: 'm38', name: 'Alcohol 70°', presentation: 'Frasco · 250 ml', category: 'Botiquín', requiresRx: false, basePrice: 5.0,
      description: 'Antiséptico para limpieza de piel y superficies.'),
  Medicine(id: 'm39', name: 'Gasa estéril', presentation: '10 x 10 cm · sobre x 5', category: 'Botiquín', requiresRx: false, basePrice: 2.5,
      description: 'Para curaciones y limpieza de heridas.'),
];

final pharmacies = <Pharmacy>[
  Pharmacy(id: 'p1', name: 'Botica Santa Rosa', address: 'Av. de la Cultura 1020, Wanchaq', phone: '984 112 340',
      distanceKm: 0.4, rating: 4.8, reviewsCount: 126, verified: true, openHour: 7, closeHour: 23, qfOnDuty: true,
      mapPos: const Offset(0.30, 0.34)),
  Pharmacy(id: 'p2', name: 'Farmacia Los Andes', address: 'Av. Garcilaso 310, Wanchaq', phone: '984 225 781',
      distanceKm: 0.7, rating: 4.6, reviewsCount: 88, verified: true, openHour: 0, closeHour: 24, qfOnDuty: true,
      mapPos: const Offset(0.66, 0.28), premium: true),
  Pharmacy(id: 'p3', name: 'Botica Salud Total', address: 'Jr. Manco Cápac 455, Wanchaq', phone: '974 330 912',
      distanceKm: 1.1, rating: 4.7, reviewsCount: 64, verified: true, openHour: 8, closeHour: 22, qfOnDuty: true,
      specialty: 'Surtido amplio', mapPos: const Offset(0.76, 0.70)),
  Pharmacy(id: 'p4', name: 'Botica Wanchaq Salud', address: 'Av. Tomasa Tito Condemayta 812, Wanchaq', phone: '951 448 205',
      distanceKm: 1.5, rating: 4.4, reviewsCount: 41, verified: true, openHour: 7, closeHour: 21, qfOnDuty: false,
      mapPos: const Offset(0.18, 0.74), payments: const ['Efectivo', 'Yape / Plin']),
  Pharmacy(id: 'p5', name: 'Botica San Judas', address: 'Calle Los Pinos 140, Wanchaq', phone: '962 517 330',
      distanceKm: 1.8, rating: 4.5, reviewsCount: 29, verified: true, openHour: 8, closeHour: 20, qfOnDuty: false,
      mapPos: const Offset(0.45, 0.86), payments: const ['Efectivo', 'Yape / Plin']),
  Pharmacy(id: 'p6', name: 'Farmacia Central', address: 'Av. Pachacútec 220, Wanchaq', phone: '984 600 117',
      distanceKm: 2.0, rating: 4.2, reviewsCount: 37, verified: false, openHour: 8, closeHour: 21, qfOnDuty: false,
      mapPos: const Offset(0.90, 0.20)),
  Pharmacy(id: 'p7', name: 'Botica Inti Salud', address: 'Av. Huáscar 233, Wanchaq', phone: '973 284 556',
      distanceKm: 2.1, rating: 4.3, reviewsCount: 22, verified: true, openHour: 9, closeHour: 21, qfOnDuty: false,
      mapPos: const Offset(0.10, 0.18)),
  Pharmacy(id: 'p8', name: 'Botica La Familia', address: 'Av. Velasco Astete 509, Wanchaq', phone: '984 771 029',
      distanceKm: 2.4, rating: 4.6, reviewsCount: 53, verified: true, openHour: 0, closeHour: 24, qfOnDuty: true,
      mapPos: const Offset(0.58, 0.08)),
];

Pharmacy pharmacyById(String id) => pharmacies.firstWhere((p) => p.id == id);
Medicine medicineById(String id) => medicines.firstWhere((m) => m.id == id);

int _seed(String s) =>
    s.codeUnits.fold(7, (a, b) => (a * 31 + b) & 0x7fffffff);

final Map<String, List<Offer>> _stockCache = {};

/// Stock simulado de cada farmacia. Es la misma lista que edita el inventario.
List<Offer> stockOf(Pharmacy p) => _stockCache.putIfAbsent(p.id, () {
      final rnd = Random(_seed(p.id));
      final list = <Offer>[];
      for (final m in medicines) {
        final carries = p.specialty != null || rnd.nextInt(10) < 8;
        if (!carries) continue;
        final r = rnd.nextInt(10);
        final av = r < 6
            ? Availability.disponible
            : (r < 8 ? Availability.pocas : Availability.noDisponible);
        final factor = 0.9 + rnd.nextInt(26) / 100;
        final price = (m.basePrice * factor * 10).round() / 10;
        list.add(Offer(p, m, av, price));
      }
      return list;
    });

Offer? offerAt(Pharmacy p, Medicine m) {
  for (final o in stockOf(p)) {
    if (o.medicine.id == m.id) return o;
  }
  return null;
}

/// Farmacias que tienen el producto, de la más cercana a la más lejana.
List<Offer> offersFor(Medicine m) {
  final list = <Offer>[];
  for (final p in pharmacies) {
    final o = offerAt(p, m);
    if (o != null) list.add(o);
  }
  list.sort((a, b) => a.pharmacy.distanceKm.compareTo(b.pharmacy.distanceKm));
  return list;
}

List<Review> seedReviews(String pharmacyId) {
  final now = DateTime.now();
  final all = <String, List<Review>>{
    'p1': [
      Review('Lucía M.', 5, 'Separé el paracetamol por la app y al llegar ya estaba listo. Cero colas.', now.subtract(const Duration(days: 3))),
      Review('Jorge P.', 5, 'La químico farmacéutica me explicó cómo tomar el antibiótico.', now.subtract(const Duration(days: 12))),
      Review('Rosa Q.', 4, 'Buena atención, aunque a la hora punta hay bastante gente.', now.subtract(const Duration(days: 20))),
    ],
    'p2': [
      Review('Diego A.', 5, 'Abierta de madrugada, me salvó con un medicamento urgente.', now.subtract(const Duration(days: 5))),
      Review('Milagros C.', 4, 'Tenían todo, la validación de la receta fue rápida.', now.subtract(const Duration(days: 17))),
    ],
    'p3': [
      Review('Andrea V.', 5, 'Tienen de todo, hasta aerocámaras.', now.subtract(const Duration(days: 2))),
      Review('Kevin H.', 5, 'Muy amables, compro aquí mi tratamiento de cada mes.', now.subtract(const Duration(days: 9))),
      Review('Sonia R.', 4, 'Precios un poco más altos, pero siempre hay stock.', now.subtract(const Duration(days: 30))),
    ],
    'p8': [
      Review('Patricia L.', 5, 'Atienden 24 horas y el código QR funcionó perfecto.', now.subtract(const Duration(days: 6))),
    ],
  };
  return all[pharmacyId] ??
      [Review('Usuario FarmaExpress', 4, 'Buena atención y precios justos.', now.subtract(const Duration(days: 14)))];
}

// ───────────────────────── Formatos ─────────────────────────

String hhmm(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

String ddmm(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';

String ddmmyyyy(DateTime d) => '${ddmm(d)}/${d.year}';

String soles(double v) => 'S/ ${v.toStringAsFixed(2)}';

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String relativeDay(DateTime d) {
  final now = DateTime.now();
  final a = DateTime(now.year, now.month, now.day);
  final b = DateTime(d.year, d.month, d.day);
  final diff = b.difference(a).inDays;
  if (diff == 0) return 'Hoy';
  if (diff == 1) return 'Mañana';
  if (diff == -1) return 'Ayer';
  return ddmm(d);
}

/// "hace 5 min", "hace 2 h"…
String ago(DateTime d) {
  final m = DateTime.now().difference(d).inMinutes;
  if (m < 1) return 'ahora';
  if (m < 60) return 'hace $m min';
  if (m < 60 * 24) return 'hace ${m ~/ 60} h';
  return relativeDay(d);
}
