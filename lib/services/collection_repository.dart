import 'package:supabase_flutter/supabase_flutter.dart';

class CollectionRepository {
  CollectionRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  String get _userId {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw StateError('Log eerst in om je collectie te beheren.');
    return id;
  }

  Future<List<Map<String, dynamic>>> getCards() async {
    final rows = await _client.from('collection_cards')
        .select()
        .eq('user_id', _userId)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<void> addCard({
    required String valoCardId,
    required String game,
    required String name,
    String? setName,
    String? cardNumber,
    String? language,
    String? variant,
    String? imageUrl,
    double? priceEur,
    String? priceSource,
    String? priceObservedAt,
    required Map<String, dynamic> cardData,
  }) async {
    await _client.from('collection_cards').insert({
      'user_id': _userId,
      'valo_card_id': valoCardId,
      'game': game,
      'name': name,
      'set_name': setName,
      'card_number': cardNumber,
      'language': language,
      'variant': variant,
      'image_url': imageUrl,
      'price_eur': priceEur,
      'price_source': priceSource,
      'price_observed_at': priceObservedAt,
      'card_data': cardData,
    });
  }

  Future<List<Map<String, dynamic>>> getBinders() async {
    final rows = await _client.from('binders').select()
        .eq('user_id', _userId).order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<Map<String, dynamic>> createBinder({
    required String name,
    required String game,
  }) async {
    final row = await _client.from('binders').insert({
      'user_id': _userId,
      'name': name,
      'game': game,
    }).select().single();
    return Map<String, dynamic>.from(row);
  }

  Future<List<Map<String, dynamic>>> getWishlist() async {
    final rows = await _client.from('wishlist_cards').select()
        .eq('user_id', _userId).order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<void> addToWishlist({
    required String valoCardId,
    required String game,
    required String name,
    String? setName,
    String? cardNumber,
    String? language,
    String? imageUrl,
    required Map<String, dynamic> cardData,
  }) async {
    await _client.from('wishlist_cards').insert({
      'user_id': _userId,
      'valo_card_id': valoCardId,
      'game': game,
      'name': name,
      'set_name': setName,
      'card_number': cardNumber,
      'language': language,
      'image_url': imageUrl,
      'card_data': cardData,
    });
  }
}
