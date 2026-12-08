import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'data/provincial_capitals.dart';
import 'models/openaq_reading.dart';
import 'services/openaq_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');

  runApp(
    const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: OpenAqPage(),
    ),
  );
}

class _AirQualityStatus {
  final String category;
  final String precaution;
  final Color color;
  final IconData icon;
  final bool useLightText;

  const _AirQualityStatus({
    required this.category,
    required this.precaution,
    required this.color,
    required this.icon,
    this.useLightText = false,
  });
}

class OpenAqPage extends StatefulWidget {
  const OpenAqPage({super.key});

  @override
  State<OpenAqPage> createState() => _OpenAqPageState();
}

class _OpenAqPageState extends State<OpenAqPage> {
  final OpenAqService _service = OpenAqService();
  final TextEditingController _searchController = TextEditingController();
  final Map<String, Future<StationAirQuality>> _dataCache = {};

  String _query = '';

  Future<StationAirQuality> _dataFor(CityCoordinate city) {
    return _dataCache.putIfAbsent(
      city.city,
      () => _service.fetchNearestStation(lat: city.lat, lon: city.lon),
    );
  }

  void _refreshData() {
    setState(_dataCache.clear);
  }

  void _refreshCity(CityCoordinate city) {
    setState(() => _dataCache.remove(city.city));
  }

  void _searchNearby(CityCoordinate city) {
    setState(() {
      _dataCache[city.city] = _service.fetchNearbyFallback(
        lat: city.lat,
        lon: city.lon,
      );
    });
  }

  List<CityCoordinate> _filteredCities() {
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return indonesiaProvincialCapitals;

    return indonesiaProvincialCapitals
        .where(
          (city) =>
              city.city.toLowerCase().contains(query) ||
              city.province.toLowerCase().contains(query),
        )
        .toList();
  }

  PollutantReading? _readingFor(
    List<PollutantReading> readings,
    String parameter,
  ) {
    return readings.where((reading) {
      final normalized = reading.parameter.toUpperCase().replaceAll(
        RegExp(r'[^A-Z0-9]'),
        '',
      );
      return normalized == parameter;
    }).firstOrNull;
  }

  String _formatReading(PollutantReading? reading) {
    if (reading == null) return 'Tidak tersedia';
    final unit = reading.unit.trim();
    final val = reading.value.toStringAsFixed(1);
    return unit.isEmpty ? val : '$val $unit';
  }

  String _localTimeFor(CityCoordinate city) {
    final now = DateTime.now();
    final two = (int n) => n.toString().padLeft(2, '0');
    final offsetHours = _timezoneOffsetHours(city);
    final sign = offsetHours >= 0 ? '+' : '-';
    final zoneLabel = offsetHours == 7
        ? 'WIB'
        : offsetHours == 8
            ? 'WITA'
            : offsetHours == 9
                ? 'WIT'
                : 'UTC$sign${offsetHours.abs()}';

    return '${two(now.day)}/${two(now.month)}/${now.year} · ${two(now.hour)}:${two(now.minute)} $zoneLabel';
  }

  int _timezoneOffsetHours(CityCoordinate city) {
    // Perkiraan zona waktu berdasarkan bujur kota di Indonesia
    if (city.lon >= 134.0) return 9; // WIT
    if (city.lon >= 114.0) return 8; // WITA
    return 7; // WIB
  }

