import 'dart:convert';
import 'package:http/http.dart' as http;

class HitokotoService {
  static const String _apiUrl =
      'https://v1.hitokoto.cn/?c=a&c=b&c=c&c=d&c=h&c=i&c=k&encode=text';

  /// No replacement text on failure. The home page keeps the last good quote.
  static Future<String?> fetchHitokoto() async {
    final client = http.Client();
    try {
      final response = await client
          .get(Uri.parse(_apiUrl))
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return null;
      final type =
          response.headers['content-type']
              ?.split(';')
              .first
              .trim()
              .toLowerCase();
      if (type != null && type != 'text/plain') return null;
      final text = utf8.decode(response.bodyBytes).trim();
      return text.isEmpty ? null : text;
    } on Exception {
      return null;
    } finally {
      client.close();
    }
  }
}
