import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;

import '../models/openaq_reading.dart';

class OpenAqService {
  static const String _apiKey =
      '5ef933f169757df1d41ba6f9b65685d5b258cbdb93e78f5243db804cea79c67e';
  static const String _baseUrl = 'https://api.openaq.org/v3';
  static const int _searchRadiusMeters = 25000;
  static const int _locationLimit = 100;

  static const List<(double, double)> _firstFallbackOffsets = [
    (0.25, 0),
    (-0.25, 0),
    (0, 0.25),
    (0, -0.25),
  ];

  static const List<(double, double)> _secondFallbackOffsets = [
    (0.5, 0),
    (-0.5, 0),
    (0, 0.5),
    (0, -0.5),
  ];

  final _OpenAqRequestGate _requestGate = _OpenAqRequestGate(
    maxConcurrent: 3,
    minimumStartInterval: const Duration(milliseconds: 1100),
  );

  Map<String, String> get _headers => {
    'X-API-Key': _apiKey,
    'Accept': 'application/json',
  };

  /// Mencari stasiun dalam radius maksimal 25 km dari pusat kota.
  Future<StationAirQuality> fetchNearestStation({
    required double lat,
    required double lon,
  }) async {
    final station = await _findStationAt(
      searchLat: lat,
      searchLon: lon,
      cityLat: lat,
      cityLon: lon,
      isNearbyFallback: false,
    );
    if (station == null) return StationAirQuality.noStation();
    return _fetchMeasurements(station);
  }

  /// Mencari stasiun di titik sekitar kota setelah pencarian pusat kosong.
  Future<StationAirQuality> fetchNearbyFallback({
    required double lat,
    required double lon,
  }) async {
    for (final offsets in [_firstFallbackOffsets, _secondFallbackOffsets]) {
      _StationCandidate? closest;
      for (final (latOffset, lonOffset) in offsets) {
        final candidate = await _findStationAt(
          searchLat: lat + latOffset,
          searchLon: lon + lonOffset,
          cityLat: lat,
          cityLon: lon,
          isNearbyFallback: true,
        );
        if (candidate != null &&
            (closest == null ||
                (candidate.distanceMeters ?? double.infinity) <
                    (closest.distanceMeters ?? double.infinity))) {
          closest = candidate;
        }
      }
      if (closest != null) return _fetchMeasurements(closest);
    }

    return StationAirQuality.noStation(nearbySearchAttempted: true);
  }

