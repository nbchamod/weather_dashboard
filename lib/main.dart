import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'models/weather_model.dart';
import 'services/weather_service.dart';

void main() {
  runApp(const WeatherApp());
}

class WeatherApp extends StatelessWidget {
  const WeatherApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Personalized Weather Dashboard',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1E88E5),
          brightness: Brightness.light,
        ),
        fontFamily: 'SF Pro Display',
        textTheme: const TextTheme(
          headlineLarge:
              TextStyle(fontWeight: FontWeight.w300, letterSpacing: -0.5),
          headlineMedium: TextStyle(fontWeight: FontWeight.w400),
          titleLarge: TextStyle(fontWeight: FontWeight.w600),
          bodyLarge: TextStyle(fontWeight: FontWeight.w400),
        ),
      ),
      home: const WeatherHome(),
    );
  }
}

class WeatherHome extends StatefulWidget {
  const WeatherHome({super.key});
  @override
  State<WeatherHome> createState() => _WeatherHomeState();
}

class _WeatherHomeState extends State<WeatherHome> {
  final _indexController = TextEditingController(text: '194174B');
  bool _loading = false;
  String? _error;
  WeatherModel? _weather;
  String? _requestUrl;
  String? _lastUpdated;
  bool _isCached = false;

  @override
  void initState() {
    super.initState();
    _loadCachedResult();
  }

  @override
  void dispose() {
    _indexController.dispose();
    super.dispose();
  }

  void _setError(String? err) {
    setState(() {
      _error = err;
      _loading = false;
    });
  }

  Future<void> _loadCachedResult() async {
    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getString('last_success');
    final cachedUrl = prefs.getString('last_request_url');
    final cachedTime = prefs.getString('last_update_time');
    if (cached != null) {
      try {
        final json = jsonDecode(cached) as Map<String, dynamic>;
        setState(() {
          _weather = WeatherModel.fromJson(json);
          _requestUrl = cachedUrl;
          _lastUpdated = cachedTime;
          _isCached = true;
        });
      } catch (_) {
        // ignore
      }
    }
  }

  Map<String, double> _computeCoords(String index) {
    // Assumes index has at least 4 chars (assignment allows pre-filled)
    final cleaned = index.trim();
    final firstTwo =
        int.tryParse(cleaned.length >= 2 ? cleaned.substring(0, 2) : '0') ?? 0;
    final nextTwo =
        int.tryParse(cleaned.length >= 4 ? cleaned.substring(2, 4) : '0') ?? 0;
    final lat = 5 + (firstTwo / 10.0);
    final lon = 79 + (nextTwo / 10.0);
    return {'lat': lat, 'lon': lon};
  }

