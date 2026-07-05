class Reservation {
  const Reservation({
    required this.id,
    required this.eventName,
    required this.eventDate,
    required this.peopleCount,
    required this.status,
  });

  final int id;
  final String eventName;
  final DateTime eventDate;
  final int peopleCount;
  final ReservationStatus status;

  factory Reservation.fromJson(Map<String, dynamic> json) {
    final rawDate = json['eventDate'] ?? json['date'];
    final parsedDate = DateTime.tryParse(rawDate?.toString() ?? '');

    return Reservation(
      id: _parseInt(json['id']),
      eventName:
          (json['eventName'] ??
                  json['name'] ??
                  json['title'] ??
                  'Evento sin nombre')
              .toString()
              .trim(),
      eventDate: parsedDate ?? DateTime.now(),
      peopleCount: _parseInt(
        json['peopleCount'] ?? json['people'] ?? json['userId'],
        fallback: 1,
      ),
      status: ReservationStatusX.fromValue(json['status']?.toString()),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'eventName': eventName,
      'eventDate': eventDate.toIso8601String(),
      'peopleCount': peopleCount,
      'status': status.value,
    };
  }

  Reservation copyWith({
    int? id,
    String? eventName,
    DateTime? eventDate,
    int? peopleCount,
    ReservationStatus? status,
  }) {
    return Reservation(
      id: id ?? this.id,
      eventName: eventName ?? this.eventName,
      eventDate: eventDate ?? this.eventDate,
      peopleCount: peopleCount ?? this.peopleCount,
      status: status ?? this.status,
    );
  }

  static int _parseInt(Object? value, {int fallback = 0}) {
    if (value is int) {
      return value;
    }
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }
}

enum ReservationStatus { pending, confirmed, cancelled }

extension ReservationStatusX on ReservationStatus {
  String get label {
    switch (this) {
      case ReservationStatus.pending:
        return 'Pendiente';
      case ReservationStatus.confirmed:
        return 'Confirmada';
      case ReservationStatus.cancelled:
        return 'Cancelada';
    }
  }

  String get value => name;

  static ReservationStatus fromValue(String? value) {
    final normalized = value?.trim().toLowerCase();
    switch (normalized) {
      case 'confirmed':
      case 'confirmada':
        return ReservationStatus.confirmed;
      case 'cancelled':
      case 'canceled':
      case 'cancelada':
        return ReservationStatus.cancelled;
      case 'pending':
      case 'pendiente':
      default:
        return ReservationStatus.pending;
    }
  }
}
