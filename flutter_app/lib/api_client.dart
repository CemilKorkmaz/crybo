/// HTTP katmanı. Tüm API çağrıları buradan geçer.
/// Hata durumunda ApiException fırlatır; ekranlar bunu yakalayıp
/// kullanıcıya kırmızı kart gösterir.
import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

class ApiException implements Exception {
  final String message;
  ApiException(this.message);

  @override
  String toString() => message;
}

/// GET isteği atar ve decoded sonucu döndürür.
/// JSON değilse (örn. numbersapi düz metin) ham string döner.
Future<dynamic> apiGet(String url) async {
  http.Response resp;
  try {
    resp = await http
        .get(Uri.parse(url))
        .timeout(const Duration(seconds: 15));
  } on TimeoutException {
    throw ApiException('Zaman aşımı (15 sn). Bağlantını kontrol et.');
  } catch (e) {
    throw ApiException('İstek başarısız: $e');
  }
  if (resp.statusCode >= 400) {
    final body = resp.body;
    final clipped =
        body.length > 200 ? '${body.substring(0, 200)}...' : body;
    throw ApiException('HTTP ${resp.statusCode}\n$clipped');
  }
  final body = utf8.decode(resp.bodyBytes);
  try {
    return jsonDecode(body);
  } catch (_) {
    return body; // düz metin dönen API'ler için
  }
}

/// JSON'u (ya da düz metni) girintili okunabilir string'e çevirir.
Future<String> apiJsonPretty(String url) async {
  final data = await apiGet(url);
  if (data is String) return data;
  return const JsonEncoder.withIndent('  ').convert(data);
}