  _AirQualityStatus _statusFor(PollutantReading? pm25) {
    if (pm25 == null) {
      return const _AirQualityStatus(
        category: 'Data PM2.5 tidak tersedia',
        precaution: 'Sensor PM2.5 tidak aktif di stasiun ini.',
        color: Color(0xFF90A4AE),
        icon: Icons.help_outline_rounded,
      );
    }

    final value = pm25.value;
    if (value <= 15) {
      return const _AirQualityStatus(
        category: 'Baik',
        precaution: 'Udara baik. Aktivitas luar ruangan dapat dilakukan.',
        color: Color(0xFF81C784),
        icon: Icons.sentiment_very_satisfied_rounded,
      );
    }
    if (value <= 35) {
      return const _AirQualityStatus(
        category: 'Sedang',
        precaution:
            'Kualitas udara cukup aman. Kelompok sensitif sebaiknya membatasi aktivitas berat di luar.',
        color: Color(0xFFDCE775),
        icon: Icons.sentiment_satisfied_alt_rounded,
      );
    }
    if (value <= 55) {
      return const _AirQualityStatus(
        category: 'Sensitif',
        precaution:
            'Kelompok sensitif sebaiknya mengurangi aktivitas luar ruangan.',
        color: Color(0xFFFFF176),
        icon: Icons.masks_rounded,
      );
    }
    if (value <= 150) {
      return const _AirQualityStatus(
        category: 'Tidak Sehat',
        precaution:
            'Batasi aktivitas di luar ruangan dan gunakan masker saat diperlukan.',
        color: Color(0xFFFFB74D),
        icon: Icons.warning_amber_rounded,
      );
    }
    return const _AirQualityStatus(
      category: 'Sangat Tidak Sehat / Berbahaya',
      precaution:
          'Hindari aktivitas luar ruangan. Tetap di dalam ruangan dan gunakan penyaring udara bila tersedia.',
      color: Color(0xFFB71C1C),
      icon: Icons.dangerous_rounded,
      useLightText: true,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cities = _filteredCities();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFE0F4FF), Color(0xFFB8E4FF)],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(),
                const SizedBox(height: 20),
                _buildSearchField(),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Ibu Kota Provinsi',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: const Color(0xFF173B57),
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    ),
                    Text(
                      '${cities.length} kota',
                      style: const TextStyle(
                        color: Color(0xFF496A82),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: cities.isEmpty
                      ? _buildEmptySearch()
                      : GridView.builder(
                          padding: const EdgeInsets.only(bottom: 20),
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 14,
                            mainAxisSpacing: 14,
                            childAspectRatio: 0.78,
                          ),
                          itemCount: cities.length,
                          itemBuilder: (context, index) {
                            final city = cities[index];
                            return _buildCityCard(city);
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.58),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: 0.75)),
          ),
          child: const Icon(
            Icons.air_rounded,
            color: Color(0xFF1676A8),
            size: 28,
          ),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Udara Indonesia',
                style: TextStyle(
                  color: Color(0xFF173B57),
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
              SizedBox(height: 2),
              Text(
                'Pantau kualitas udara di sekitarmu',
                style: TextStyle(color: Color(0xFF496A82), fontSize: 12),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: _refreshData,
          tooltip: 'Muat ulang data',
          style: IconButton.styleFrom(
            backgroundColor: Colors.white.withValues(alpha: 0.55),
            foregroundColor: const Color(0xFF1676A8),
          ),
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
    );
  }

  Widget _buildSearchField() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.48),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.7)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF27739B).withValues(alpha: 0.08),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _query = value),
            style: const TextStyle(
              color: Color(0xFF173B57),
              fontWeight: FontWeight.w500,
            ),
            decoration: InputDecoration(
              hintText: 'Cari kota atau provinsi...',
              hintStyle: const TextStyle(color: Color(0xFF6D899D)),
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: Color(0xFF3188B5),
              ),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Hapus pencarian',
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Color(0xFF56758A),
                      ),
                    ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 17),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptySearch() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.location_searching_rounded,
            size: 42,
            color: const Color(0xFF357A9E).withValues(alpha: 0.7),
          ),
          const SizedBox(height: 10),
          const Text(
            'Kota atau provinsi tidak ditemukan',
            style: TextStyle(
              color: Color(0xFF496A82),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCityCard(CityCoordinate city) {
    return FutureBuilder<StationAirQuality>(
      future: _dataFor(city),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildGlassCard(
            city: city,
            child: const Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              ),
            ),
          );
        }

        if (snapshot.hasError) {
          final errorMessage = snapshot.error.toString().replaceFirst(
            RegExp(r'^Exception:\s*'),
            '',
          );
          return _buildGlassCard(
            city: city,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.cloud_off_rounded, color: Color(0xFF718A9A)),
                const SizedBox(height: 8),
                Text(
                  errorMessage,
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF496A82),
                    fontSize: 11,
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _refreshCity(city),
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text('Coba lagi'),
                ),
              ],
            ),
          );
        }

        final data = snapshot.data;
        if (data == null) {
          return _buildGlassCard(
            city: city,
            child: const Center(child: Text('Belum ada data')),
          );
        }

        if (!data.hasStation) {
          return _buildNoStationCard(city, data);
        }

        final pm25 = _readingFor(data.readings, 'PM25');
        final pm10 = _readingFor(data.readings, 'PM10');
        final status = _statusFor(pm25);

        return _buildGlassCard(
          city: city,
          status: status,
          onTap: () => _showDetails(city, data, status),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      city.city,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: status.useLightText
                            ? Colors.white
                            : const Color(0xFF173B57),
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        height: 1.12,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => _refreshCity(city),
                    tooltip: 'Perbarui ${city.city}',
                    visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints.tightFor(
                      width: 28,
                      height: 28,
                    ),
                    padding: EdgeInsets.zero,
                    icon: const Icon(Icons.refresh_rounded, size: 17),
                  ),
                  Icon(
                    status.icon,
                    color: status.useLightText
                        ? Colors.white
                        : const Color(0xFF31566E),
                    size: 21,
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                city.province,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: status.useLightText
                      ? Colors.white.withValues(alpha: 0.8)
                      : const Color(0xFF496A82),
                  fontSize: 11,
                ),
              ),
              if (data.isNearbyFallback) ...[
                const SizedBox(height: 7),
                _buildNearbyBadge(),
              ],
              const Spacer(),
              Text(
                pm25 == null ? 'PM2.5' : 'PM2.5 · ${pm25.unit}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: status.useLightText
                      ? Colors.white.withValues(alpha: 0.78)
                      : const Color(0xFF496A82),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                pm25 == null ? '--' : pm25.value.toStringAsFixed(1),
                style: TextStyle(
                  color: status.useLightText
                      ? Colors.white
                      : const Color(0xFF173B57),
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 8),
              _buildStatusBadge(status),
              if (pm25 == null && pm10 != null) ...[
                const SizedBox(height: 5),
                Text(
                  'PM10 ${pm10.value.toStringAsFixed(1)} ${pm10.unit}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: status.useLightText
                        ? Colors.white
                        : const Color(0xFF496A82),
                    fontSize: 10,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildNoStationCard(CityCoordinate city, StationAirQuality data) {
    return _buildGlassCard(
      city: city,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  city.city,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF173B57),
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => _refreshCity(city),
                tooltip: 'Perbarui ${city.city}',
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints.tightFor(
                  width: 28,
                  height: 28,
                ),
                padding: EdgeInsets.zero,
                icon: const Icon(Icons.refresh_rounded, size: 17),
              ),
            ],
          ),
          Text(
            city.province,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Color(0xFF496A82), fontSize: 11),
          ),
          const Spacer(),
          const Text(
            'Belum ada stasiun ≤25 km',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Color(0xFF31566E),
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            data.nearbySearchAttempted
                ? 'Pencarian area sekitar belum menemukan stasiun.'
                : 'Cari titik sekitar kota untuk memperluas pencarian.',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Color(0xFF496A82), fontSize: 10),
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _searchNearby(city),
              icon: const Icon(Icons.travel_explore_rounded, size: 16),
              label: Text(
                data.nearbySearchAttempted
                    ? 'Cari lagi sekitar'
                    : 'Cari stasiun sekitar',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              style: OutlinedButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                foregroundColor: const Color(0xFF176D9A),
                side: BorderSide(
                  color: const Color(0xFF176D9A).withValues(alpha: 0.35),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNearbyBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Text(
        'Stasiun sekitar',
        maxLines: 1,
        style: TextStyle(
          color: Color(0xFF31566E),
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildGlassCard({
    required CityCoordinate city,
    required Widget child,
    _AirQualityStatus? status,
    VoidCallback? onTap,
  }) {
    var pressed = false;

    return StatefulBuilder(
      builder: (context, setCardState) {
        void setPressed(bool value) {
          if (pressed != value) setCardState(() => pressed = value);
        }

        return GestureDetector(
          onTapDown: onTap == null ? null : (_) => setPressed(true),
          onTapUp: onTap == null
              ? null
              : (_) {
                  setPressed(false);
                  onTap();
                },
          onTapCancel: onTap == null ? null : () => setPressed(false),
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 150),
            opacity: pressed ? 0.78 : 1,
            child: AnimatedScale(
              duration: const Duration(milliseconds: 150),
              scale: pressed ? 0.96 : 1,
              curve: Curves.easeOut,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: status?.useLightText == true
                            ? [
                                status!.color.withValues(alpha: 0.94),
                                status.color.withValues(alpha: 0.78),
                              ]
                            : [
                                Colors.white.withValues(alpha: 0.68),
                                (status?.color ?? Colors.white).withValues(
                                  alpha: status == null ? 0.42 : 0.34,
                                ),
                              ],
                      ),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.45),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF2D7194).withValues(alpha: 0.13),
                          blurRadius: 18,
                          offset: const Offset(0, 9),
                        ),
                      ],
                    ),
                    child: child,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatusBadge(_AirQualityStatus status) {
    final textColor = status.useLightText
        ? Colors.white
        : const Color(0xFF173B57);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: status.useLightText
            ? Colors.white.withValues(alpha: 0.16)
            : Colors.white.withValues(alpha: 0.52),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.category,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: textColor,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Future<void> _showDetails(
    CityCoordinate city,
    StationAirQuality data,
    _AirQualityStatus status,
  ) async {
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Tutup detail kualitas udara',
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (context, animation, secondaryAnimation) {
        final pm25 = _readingFor(data.readings, 'PM25');
        final pm10 = _readingFor(data.readings, 'PM10');
        final localTime = _localTimeFor(city);

        return Material(
          type: MaterialType.transparency,
          child: Stack(
            children: [
              Positioned.fill(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                  child: ColoredBox(color: Colors.black.withValues(alpha: 0.2)),
                ),
              ),
              Center(
                child: FadeTransition(
                  opacity: CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOut,
                  ),
                  child: ScaleTransition(
                    scale: CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeOutBack,
                    ),
                    child: _buildDetailsPanel(
                      city: city,
                      data: data,
                      status: status,
                      pm25: pm25,
                      pm10: pm10,
                      localTime: localTime,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDetailsPanel({
    required CityCoordinate city,
    required StationAirQuality data,
    required _AirQualityStatus status,
    required PollutantReading? pm25,
    required PollutantReading? pm10,
    required String localTime,
  }) {
    final textColor = status.useLightText
        ? Colors.white
        : const Color(0xFF173B57);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(
              constraints: BoxConstraints(
                maxWidth: 440,
                maxHeight: MediaQuery.of(context).size.height * 0.82,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: status.useLightText
                      ? [
                          status.color.withValues(alpha: 0.96),
                          status.color.withValues(alpha: 0.84),
                        ]
                      : [
                          Colors.white.withValues(alpha: 0.92),
                          status.color.withValues(alpha: 0.76),
                        ],
                ),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: Colors.white.withValues(alpha: 0.72)),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF153C56).withValues(alpha: 0.2),
                    blurRadius: 32,
                    offset: const Offset(0, 16),
                  ),
                ],
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                city.city,
                                style: TextStyle(
                                  color: textColor,
                                  fontSize: 23,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                city.province,
                                style: TextStyle(
                                  color: textColor.withValues(alpha: 0.75),
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Tutup',
                          onPressed: () => Navigator.of(context).pop(),
                          icon: Icon(Icons.close_rounded, color: textColor),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _buildStatusBadge(status),
                    if (data.isNearbyFallback) ...[
                      const SizedBox(height: 8),
                      _buildNearbyBadge(),
                    ],
                    const SizedBox(height: 20),
                    _detailRow(
                      icon: Icons.location_on_outlined,
                      label: 'Stasiun',
                      value: data.stationName,
                      textColor: textColor,
                    ),
                    if (data.distanceMeters != null) ...[
                      const SizedBox(height: 14),
                      _detailRow(
                        icon: Icons.social_distance_rounded,
                        label: 'Jarak dari pusat kota',
                        value:
                            '${(data.distanceMeters! / 1000).toStringAsFixed(1)} km',
                        textColor: textColor,
                      ),
                    ],
                    if (data.stationLatitude != null &&
                        data.stationLongitude != null) ...[
                      const SizedBox(height: 14),
                      _detailRow(
                        icon: Icons.my_location_rounded,
                        label: 'Koordinat stasiun',
                        value:
                            '${data.stationLatitude!.toStringAsFixed(4)}, ${data.stationLongitude!.toStringAsFixed(4)}',
                        textColor: textColor,
                      ),
                    ],
                    const SizedBox(height: 14),
                    _detailRow(
                      icon: Icons.grain_rounded,
                      label: 'PM2.5',
                      value: _formatReading(pm25),
                      textColor: textColor,
                    ),
                    const SizedBox(height: 14),
                    _detailRow(
                      icon: Icons.blur_on_rounded,
                      label: 'PM10',
                      value: _formatReading(pm10),
                      textColor: textColor,
                    ),
                    const SizedBox(height: 16),
                    Divider(color: textColor.withValues(alpha: 0.2)),
                    const SizedBox(height: 10),
                    _detailRow(
                      icon: Icons.health_and_safety_outlined,
                      label: 'Rekomendasi',
                      value: status.precaution,
                      textColor: textColor,
                    ),
                    const SizedBox(height: 16),
                    _detailRow(
                      icon: Icons.schedule_rounded,
                      label: 'Waktu lokal saat dilihat',
                      value: localTime,
                      textColor: textColor,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _detailRow({
    required IconData icon,
    required String label,
    required String value,
    required Color textColor,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 19, color: textColor.withValues(alpha: 0.85)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: textColor.withValues(alpha: 0.72),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  color: textColor,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}