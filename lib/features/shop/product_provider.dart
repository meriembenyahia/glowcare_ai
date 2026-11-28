import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/services/supabase_service.dart';
import 'product.dart';
import 'product_repository.dart';

class ProductsNotifier extends AsyncNotifier<List<Product>> {
  static const _key = 'seller_custom_products';
  static const _keyDeleted = 'seller_deleted_product_ids';

  @override
  Future<List<Product>> build() async => _loadProducts();

  Future<List<Product>> _loadProducts() async {
    final baseProducts = await ProductRepository().fetchProducts();
    try {
      final prefs = await SharedPreferences.getInstance();
      final deleted = (prefs.getStringList(_keyDeleted) ?? []).toSet();

      final raw = prefs.getString(_key);
      List<Product> overrides = [];
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          overrides = decoded
              .map((e) => Product.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList();
        }
      }

      final overrideIds = overrides.map((p) => p.id).toSet();
      // Deletions are tombstones so built-in/remote products stay deleted.
      final merged = <Product>[
        ...overrides.where((p) => !deleted.contains(p.id)),
        ...baseProducts.where(
          (p) => !overrideIds.contains(p.id) && !deleted.contains(p.id),
        ),
      ];
      return merged;
    } catch (_) {
      return baseProducts;
    }
  }

  Future<void> addProduct(Product product) async {
    final current = state.value ?? [];
    final updated = [product, ...current.where((p) => p.id != product.id)];
    state = AsyncData(updated);
    await _saveOverrides(updated);
    await SupabaseService.saveProduct(product);
  }

  Future<void> updateProduct(Product product) async {
    final current = state.value ?? [];
    final updated = current.map((p) => p.id == product.id ? product : p).toList();
    state = AsyncData(updated);
    await _saveOverrides(updated);
    await SupabaseService.saveProduct(product);
  }

  Future<void> deleteProduct(String id) async {
    final current = state.value ?? [];
    final updated = current.where((p) => p.id != id).toList();
    state = AsyncData(updated);
    await _saveOverrides(updated);
    try {
      final prefs = await SharedPreferences.getInstance();
      final deleted = prefs.getStringList(_keyDeleted) ?? <String>[];
      if (!deleted.contains(id)) {
        await prefs.setStringList(_keyDeleted, [...deleted, id]);
      }
    } catch (_) {}
    await SupabaseService.deleteProduct(id);
  }

  Future<void> resetToDefaults() async {
    state = const AsyncLoading();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key);
      await prefs.remove(_keyDeleted);
    } catch (_) {}
    final defaults = await ProductRepository().fetchProducts();
    state = AsyncData(defaults);
  }

  Future<void> _saveOverrides(List<Product> products) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _key,
        jsonEncode([for (final product in products) product.toJson()]),
      );
    } catch (_) {}
  }
}

final productsProvider =
    AsyncNotifierProvider<ProductsNotifier, List<Product>>(ProductsNotifier.new);
