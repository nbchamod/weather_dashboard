import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/weather_model.dart';

class WeatherService {
  static String buildUrl(String lat, String lon) {
    // Build with many decimals to clearly show the exact request
    return 'https://api.open-meteo.com/v1/forecast?latitude=$lat&longitude=$lon&current_weather=true';
  }

  static Future<WeatherModel?> fetch(String url) async {
    final response =
        await http.get(Uri.parse(url)).timeout(const Duration(seconds: 10));
    if (response.statusCode == 200) {
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      if (json.containsKey('current_weather')) {
        return WeatherModel.fromJson(json);
      }
    }
    return null;
  }
}
