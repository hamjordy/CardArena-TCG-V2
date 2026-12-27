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
    // An identical printing becomes another copy. Language and finish remain
    // part of the identity, so different versions are stored separately.
    final rows = await _client.from('collection_cards')
        .select('id, quantity, language, variant, condition')
        .eq('user_id', _userId)
        .eq('valo_card_id', valoCardId);
    final matches = List<Map<String, dynamic>>.from(rows).where((row) =>
      (row['language'] ?? '').toString().trim().toLowerCase() ==
          (language ?? '').trim().toLowerCase() &&
      (row['variant'] ?? '').toString().trim().toLowerCase() ==
          (variant ?? '').trim().toLowerCase() &&
      (row['condition'] ?? 'Near Mint').toString().trim().toLowerCase() ==
          'near mint'
    ).toList();

    if (matches.isNotEmpty) {
      final existing = matches.first;
      final quantity = (existing['quantity'] as num?)?.toInt() ?? 1;
      await _client.from('collection_cards').update({
        'quantity': quantity + 1,
        'game': game,
        'name': name,
        'set_name': setName,
        'card_number': cardNumber,
        'image_url': imageUrl,
        'price_eur': priceEur,
        'price_source': priceSource,
        'price_observed_at': priceObservedAt,
        'card_data': cardData,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', existing['id'].toString()).eq('user_id', _userId);
      return;
    }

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

  Future<void> updateCollectionPriceData(
    String cardId, {
    required double priceEur,
    String? priceSource,
    String? priceMetric,
    String? priceObservedAt,
    required Map<String, dynamic> cardData,
  }) async {
    await _client.from('collection_cards').update({
      'price_eur': priceEur,
      'price_source': priceSource,
      'price_observed_at': priceObservedAt,
      'card_data': cardData,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', cardId).eq('user_id', _userId);
  }

  Future<void> updateCollectionCard({
    required String cardId,
    required int quantity,
    required String condition,
    String? language,
    String? variant,
    String? setName,
    String? cardNumber,
  }) async {
    if (quantity < 1) throw ArgumentError('Aantal moet minimaal 1 zijn.');
    await _client.from('collection_cards').update({
      'quantity': quantity,
      'condition': condition,
      'language': language,
      'variant': variant,
      'set_name': setName,
      'card_number': cardNumber,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', cardId).eq('user_id', _userId).select('id').single();
  }

  Future<void> removeCollectionCard(String cardId) async {
    final deleted = await _client.from('collection_cards').delete()
        .eq('id', cardId).eq('user_id', _userId).select('id').maybeSingle();
    if (deleted == null) {
      throw StateError('Deze kaart bestaat niet meer in je collectie. Vernieuw het overzicht.');
    }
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

  Future<List<Map<String, dynamic>>> getBinderCards(String binderId) async {
    final rows = await _client.from('binder_cards')
        .select('id, collection_card_id, page_number, slot_number, collection_cards(*)')
        .eq('binder_id', binderId)
        .order('page_number')
        .order('slot_number');
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<Map<String, dynamic>> addCardToBinder({
    required String binderId,
    required String collectionCardId,
    int pageNumber = 1,
    int slotNumber = 1,
  }) async {
    try {
      final inserted = await _client.from('binder_cards').insert({
        'binder_id': binderId,
        'collection_card_id': collectionCardId,
        'page_number': pageNumber,
        'slot_number': slotNumber,
      }).select('id').single();
      return Map<String, dynamic>.from(inserted);
    } on PostgrestException catch (error) {
      if (error.code == '23505') {
        final details = '${error.message} ${error.details ?? ''}';
        if (details.contains('binder_id_collection_card_id')) {
          throw StateError('Deze kaart staat al in deze binder.');
        }
        if (details.contains('binder_id_page_number_slot_number')) {
          throw StateError('Deze binderplek is inmiddels bezet. Probeer het opnieuw.');
        }
      }
      rethrow;
    }
  }

  Future<void> removeCardFromBinder(String binderCardId) async {
    final deleted = await _client.from('binder_cards')
        .delete()
        .eq('id', binderCardId)
        .select('id')
        .maybeSingle();
    if (deleted == null) {
      throw StateError('De kaart stond niet meer in deze binder. Vernieuw de binder en probeer opnieuw.');
    }
  }

  Future<void> moveCardInBinder({
    required String binderCardId,
    required int pageNumber,
    required int slotNumber,
  }) async {
    await _client.from('binder_cards').update({
      'page_number': pageNumber,
      'slot_number': slotNumber,
    }).eq('id', binderCardId).select('id').single();
  }

  Future<void> updateWishlistPriceData(
    String wishlistCardId,
    Map<String, dynamic> cardData,
  ) async {
    await _client.from('wishlist_cards').update({
      'card_data': cardData,
    }).eq('id', wishlistCardId).eq('user_id', _userId);
  }

  Future<void> updateWishlistTargetPrice(String wishlistCardId, double? targetPriceEur) async {
    await _client.from('wishlist_cards').update({
      'target_price_eur': targetPriceEur,
    }).eq('id', wishlistCardId).eq('user_id', _userId);
  }

  Future<void> removeFromWishlist(String wishlistCardId) async {
    final deleted = await _client.from('wishlist_cards').delete()
        .eq('id', wishlistCardId).eq('user_id', _userId).select('id').maybeSingle();
    if (deleted == null) {
      throw StateError('Deze wishlistkaart bestaat niet meer. Vernieuw de lijst en probeer opnieuw.');
    }
  }

  Future<List<Map<String, dynamic>>> getWishlist() async {
    final rows = await _client.from('wishlist_cards').select()
        .eq('user_id', _userId).order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<bool> addToWishlist({
    required String valoCardId,
    required String game,
    required String name,
    String? setName,
    String? cardNumber,
    String? language,
    String? imageUrl,
    required Map<String, dynamic> cardData,
  }) async {
    final userId = _userId;
    final existingRows = await _client.from('wishlist_cards')
        .select('id, language')
        .eq('user_id', userId)
        .eq('valo_card_id', valoCardId)
        .eq('game', game);
    final alreadySaved = List<Map<String, dynamic>>.from(existingRows).any((row) =>
        (row['language'] ?? '').toString().trim().toLowerCase() ==
        (language ?? '').trim().toLowerCase());
    if (alreadySaved) return false;

    await _client.from('wishlist_cards').insert({
      'user_id': userId,
      'valo_card_id': valoCardId,
      'game': game,
      'name': name,
      'set_name': setName,
      'card_number': cardNumber,
      'language': language,
      'image_url': imageUrl,
      'card_data': cardData,
    });
    return true;
  }
}
