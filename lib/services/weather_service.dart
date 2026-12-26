import 'dart:convert';
import 'package:http/http.dart' as http;

class LiveWeatherInfo {
  final String city;
  final double temperatureC;
  final String weatherBucket; // 'warm' | 'mild' | 'cool'

  const LiveWeatherInfo({
    required this.city,
    required this.temperatureC,
    required this.weatherBucket,
  });
}

class WeatherService {
  /// Fetches current city & temperature using 100% free, no-key APIs
  /// (ipwho.is for city/lat/lon + Open-Meteo for live temperature).
  static Future<LiveWeatherInfo> fetchCurrentWeather() async {
    final geoRes = await http
        .get(Uri.parse('https://ipwho.is/'))
        .timeout(const Duration(seconds: 8));
    if (geoRes.statusCode != 200) {
      throw Exception('Location lookup failed');
    }
    final geo = jsonDecode(geoRes.body) as Map<String, dynamic>;
    final lat = (geo['latitude'] as num?)?.toDouble();
    final lon = (geo['longitude'] as num?)?.toDouble();
    final city = (geo['city'] as String?) ?? 'Your Area';
    if (lat == null || lon == null) {
      throw Exception('Coordinates unavailable');
    }

    final weatherUri = Uri.parse(
      'https://api.open-meteo.com/v1/forecast?latitude=$lat&longitude=$lon&current=temperature_2m',
    );
    final wRes = await http.get(weatherUri).timeout(const Duration(seconds: 8));
    if (wRes.statusCode != 200) {
      throw Exception('Weather fetch failed');
    }
    final wJson = jsonDecode(wRes.body) as Map<String, dynamic>;
    final temp =
        ((wJson['current']?['temperature_2m']) as num?)?.toDouble() ?? 22.0;

    final bucket = temp >= 26.0
        ? 'warm'
        : temp <= 17.0
            ? 'cool'
            : 'mild';

    return LiveWeatherInfo(
      city: city,
      temperatureC: temp,
      weatherBucket: bucket,
    );
  }
}
