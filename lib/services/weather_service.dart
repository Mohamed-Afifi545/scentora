import 'dart:convert';
import 'package:http/http.dart' as http;

class WeatherCity {
  final String name;
  final String country;
  final double lat;
  final double lon;

  const WeatherCity({
    required this.name,
    required this.country,
    required this.lat,
    required this.lon,
  });

  String get displayLabel => country.isEmpty ? name : '$name, $country';
}

class LiveWeatherInfo {
  final String city;
  final double temperatureC;
  final double feelsLikeC;
  final int humidity;
  final int weatherCode;
  final bool isDay;
  final String weatherBucket; // 'warm' | 'mild' | 'cool'

  const LiveWeatherInfo({
    required this.city,
    required this.temperatureC,
    required this.feelsLikeC,
    required this.humidity,
    required this.weatherCode,
    required this.isDay,
    required this.weatherBucket,
  });

  bool get isHighHumidity => humidity >= 65;

  String get conditionEmoji {
    if (weatherCode >= 95) return '⛈️';
    if (weatherCode >= 71) return '❄️';
    if (weatherCode >= 51) return '🌧️';
    if (weatherCode >= 45) return '🌫️';
    if (weatherCode >= 2) return isDay ? '⛅' : '☁️';
    return isDay ? '☀️' : '🌙';
  }

  String conditionLabel(bool isArabic) {
    if (weatherCode >= 95) return isArabic ? 'عاصفة رعدية' : 'Thunderstorm';
    if (weatherCode >= 71) return isArabic ? 'ثلج / بارد جداً' : 'Snow / Freezing';
    if (weatherCode >= 51) return isArabic ? 'ممطر' : 'Rainy';
    if (weatherCode >= 45) return isArabic ? 'ضبابي' : 'Foggy';
    if (weatherCode >= 2) return isArabic ? 'غائم جزئياً' : 'Partly Cloudy';
    return isDay
        ? (isArabic ? 'مشمس وصافي' : 'Clear & Sunny')
        : (isArabic ? 'ليل صافي' : 'Clear Night');
  }

  /// Humidity- & temperature-aware fragrance wear advice.
  String scentAdvice(bool isArabic) {
    if (temperatureC >= 28 && isHighHumidity) {
      return isArabic
          ? 'جو حار ورطوبة عالية ($humidity%) — ركّز على الحمضيات والمائي والشاي وقلّل السويت التقيل.'
          : 'Hot & humid ($humidity%) — reach for crisp citrus, aquatic & airy musks; avoid heavy cloying sweets.';
    }
    if (temperatureC >= 26) {
      return isArabic
          ? 'جو دافي/حار — العطور المنعشة والفواكه والزهور الخفيفة هتألق النهاردة.'
          : 'Warm weather — fresh, fruity, and breezy florals will shine without overpowering.';
    }
    if (temperatureC <= 17) {
      return isArabic
          ? 'جو بارد مثالي! طلّع الفانيليا والعنبر والعود والتوابل الدافية للفوحان والثبات.'
          : 'Crisp cool air — ideal for rich vanilla, amber, oud, and warm spicy powerhouses!';
    }
    return isArabic
        ? 'جو معتدل ولطيف — يوم مثالي للعطور المتوازنة والأخشاب الناعمة واللايرنج.'
        : 'Pleasant mild weather — great day for versatile florals, soft woods, or creative layering.';
  }
}

class WeatherService {
  static const List<WeatherCity> presetCities = [
    WeatherCity(name: 'Cairo', country: 'Egypt', lat: 30.0444, lon: 31.2357),
    WeatherCity(name: 'Alexandria', country: 'Egypt', lat: 31.2001, lon: 29.9187),
    WeatherCity(name: 'Giza', country: 'Egypt', lat: 30.0131, lon: 31.2089),
    WeatherCity(name: 'Riyadh', country: 'Saudi Arabia', lat: 24.7136, lon: 46.6753),
    WeatherCity(name: 'Jeddah', country: 'Saudi Arabia', lat: 21.4858, lon: 39.1925),
    WeatherCity(name: 'Dubai', country: 'UAE', lat: 25.2048, lon: 55.2708),
    WeatherCity(name: 'Kuwait City', country: 'Kuwait', lat: 29.3759, lon: 47.9774),
    WeatherCity(name: 'Doha', country: 'Qatar', lat: 25.2854, lon: 51.5310),
    WeatherCity(name: 'Amman', country: 'Jordan', lat: 31.9454, lon: 35.9284),
    WeatherCity(name: 'Casablanca', country: 'Morocco', lat: 33.5731, lon: -7.5898),
    WeatherCity(name: 'London', country: 'UK', lat: 51.5072, lon: -0.1276),
    WeatherCity(name: 'Paris', country: 'France', lat: 48.8566, lon: 2.3522),
  ];

  /// Fetches live temperature, feels-like, humidity, day/night & condition via
  /// 100% free Open-Meteo API (no API key required).
  static Future<LiveWeatherInfo> fetchWeatherForCoords({
    required String city,
    required double lat,
    required double lon,
  }) async {
    final weatherUri = Uri.parse(
      'https://api.open-meteo.com/v1/forecast'
      '?latitude=$lat&longitude=$lon'
      '&current=temperature_2m,apparent_temperature,relative_humidity_2m,is_day,weather_code',
    );
    final wRes = await http.get(weatherUri).timeout(const Duration(seconds: 9));
    if (wRes.statusCode != 200) {
      throw Exception('Weather fetch failed (${wRes.statusCode})');
    }
    final wJson = jsonDecode(wRes.body) as Map<String, dynamic>;
    final cur = (wJson['current'] as Map<String, dynamic>?) ?? const {};
    final temp = (cur['temperature_2m'] as num?)?.toDouble() ?? 22.0;
    final feels = (cur['apparent_temperature'] as num?)?.toDouble() ?? temp;
    final humidity = (cur['relative_humidity_2m'] as num?)?.round() ?? 50;
    final code = (cur['weather_code'] as num?)?.toInt() ?? 0;
    final isDay = ((cur['is_day'] as num?)?.toInt() ?? 1) == 1;

    final bucket = temp >= 26.0
        ? 'warm'
        : temp <= 17.0
            ? 'cool'
            : 'mild';

    return LiveWeatherInfo(
      city: city,
      temperatureC: temp,
      feelsLikeC: feels,
      humidity: humidity.clamp(0, 100),
      weatherCode: code,
      isDay: isDay,
      weatherBucket: bucket,
    );
  }

  /// Auto-detects user's approximate city via free ipwho.is, then fetches live Open-Meteo data.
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
    return fetchWeatherForCoords(city: city, lat: lat, lon: lon);
  }

  /// Free city geocoding search via Open-Meteo (zero API key needed).
  static Future<List<WeatherCity>> searchCities(String query) async {
    final q = query.trim();
    if (q.length < 2) return presetCities;
    final uri = Uri.parse(
      'https://geocoding-api.open-meteo.com/v1/search'
      '?name=${Uri.encodeQueryComponent(q)}&count=6&language=en&format=json',
    );
    final res = await http.get(uri).timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) return const [];
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final results = (data['results'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    return results
        .map((r) => WeatherCity(
              name: (r['name'] ?? '').toString(),
              country: (r['country'] ?? '').toString(),
              lat: (r['latitude'] as num?)?.toDouble() ?? 30.0444,
              lon: (r['longitude'] as num?)?.toDouble() ?? 31.2357,
            ))
        .where((c) => c.name.isNotEmpty)
        .toList();
  }
}
