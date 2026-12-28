import 'dart:io';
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

  Future<List<Map<String, dynamic>>> getCollectionCards() async {
    final rows = await _client.from('collection_cards')
        .select('id, name, game, set_name, card_number, language')
        .eq('user_id', _userId)
        .order('name');
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<List<Map<String, dynamic>>> getSlabs() async {
    final rows = await _client.from('psa_slabs').select().eq('user_id', _userId).order('created_at', ascending: false);
    final slabs = List<Map<String, dynamic>>.from(rows);
    for (final slab in slabs) {
      final path = slab['slab_image_url']?.toString();
      if (path != null && path.isNotEmpty) {
        try {
          slab['slab_photo_signed_url'] = await _client.storage
              .from('psa-slab-photos').createSignedUrl(path, 3600);
        } catch (_) {}
      }
    }
    return slabs;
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
    String? slabPhotoPath,
    String? collectionCardId,
  }) async {
    final cert = certNumber?.trim();
    if (cert != null && cert.isNotEmpty) {
      final existing = await _client.from('psa_slabs').select('id')
          .eq('user_id', _userId).ilike('cert_number', cert).maybeSingle();
      if (existing != null) throw StateError('Dit PSA-certificaat staat al in je PSA-binder.');
    }
    String? storedPhotoPath;
    if (slabPhotoPath != null && slabPhotoPath.isNotEmpty) {
      final file = File(slabPhotoPath);
      if (await file.exists()) {
        final extension = slabPhotoPath.toLowerCase().endsWith('.png') ? 'png' :
            (slabPhotoPath.toLowerCase().endsWith('.webp') ? 'webp' : 'jpg');
        final contentType = extension == 'png' ? 'image/png' :
            (extension == 'webp' ? 'image/webp' : 'image/jpeg');
        storedPhotoPath = '$_userId/${DateTime.now().microsecondsSinceEpoch}.$extension';
        await _client.storage.from('psa-slab-photos').upload(
          storedPhotoPath, file,
          fileOptions: FileOptions(contentType: contentType, upsert: false),
        );
      }
    }
    try {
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
      'slab_image_url': storedPhotoPath,
      'collection_card_id': collectionCardId,
    });
    } catch (_) {
      if (storedPhotoPath != null) {
        try { await _client.storage.from('psa-slab-photos').remove([storedPhotoPath]); } catch (_) {}
      }
      rethrow;
    }
  }

  String? _emptyToNull(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  Future<void> updateSlabDetails({
    required String id,
    required String cardName,
    required String game,
    required double grade,
    String? certNumber,
    String? setName,
    String? cardNumber,
    String? language,
    String? yearLabel,
  }) async {
    final cert = _emptyToNull(certNumber);
    if (cert != null) {
      final duplicate = await _client.from('psa_slabs').select('id')
          .eq('user_id', _userId).ilike('cert_number', cert)
          .neq('id', id).maybeSingle();
      if (duplicate != null) {
        throw StateError('Dit PSA-certificaatnummer hoort al bij een andere slab.');
      }
    }
    await _client.from('psa_slabs').update({
      'card_name': cardName.trim(),
      'game': game,
      'grade': grade,
      'cert_number': cert,
      'set_name': _emptyToNull(setName),
      'card_number': _emptyToNull(cardNumber),
      'language': _emptyToNull(language),
      'year_label': _emptyToNull(yearLabel),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', id).eq('user_id', _userId);
  }

  Future<void> updateSlabValue({
    required String id,
    required double? valueEur,
    required String? source,
  }) async {
    await _client.from('psa_slabs').update({
      'estimated_value_eur': valueEur,
      'price_source': _emptyToNull(source),
      'price_observed_at': valueEur == null ? null : DateTime.now().toUtc().toIso8601String(),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', id).eq('user_id', _userId);
  }

  Future<void> deleteSlab(String id) async {
    // Read the owned row first so its uploaded photo can be cleaned up as well.
    final slab = await _client.from('psa_slabs')
        .select('slab_image_url')
        .eq('id', id)
        .eq('user_id', _userId)
        .maybeSingle();
    final photoPath = slab?['slab_image_url']?.toString();

    await _client.from('psa_slabs').delete()
        .eq('id', id)
        .eq('user_id', _userId);

    // Only remove paths in this user's storage folder; a storage cleanup
    // failure must not make an already deleted slab appear to have failed.
    if (photoPath != null && photoPath.startsWith('$_userId/')) {
      try {
        await _client.storage.from('psa-slab-photos').remove([photoPath]);
      } catch (_) {
        // The database row is already deleted. Keep the UI operation successful.
      }
    }
  }
}
