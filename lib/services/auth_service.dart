import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config.dart';

class AuthService {
  static Future<bool> login(String email, String pin) async {
    final uri = Uri.parse('${AppConfig.baseUrl}/api/auth/login'); // ajusta ruta
    final res = await http
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'username': email, 'password': pin}),
        )
        .timeout(const Duration(seconds: 8));

    if (res.statusCode == 200) {
      // final data = jsonDecode(res.body); // tokens, etc.
      return true;
    }
    return false;
  }

  static Future<String> health() async {
    try {
      print('🤗☺😚😑😏🤗  -> ${AppConfig.baseUrl}/api/auth/health');
      final res = await http
          .get(Uri.parse('${AppConfig.baseUrl}/api/auth/health'))
          .timeout(const Duration(seconds: 4));
      return '${res.statusCode} ${res.body}';
    } catch (e) {
      return 'ERROR: $e';
    }
  }
}