  Future<_StationCandidate?> _findStationAt({
    required double searchLat,
    required double searchLon,
    required double cityLat,
    required double cityLon,
    required bool isNearbyFallback,
  }) async {
    final uri = Uri.https('api.openaq.org', '/v3/locations', {
      'coordinates': '$searchLat,$searchLon',
      'radius': '$_searchRadiusMeters',
      'limit': '$_locationLimit',
    });
    final response = await _get(uri);

    if (response.statusCode != 200) {
      throw _requestException('mencari lokasi', response);
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final results = json['results'] as List<dynamic>;
    if (results.isEmpty) return null;

    Map<String, dynamic>? station;
    double? stationLat;
    double? stationLon;
    double? closestDistance;
    for (final result in results) {
      if (result is! Map<String, dynamic>) continue;
      station ??= result;

      final coordinates = result['coordinates'];
      if (coordinates is! Map<String, dynamic>) continue;
      final latitude = coordinates['latitude'];
      final longitude = coordinates['longitude'];
      if (latitude is! num || longitude is! num) continue;

      final distance = _distanceMeters(
        cityLat,
        cityLon,
        latitude.toDouble(),
        longitude.toDouble(),
      );
      if (closestDistance == null || distance < closestDistance) {
        station = result;
        stationLat = latitude.toDouble();
        stationLon = longitude.toDouble();
        closestDistance = distance;
      }
    }
    if (station == null) return null;

    final locationId = station['id'];
    if (locationId is! int) {
      throw const FormatException(
        'OpenAQ mengembalikan ID lokasi tidak valid.',
      );
    }

    final sensorMeta = <int, Map<String, String>>{};
    final sensors = station['sensors'];
    if (sensors is List) {
      for (final sensor in sensors) {
        if (sensor is! Map<String, dynamic>) continue;
        final sensorId = sensor['id'];
        if (sensorId is! int) continue;

        final parameter = sensor['parameter'];
        final parameterMap = parameter is Map<String, dynamic>
            ? parameter
            : const <String, dynamic>{};
        sensorMeta[sensorId] = {
          'name': (parameterMap['name'] ?? '').toString().toUpperCase(),
          'units': (parameterMap['units'] ?? '').toString(),
        };
      }
    }

    return _StationCandidate(
      id: locationId,
      name: (station['name'] as String?) ?? 'Stasiun Tanpa Nama',
      sensorMeta: sensorMeta,
      isNearbyFallback: isNearbyFallback,
      distanceMeters: closestDistance,
      latitude: stationLat,
      longitude: stationLon,
    );
  }

  Future<StationAirQuality> _fetchMeasurements(
    _StationCandidate station,
  ) async {
    final latestUri = Uri.parse('$_baseUrl/locations/${station.id}/latest');
    final latestResponse = await _get(latestUri);
    if (latestResponse.statusCode != 200) {
      throw _requestException('mengambil data sensor', latestResponse);
    }

    final latestJson = jsonDecode(latestResponse.body) as Map<String, dynamic>;
    final latestResults = latestJson['results'] as List<dynamic>;
    final readings = <PollutantReading>[];
    for (final item in latestResults) {
      if (item is! Map<String, dynamic>) continue;
      final sensorId = item['sensorsId'];
      final value = item['value'];
      if (sensorId is! int || value is! num) continue;

      final meta = station.sensorMeta[sensorId];
      if (meta == null) continue;
      readings.add(
        PollutantReading(
          parameter: meta['name']!,
          value: value.toDouble(),
          unit: meta['units']!,
        ),
      );
    }

    return StationAirQuality(
      stationName: station.name,
      readings: readings,
      isNearbyFallback: station.isNearbyFallback,
      distanceMeters: station.distanceMeters,
      stationLatitude: station.latitude,
      stationLongitude: station.longitude,
    );
  }

  Future<http.Response> _get(Uri uri) {
    return _requestGate.run(() {
      return http
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 20));
    });
  }

  double _distanceMeters(double lat1, double lon1, double lat2, double lon2) {
    const earthRadiusMeters = 6371000.0;
    final latDelta = _radians(lat2 - lat1);
    final lonDelta = _radians(lon2 - lon1);
    final a =
        math.sin(latDelta / 2) * math.sin(latDelta / 2) +
        math.cos(_radians(lat1)) *
            math.cos(_radians(lat2)) *
            math.sin(lonDelta / 2) *
            math.sin(lonDelta / 2);
    return earthRadiusMeters * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  double _radians(double degrees) => degrees * math.pi / 180;

  Exception _requestException(String action, http.Response response) {
    final statusCode = response.statusCode;
    final message = switch (statusCode) {
      401 || 403 => 'API key OpenAQ tidak valid atau tidak memiliki akses.',
      422 =>
        'Parameter request ditolak OpenAQ. Radius pencarian maksimal 25 km.',
      429 => 'Limit request OpenAQ tercapai. Tunggu hingga limit direset sebelum mencoba lagi.',
      _ => 'OpenAQ gagal $action (HTTP $statusCode).',
    };

    return Exception(message);
  }
}

class _StationCandidate {
  final int id;
  final String name;
  final Map<int, Map<String, String>> sensorMeta;
  final bool isNearbyFallback;
  final double? distanceMeters;
  final double? latitude;
  final double? longitude;

  const _StationCandidate({
    required this.id,
    required this.name,
    required this.sensorMeta,
    required this.isNearbyFallback,
    required this.distanceMeters,
    required this.latitude,
    required this.longitude,
  });
}

class _OpenAqRequestGate {
  final int maxConcurrent;
  final Duration minimumStartInterval;
  final Queue<Completer<void>> _waiting = Queue<Completer<void>>();

  int _active = 0;
  DateTime _nextStartAt = DateTime.fromMillisecondsSinceEpoch(0);

  _OpenAqRequestGate({
    required this.maxConcurrent,
    required this.minimumStartInterval,
  });

  Future<T> run<T>(Future<T> Function() action) async {
    await _acquire();
    try {
      final now = DateTime.now();
      final startAt = _nextStartAt.isAfter(now) ? _nextStartAt : now;
      _nextStartAt = startAt.add(minimumStartInterval);
      final delay = startAt.difference(now);
      if (delay > Duration.zero) await Future<void>.delayed(delay);
      return await action();
    } finally {
      _release();
    }
  }

  Future<void> _acquire() async {
    if (_active < maxConcurrent) {
      _active++;
      return;
    }

    final waiter = Completer<void>();
    _waiting.addLast(waiter);
    await waiter.future;
  }

  void _release() {
    if (_waiting.isNotEmpty) {
      _waiting.removeFirst().complete();
    } else {
      _active--;
    }
  }
}
