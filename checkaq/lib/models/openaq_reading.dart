class PollutantReading {
  final String parameter; // contoh: PM25
  final double value; // contoh: 24.5
  final String unit; // contoh: µg/m³

  PollutantReading({
    required this.parameter,
    required this.value,
    required this.unit,
  });
}

class StationAirQuality {
  final String stationName;
  final List<PollutantReading> readings;
  final bool hasStation;
  final bool isNearbyFallback;
  final bool nearbySearchAttempted;
  final double? distanceMeters;
  final double? stationLatitude;
  final double? stationLongitude;

  StationAirQuality({
    required this.stationName,
    required this.readings,
    this.hasStation = true,
    this.isNearbyFallback = false,
    this.nearbySearchAttempted = false,
    this.distanceMeters,
    this.stationLatitude,
    this.stationLongitude,
  });

  factory StationAirQuality.noStation({bool nearbySearchAttempted = false}) {
    return StationAirQuality(
      stationName: '',
      readings: const [],
      hasStation: false,
      nearbySearchAttempted: nearbySearchAttempted,
    );
  }
}
