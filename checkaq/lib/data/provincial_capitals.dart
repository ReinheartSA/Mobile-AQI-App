class CityCoordinate {
  final String city;
  final String province;
  final double lat;
  final double lon;

  const CityCoordinate({
    required this.city,
    required this.province,
    required this.lat,
    required this.lon,
  });

  String get displayLabel => '$city ($province)';
}

const List<CityCoordinate> indonesiaProvincialCapitals = [
  // Sumatera
  CityCoordinate(city: 'Banda Aceh', province: 'Aceh', lat: 5.5483, lon: 95.3238),
  CityCoordinate(city: 'Medan', province: 'Sumatera Utara', lat: 3.5952, lon: 98.6722),
  CityCoordinate(city: 'Padang', province: 'Sumatera Barat', lat: -0.9471, lon: 100.4172),
  CityCoordinate(city: 'Pekanbaru', province: 'Riau', lat: 0.5071, lon: 101.4478),
  CityCoordinate(city: 'Tanjungpinang', province: 'Kepulauan Riau', lat: 0.9168, lon: 104.4433),
  CityCoordinate(city: 'Jambi', province: 'Jambi', lat: -1.6101, lon: 103.6131),
  CityCoordinate(city: 'Palembang', province: 'Sumatera Selatan', lat: -2.9761, lon: 104.7754),
  CityCoordinate(city: 'Pangkalpinang', province: 'Kep. Bangka Belitung', lat: -2.1316, lon: 106.1169),
  CityCoordinate(city: 'Bengkulu', province: 'Bengkulu', lat: -3.7928, lon: 102.2608),
  CityCoordinate(city: 'Bandar Lampung', province: 'Lampung', lat: -5.3971, lon: 105.2668),

  // Jawa
  CityCoordinate(city: 'Jakarta', province: 'DKI Jakarta', lat: -6.2088, lon: 106.8456),
  CityCoordinate(city: 'Serang', province: 'Banten', lat: -6.1202, lon: 106.1503),
  CityCoordinate(city: 'Bandung', province: 'Jawa Barat', lat: -6.9175, lon: 107.6191),
  CityCoordinate(city: 'Semarang', province: 'Jawa Tengah', lat: -6.9667, lon: 110.4167),
  CityCoordinate(city: 'Yogyakarta', province: 'DI Yogyakarta', lat: -7.7956, lon: 110.3695),
  CityCoordinate(city: 'Surabaya', province: 'Jawa Timur', lat: -7.2575, lon: 112.7521),

  // Bali & Nusa Tenggara
  CityCoordinate(city: 'Denpasar', province: 'Bali', lat: -8.6705, lon: 115.2126),
  CityCoordinate(city: 'Mataram', province: 'Nusa Tenggara Barat', lat: -8.5833, lon: 116.1167),
  CityCoordinate(city: 'Kupang', province: 'Nusa Tenggara Timur', lat: -10.1772, lon: 123.6070),

  // Kalimantan
  CityCoordinate(city: 'Pontianak', province: 'Kalimantan Barat', lat: -0.0263, lon: 109.3425),
  CityCoordinate(city: 'Palangka Raya', province: 'Kalimantan Tengah', lat: -2.2161, lon: 113.9139),
  CityCoordinate(city: 'Banjarbaru', province: 'Kalimantan Selatan', lat: -3.4424, lon: 114.8301),
  CityCoordinate(city: 'Samarinda', province: 'Kalimantan Timur', lat: -0.5022, lon: 117.1536),
  CityCoordinate(city: 'Tanjung Selor', province: 'Kalimantan Utara', lat: 2.8375, lon: 117.3653),

  // Sulawesi
  CityCoordinate(city: 'Manado', province: 'Sulawesi Utara', lat: 1.4748, lon: 124.8421),
  CityCoordinate(city: 'Gorontalo', province: 'Gorontalo', lat: 0.5435, lon: 123.0568),
  CityCoordinate(city: 'Palu', province: 'Sulawesi Tengah', lat: -0.9003, lon: 119.8779),
  CityCoordinate(city: 'Mamuju', province: 'Sulawesi Barat', lat: -2.6748, lon: 118.8885),
  CityCoordinate(city: 'Makassar', province: 'Sulawesi Selatan', lat: -5.1477, lon: 119.4327),
  CityCoordinate(city: 'Kendari', province: 'Sulawesi Tenggara', lat: -3.9985, lon: 122.5129),

  // Maluku & Papua
  CityCoordinate(city: 'Ambon', province: 'Maluku', lat: -3.6954, lon: 128.1814),
  CityCoordinate(city: 'Sofifi', province: 'Maluku Utara', lat: 0.7376, lon: 127.5588),
  CityCoordinate(city: 'Jayapura', province: 'Papua', lat: -2.5337, lon: 140.7181),
  CityCoordinate(city: 'Manokwari', province: 'Papua Barat', lat: -0.8615, lon: 134.0620),
  CityCoordinate(city: 'Nabire', province: 'Papua Tengah', lat: -3.3666, lon: 135.4856),
  CityCoordinate(city: 'Jayawijaya (Wamena)', province: 'Papua Pegunungan', lat: -4.0867, lon: 138.9500),
  CityCoordinate(city: 'Merauke', province: 'Papua Selatan', lat: -8.4667, lon: 140.4000),
  CityCoordinate(city: 'Sorong', province: 'Papua Barat Daya', lat: -0.8762, lon: 131.2558),
];