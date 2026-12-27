import 'package:supabase_flutter/supabase_flutter.dart';

class PsaSlabRepository {
  PsaSlabRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  String get _userId {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw StateError('Log eerst in om je PSA-binder te beheren.');
    return id;
  }

  Future<List<Map<String, dynamic>>> getSlabs() async {
    final rows = await _client.from('psa_slabs').select().eq('user_id', _userId).order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<void> addSlab({
    required String cardName,
    required String game,
    required double grade,
    String? certNumber,
    String? setName,
    String? cardNumber,
    String? language,
    String? yearLabel,
    Map<String, dynamic> recognitionData = const {},
  }) async {
    final cert = certNumber?.trim();
    if (cert != null && cert.isNotEmpty) {
      final existing = await _client.from('psa_slabs').select('id')
          .eq('user_id', _userId).ilike('cert_number', cert).maybeSingle();
      if (existing != null) throw StateError('Dit PSA-certificaat staat al in je PSA-binder.');
    }
    await _client.from('psa_slabs').insert({
      'user_id': _userId,
      'card_name': cardName.trim(),
      'game': game,
      'grade': grade,
      'cert_number': cert == null || cert.isEmpty ? null : cert,
      'set_name': _emptyToNull(setName),
      'card_number': _emptyToNull(cardNumber),
      'language': _emptyToNull(language),
      'year_label': _emptyToNull(yearLabel),
      'recognition_data': recognitionData,
    });
  }

  String? _emptyToNull(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  Future<void> deleteSlab(String id) async {
    await _client.from('psa_slabs').delete().eq('id', id).eq('user_id', _userId);
  }
}
