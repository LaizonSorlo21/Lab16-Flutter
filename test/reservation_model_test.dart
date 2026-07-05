import 'package:flutter_test/flutter_test.dart';
import 'package:lab16/models/reservation.dart';

void main() {
  group('Reservation model', () {
    test('parses API JSON into a reservation', () {
      final reservation = Reservation.fromJson({
        'id': 1,
        'eventName': 'Boda de Ana',
        'eventDate': '2026-07-20',
        'peopleCount': 120,
        'status': 'confirmed',
      });

      expect(reservation.id, 1);
      expect(reservation.eventName, 'Boda de Ana');
      expect(reservation.eventDate, DateTime(2026, 7, 20));
      expect(reservation.peopleCount, 120);
      expect(reservation.status, ReservationStatus.confirmed);
    });

    test('supports legacy local field names', () {
      final reservation = Reservation.fromJson({
        'id': '2',
        'name': 'Concierto de jazz',
        'date': '2026-08-15',
        'people': '40',
        'status': 'Pendiente',
      });

      expect(reservation.id, 2);
      expect(reservation.eventName, 'Concierto de jazz');
      expect(reservation.peopleCount, 40);
      expect(reservation.status, ReservationStatus.pending);
    });

    test('creates copies with updated fields', () {
      final reservation = Reservation(
        id: 1,
        eventName: 'Boda de Ana',
        eventDate: DateTime(2026, 7, 20),
        peopleCount: 120,
        status: ReservationStatus.pending,
      );

      final updated = reservation.copyWith(
        peopleCount: 150,
        status: ReservationStatus.confirmed,
      );

      expect(updated.id, 1);
      expect(updated.eventName, 'Boda de Ana');
      expect(updated.peopleCount, 150);
      expect(updated.status, ReservationStatus.confirmed);
    });
  });
}