  Future<void> _fetchWeather() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
      _isCached = false;
    });

    final index = _indexController.text.trim();
    if (index.length < 4) {
      _setError('Index must have at least 4 characters (e.g., 194174B)');
      return;
    }

    final coords = _computeCoords(index);
    final lat = coords['lat']!;
    final lon = coords['lon']!;

    final url = WeatherService.buildUrl(lat.toString(), lon.toString());
    setState(() {
      _requestUrl = url;
    });

    try {
      final res = await WeatherService.fetch(url);
      if (res != null) {
        final now = DateTime.now();
        final formatted = DateFormat('yyyy-MM-dd HH:mm:ss').format(now);
        setState(() {
          _weather = res;
          _lastUpdated = formatted;
          _isCached = false;
        });
        // save to cache
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('last_success', jsonEncode(res.toJson()));
        await prefs.setString('last_request_url', url);
        await prefs.setString('last_update_time', formatted);
      } else {
        _setError('Failed to parse weather response.');
      }
    } catch (e) {
      // On error, try to show cached
      final prefs = await SharedPreferences.getInstance();
      final cached = prefs.getString('last_success');
      if (cached != null) {
        try {
          final json = jsonDecode(cached) as Map<String, dynamic>;
          setState(() {
            _weather = WeatherModel.fromJson(json);
            _isCached = true;
            _lastUpdated = prefs.getString('last_update_time');
            _error = 'Network error — showing cached result.';
          });
        } catch (_) {
          _setError('Network error: ${e.toString()}');
        }
      } else {
        _setError('Network error: ${e.toString()}');
      }
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  String _getWeatherDescription(int code) {
    switch (code) {
      case 0:
        return "Clear Sky";
      case 1:
        return "Mainly Clear";
      case 2:
        return "Partly Cloudy";
      case 3:
        return "Overcast";
      case 45:
      case 48:
        return "Foggy";
      case 51:
      case 53:
      case 55:
        return "Drizzle";
      case 61:
      case 63:
      case 65:
        return "Rain";
      case 66:
      case 67:
        return "Freezing Rain";
      case 71:
      case 73:
      case 75:
        return "Snow";
      case 77:
        return "Snow Grains";
      case 80:
      case 81:
      case 82:
        return "Rain Showers";
      case 85:
      case 86:
        return "Snow Showers";
      case 95:
        return "Thunderstorm";
      case 96:
      case 99:
        return "Thunderstorm with Hail";
      default:
        return "Unknown";
    }
  }

  IconData _getWeatherIcon(int code) {
    switch (code) {
      case 0:
      case 1:
        return Icons.wb_sunny;
      case 2:
        return Icons.wb_cloudy;
      case 3:
        return Icons.cloud;
      case 45:
      case 48:
        return Icons.foggy;
      case 51:
      case 53:
      case 55:
      case 61:
      case 63:
      case 65:
      case 80:
      case 81:
      case 82:
        return Icons.grain;
      case 66:
      case 67:
        return Icons.ac_unit;
      case 71:
      case 73:
      case 75:
      case 77:
      case 85:
      case 86:
        return Icons.ac_unit;
      case 95:
      case 96:
      case 99:
        return Icons.flash_on;
      default:
        return Icons.help_outline;
    }
  }

  Color _getWeatherGradientStart(int code) {
    if (code == 0 || code == 1)
      return const Color(0xFF87CEEB); // Clear sky - light blue
    if (code == 2) return const Color(0xFF87CEEB); // Partly cloudy
    if (code == 3)
      return const Color(0xFFB0C4DE); // Overcast - light steel blue
    if (code >= 51 && code <= 67)
      return const Color(0xFF708090); // Rain/drizzle - slate gray
    if (code >= 71 && code <= 86)
      return const Color(0xFFDCDCDC); // Snow - gainsboro
    if (code >= 95)
      return const Color(0xFF2F4F4F); // Thunderstorm - dark slate gray
    return const Color(0xFF87CEEB); // Default
  }

  Color _getWeatherGradientEnd(int code) {
    if (code == 0 || code == 1)
      return const Color(0xFF1E90FF); // Clear sky - dodger blue
    if (code == 2) return const Color(0xFF4682B4); // Partly cloudy - steel blue
    if (code == 3)
      return const Color(0xFF778899); // Overcast - light slate gray
    if (code >= 51 && code <= 67)
      return const Color(0xFF483D8B); // Rain/drizzle - dark slate blue
    if (code >= 71 && code <= 86)
      return const Color(0xFFA9A9A9); // Snow - dark gray
    if (code >= 95)
      return const Color(0xFF191970); // Thunderstorm - midnight blue
    return const Color(0xFF1E90FF); // Default
  }

  Widget _buildWeatherCard() {
    if (_loading) {
      return Container(
        height: 240,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF87CEEB), Color(0xFF1E90FF)],
          ),
        ),
        child: const Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
          ),
        ),
      );
    }

    if (_error != null && _weather == null) {
      return Container(
        height: 240,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFF6B6B), Color(0xFFEE5A52)],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, color: Colors.white, size: 48),
              const SizedBox(height: 16),
              Text(
                _error!,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    if (_weather == null) {
      return Container(
        height: 240,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFE8E8E8), Color(0xFFBDBDBD)],
          ),
        ),
        child: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.cloud_queue, color: Colors.white70, size: 64),
              SizedBox(height: 16),
              Text(
                'Enter your student index and tap\n"Get Weather" to view forecast',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    final weatherCode = _weather!.weathercode;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _getWeatherGradientStart(weatherCode),
            _getWeatherGradientEnd(weatherCode),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: _getWeatherGradientEnd(weatherCode).withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${_weather!.temperature.round()}°',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 64,
                      fontWeight: FontWeight.w300,
                      height: 0.9,
                    ),
                  ),
                  Text(
                    _getWeatherDescription(weatherCode),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              Icon(
                _getWeatherIcon(weatherCode),
                color: Colors.white,
                size: 80,
              ),
            ],
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    children: [
                      const Icon(Icons.air, color: Colors.white70, size: 24),
                      const SizedBox(height: 8),
                      Text(
                        'Wind Speed',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.8),
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${_weather!.windspeed.toStringAsFixed(1)} m/s',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 1,
                  height: 60,
                  color: Colors.white.withOpacity(0.3),
                ),
                Expanded(
                  child: Column(
                    children: [
                      const Icon(Icons.code, color: Colors.white70, size: 24),
                      const SizedBox(height: 8),
                      Text(
                        'Weather Code',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.8),
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${_weather!.weathercode}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (_lastUpdated != null) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Icon(
                  _isCached ? Icons.cached : Icons.refresh,
                  color: Colors.white70,
                  size: 16,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Updated: ${_lastUpdated!} ${_isCached ? "(cached)" : ""}',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.3),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning, color: Colors.white, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _error!,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildResultCard() {
    return _buildWeatherCard();
  }

  @override
  Widget build(BuildContext context) {
    final coords = _computeCoords(_indexController.text);
    final latStr = coords['lat']!.toStringAsFixed(2);
    final lonStr = coords['lon']!.toStringAsFixed(2);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 20),
                // Header
                const Text(
                  'Weather',
                  style: TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.w300,
                    color: Color(0xFF2C3E50),
                    letterSpacing: -1,
                  ),
                ),
                const Text(
                  'Dashboard',
                  style: TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF3498DB),
                    letterSpacing: -1,
                  ),
                ),
                const SizedBox(height: 30),

                // Input Card
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 20,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Student Index',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF2C3E50),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _indexController,
                        decoration: InputDecoration(
                          hintText: 'e.g., 194174B',
                          hintStyle: TextStyle(
                            color: Colors.grey[400],
                            fontWeight: FontWeight.w400,
                          ),
                          filled: true,
                          fillColor: const Color(0xFFF8F9FA),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: Color(0xFF3498DB),
                              width: 2,
                            ),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 16,
                          ),
                        ),
                        onChanged: (_) {
                          setState(() {}); // update coords display
                        },
                      ),
                      const SizedBox(height: 20),

                      // Coordinates Display
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8F9FA),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFFE9ECEF),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.location_on,
                              color: Color(0xFF3498DB),
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Coordinates',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey[600],
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '$latStr°N, $lonStr°E',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF2C3E50),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Action Buttons
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton(
                              onPressed: _loading ? null : _fetchWeather,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF3498DB),
                                foregroundColor: Colors.white,
                                elevation: 0,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                disabledBackgroundColor: Colors.grey[300],
                              ),
                              child: _loading
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                          Colors.white,
                                        ),
                                      ),
                                    )
                                  : const Text(
                                      'Get Weather',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          OutlinedButton(
                            onPressed: _loading
                                ? null
                                : () {
                                    setState(() {
                                      _indexController.text = '';
                                      _weather = null;
                                      _requestUrl = null;
                                      _lastUpdated = null;
                                      _error = null;
                                      _isCached = false;
                                    });
                                  },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF6C757D),
                              side: const BorderSide(
                                color: Color(0xFFDEE2E6),
                                width: 1.5,
                              ),
                              padding: const EdgeInsets.symmetric(
                                vertical: 16,
                                horizontal: 24,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text(
                              'Clear',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Weather Card
                _buildResultCard(),

                // Request URL (if available)
                if (_requestUrl != null) ...[
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.api,
                              color: Color(0xFF6C757D),
                              size: 18,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'API Request',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF6C757D),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _requestUrl!,
                          style: TextStyle(
                            fontSize: 11,
                            fontFamily: 'monospace',
                            color: Colors.grey[700],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 30),

                // Footer
                Center(
                  child: Column(
                    children: [
                      Text(
                        'Assignment: IN3510',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Personalized Weather Dashboard',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[500],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
