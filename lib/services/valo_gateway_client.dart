import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ValoGatewayException implements Exception {
  const ValoGatewayException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class ValoGatewayClient {
  ValoGatewayClient({SupabaseClient? client, http.Client? httpClient})
      : _supabase = client ?? Supabase.instance.client,
        _http = httpClient ?? http.Client();

  static const _baseUrl =
      'https://ksfndiwercwftogfeqlm.supabase.co/functions/v1/valo-gateway';
  static const _publishableKey =
      'sb_publishable_euJ--wLEXFc9VnNI3H_LLw_sJa6hiCg';

  final SupabaseClient _supabase;
  final http.Client _http;

  Map<String, String> get _headers {
    final token = _supabase.auth.currentSession?.accessToken;
    if (token == null || token.isEmpty) {
      throw const ValoGatewayException('Log eerst in om Valo.Vision te gebruiken.');
    }
    return {
      'apikey': _publishableKey,
      'Authorization': 'Bearer $token',
      'Accept': 'application/json',
    };
  }

  Future<Map<String, dynamic>> scan({
    required XFile image,
    required String game,
    String? language,
    bool multi = false,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$_baseUrl${multi ? '/scan/multi' : '/scan'}'),
    )..headers.addAll(_headers);
    request.fields['game'] = game;
    if (language != null && language.isNotEmpty) {
      request.fields['language'] = language;
    }
    try {
      // Read the selected photo into memory before opening the network request.
      // This avoids Android content-URI/file-stream interruptions during multipart upload.
      final bytes = await image.readAsBytes();
      if (bytes.isEmpty) {
        throw const ValoGatewayException('De gekozen foto bevat geen afbeeldingsgegevens.');
      }
      // Explicitly declare the real image MIME type. MultipartFile.fromBytes
      // otherwise defaults to application/octet-stream, which Valo rejects (415).
      final mime = _detectImageMime(bytes);
      if (mime == null) {
        throw const ValoGatewayException(
          'Dit fotoformaat wordt niet ondersteund. Kies een JPEG-, PNG- of WebP-afbeelding.',
          statusCode: 415,
        );
      }
      final extension = switch (mime) {
        'image/jpeg' => 'jpg',
        'image/png' => 'png',
        'image/webp' => 'webp',
        _ => 'jpg',
      };
      request.files.add(http.MultipartFile.fromBytes(
        'image',
        bytes,
        filename: 'card-image.$extension',
        contentType: MediaType.parse(mime),
      ));
      final streamed = await _http.send(request).timeout(const Duration(seconds: 90));
      final response = await http.Response.fromStream(streamed);
      return _decode(response);
    } on ValoGatewayException {
      rethrow;
    } catch (error) {
      throw ValoGatewayException(
        'Upload naar Valo.Vision is afgebroken. Controleer je internetverbinding en probeer opnieuw. ($error)',
      );
    }
  }

  String? _detectImageMime(List<int> bytes) {
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) {
      return 'image/jpeg';
    }
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 && bytes[1] == 0x50 && bytes[2] == 0x4E &&
        bytes[3] == 0x47 && bytes[4] == 0x0D && bytes[5] == 0x0A &&
        bytes[6] == 0x1A && bytes[7] == 0x0A) {
      return 'image/png';
    }
    if (bytes.length >= 12 &&
        String.fromCharCodes(bytes.sublist(0, 4)) == 'RIFF' &&
        String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP') {
      return 'image/webp';
    }
    return null;
  }

  Future<List<Map<String, dynamic>>> games() async {
    final response = await _http.get(
      Uri.parse('$_baseUrl/games'),
      headers: _headers,
    ).timeout(const Duration(seconds: 35));
    final decoded = _decode(response);
    final raw = decoded['items'] ?? decoded['games'] ?? decoded['data'];
    if (raw is! List) {
      throw const ValoGatewayException('Valo.Data gaf geen geldige gamelijst terug.');
    }
    return raw.whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList(growable: false);
  }

  Future<List<Map<String, dynamic>>> editions({
    required String game,
    int pageSize = 100,
    String? cursor,
  }) async {
    final params = <String, String>{
      'game': game,
      'page_size': pageSize.clamp(1, 100).toString(),
    };
    if (cursor != null && cursor.isNotEmpty) params['cursor'] = cursor;
    final response = await _http.get(
      Uri.parse('$_baseUrl/editions').replace(queryParameters: params),
      headers: _headers,
    ).timeout(const Duration(seconds: 35));
    final decoded = _decode(response);
    final raw = decoded['items'] ?? decoded['editions'] ?? decoded['data'];
    if (raw is! List) {
      throw const ValoGatewayException('Valo.Data gaf geen geldige setlijst terug.');
    }
    return raw.whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList(growable: false);
  }

  static final Map<String, Future<Map<String, dynamic>?>> _editionCache = {};

  Future<Map<String, dynamic>?> editionInfo({
    required String game,
    required String name,
    String? language,
  }) {
    final query = name.trim();
    if (query.length < 2 || query.length > 80) return Future.value(null);
    final cacheKey = '$game|${language ?? ''}|${query.toLowerCase()}';
    return _editionCache.putIfAbsent(cacheKey, () async {
      final params = <String, String>{'game': game, 'q': query, 'page_size': '100'};
      if (language != null && language.isNotEmpty) params['language'] = language;
      final response = await _http.get(
        Uri.parse('$_baseUrl/editions').replace(queryParameters: params),
        headers: _headers,
      ).timeout(const Duration(seconds: 35));
      final decoded = _decode(response);
      final rawItems = decoded['items'];
      if (rawItems is! List) return null;
      final matches = rawItems.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).where((item) {
        final exactName = (item['name'] ?? '').toString().trim().toLowerCase() == query.toLowerCase();
        final exactLanguage = language == null || language.isEmpty ||
            (item['language'] ?? '').toString().toLowerCase() == language.toLowerCase();
        return exactName && exactLanguage;
      }).toList();
      if (matches.isEmpty) return null;
      matches.sort((a, b) => ((b['card_count'] as num?)?.toInt() ?? 0)
          .compareTo((a['card_count'] as num?)?.toInt() ?? 0));
      return matches.first;
    });
  }

  Future<Map<String, dynamic>> searchCards({
    required String game,
    required String query,
    String? language,
    int pageSize = 50,
    String? cursor,
  }) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) {
      throw const ValoGatewayException('Typ minimaal 2 tekens om kaarten te zoeken.');
    }
    final params = <String, String>{
      'game': game,
      'q': trimmed,
      'page_size': pageSize.clamp(1, 100).toString(),
    };
    if (language != null && language.isNotEmpty) params['language'] = language;
    if (cursor != null && cursor.isNotEmpty) params['cursor'] = cursor;
    final response = await _http.get(
      Uri.parse('$_baseUrl/cards/search').replace(queryParameters: params),
      headers: _headers,
    ).timeout(const Duration(seconds: 35));
    return _decode(response);
  }

  Future<Map<String, dynamic>> prices(int cardId) async {
    if (cardId <= 0) throw const ValoGatewayException('Ongeldig kaartnummer.');
    final response = await _http.get(
      Uri.parse('$_baseUrl/cards/$cardId/prices'),
      headers: _headers,
    ).timeout(const Duration(seconds: 35));
    return _decode(response);
  }

  Map<String, dynamic> _decode(http.Response response) {
    dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } catch (_) {
      throw ValoGatewayException(
        'ValoTCG gaf een onleesbaar antwoord (HTTP ${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final body = decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
      final message = body['message'] ?? body['error'] ?? 'Onbekende serverfout';
      throw ValoGatewayException(
        'ValoTCG: $message (HTTP ${response.statusCode})',
        statusCode: response.statusCode,
      );
    }
    if (decoded is Map<String, dynamic>) return decoded;
    throw const ValoGatewayException('ValoTCG gaf een onverwacht antwoord.');
  }
}
