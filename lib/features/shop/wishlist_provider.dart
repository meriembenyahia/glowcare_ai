import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class WishlistNotifier extends Notifier<Set<String>> {
  static const _key = 'wishlist_ids';

  /// Loaded before `runApp` so early favourites cannot be overwritten.
  static Set<String> initialIds = {};

  static Future<void> loadInitialIds() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      initialIds = {...prefs.getStringList(_key) ?? []};
    } catch (_) {
      initialIds = {};
    }
  }

  @override
  Set<String> build() => initialIds;

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, state.toList());
  }

  void toggle(String productId) {
    if (state.contains(productId)) {
      state = {...state}..remove(productId);
    } else {
      state = {...state, productId};
    }
    _persist();
  }

  bool isFavorite(String productId) => state.contains(productId);
}

final wishlistProvider =
    NotifierProvider<WishlistNotifier, Set<String>>(WishlistNotifier.new);
