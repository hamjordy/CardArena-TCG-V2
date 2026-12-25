import 'dart:convert';

import 'package:http/http.dart' as http;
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
      request.files.add(http.MultipartFile.fromBytes(
        'image',
        bytes,
        filename: image.name.isEmpty ? 'card-image.jpg' : image.name,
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
