import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/reservation.dart';

class ReservationApiException implements Exception {
  const ReservationApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ReservationLoadResult {
  const ReservationLoadResult({
    required this.reservations,
    required this.fromCache,
    this.message,
  });

  final List<Reservation> reservations;
  final bool fromCache;
  final String? message;
}

class ReservationService {
  ReservationService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const String _baseUrl = 'https://jsonplaceholder.typicode.com/posts';
  static const String _cacheKey = 'event_reservations_cache';
  static const Duration _timeout = Duration(seconds: 8);

  Future<ReservationLoadResult> getReservations() async {
    try {
      final response = await _client.get(Uri.parse(_baseUrl)).timeout(_timeout);
      if (response.statusCode != 200) {
        throw const ReservationApiException(
          'La API no respondió correctamente.',
        );
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! List) {
        throw const ReservationApiException(
          'La API devolvió un formato inesperado.',
        );
      }

      final reservations = decoded
          .whereType<Map<String, dynamic>>()
          .take(12)
          .map(_reservationFromPost)
          .toList();
      await saveLocalReservations(reservations);

      return ReservationLoadResult(
        reservations: reservations,
        fromCache: false,
      );
    } catch (error) {
      final cached = await getLocalReservations();
      return ReservationLoadResult(
        reservations: cached,
        fromCache: true,
        message: cached.isEmpty
            ? 'No se pudo conectar con la API y no hay reservas guardadas.'
            : 'Sin conexión con la API. Mostrando reservas guardadas localmente.',
      );
    }
  }

  Future<Reservation> createReservation(Reservation reservation) async {
    try {
      final response = await _client
          .post(
            Uri.parse(_baseUrl),
            headers: _headers,
            body: jsonEncode(reservation.toJson()..remove('id')),
          )
          .timeout(_timeout);

      if (response.statusCode != 201) {
        throw const ReservationApiException(
          'No se pudo crear la reserva en la API.',
        );
      }

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      return reservation.copyWith(
        id: _parseId(decoded['id'], fallback: _localId()),
      );
    } catch (_) {
      throw const ReservationApiException(
        'No se pudo crear la reserva en la API.',
      );
    }
  }

  Future<Reservation> updateReservation(Reservation reservation) async {
    try {
      final response = await _client
          .put(
            Uri.parse('$_baseUrl/${reservation.id}'),
            headers: _headers,
            body: jsonEncode(reservation.toJson()),
          )
          .timeout(_timeout);

      if (response.statusCode != 200) {
        throw const ReservationApiException(
          'No se pudo actualizar la reserva en la API.',
        );
      }

      return reservation;
    } catch (_) {
      throw const ReservationApiException(
        'No se pudo actualizar la reserva en la API.',
      );
    }
  }

  Future<void> deleteReservation(int id) async {
    try {
      final response = await _client
          .delete(Uri.parse('$_baseUrl/$id'))
          .timeout(_timeout);
      if (response.statusCode != 200 && response.statusCode != 204) {
        throw const ReservationApiException(
          'No se pudo eliminar la reserva en la API.',
        );
      }
    } catch (_) {
      throw const ReservationApiException(
        'No se pudo eliminar la reserva en la API.',
      );
    }
  }

  Future<List<Reservation>> getLocalReservations() async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_cacheKey);
    if (raw == null || raw.isEmpty) {
      return [];
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        return [];
      }

      return decoded
          .whereType<Map<String, dynamic>>()
          .map(Reservation.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveLocalReservations(List<Reservation> reservations) async {
    final preferences = await SharedPreferences.getInstance();
    final payload = jsonEncode(
      reservations.map((reservation) => reservation.toJson()).toList(),
    );
    await preferences.setString(_cacheKey, payload);
  }

  Map<String, String> get _headers => const {
    'Content-Type': 'application/json; charset=UTF-8',
  };

  Reservation _reservationFromPost(Map<String, dynamic> post) {
    final id = _parseId(post['id']);
    final people = ((_parseId(post['userId'], fallback: 1) + id) * 8)
        .clamp(8, 180)
        .toInt();
    final status =
        ReservationStatus.values[id % ReservationStatus.values.length];

    return Reservation(
      id: id,
      eventName: _titleCase((post['title'] ?? 'Evento corporativo').toString()),
      eventDate: DateTime.now().add(Duration(days: id + 2)),
      peopleCount: people,
      status: status,
    );
  }

  String _titleCase(String value) {
    return value
        .split(' ')
        .where((word) => word.trim().isNotEmpty)
        .map((word) => word[0].toUpperCase() + word.substring(1))
        .join(' ');
  }

  int _parseId(Object? value, {int fallback = 0}) {
    if (value is int) {
      return value;
    }
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }

  int _localId() => DateTime.now().millisecondsSinceEpoch;
}
