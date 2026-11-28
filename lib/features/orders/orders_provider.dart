import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/services/supabase_service.dart';
import '../auth/auth_provider.dart';
import 'order_model.dart';

/// Whether a newly placed order reached the cloud, stayed on this device, or
/// failed to be saved at all.
enum OrderSaveResult { synced, localOnly, failed }

class OrdersNotifier extends Notifier<List<Order>> {
  static const _legacyKey = 'orders_json';

  final Completer<void> _loaded = Completer<void>();

  @override
  List<Order> build() {
    _load();
    return [];
  }

  Future<void> _load() async {
    try {
      final key = await _storageKey();
      final local = await _readLocal(key);
      final remote = await SupabaseService.getOrders();
      if (remote != null && remote.isNotEmpty) {
        final ids = remote.map((order) => order.id).toSet();
        final merged = [
          ...remote,
          ...local.where((order) => !ids.contains(order.id)),
        ];
        state = merged;
        await _writeLocal(key, merged);
      } else {
        state = local;
      }
    } catch (_) {
      state = <Order>[];
    } finally {
      if (!_loaded.isCompleted) _loaded.complete();
    }
  }

  Future<void> _ensureLoaded() => _loaded.future;

  /// Orders are isolated per account (or per device for guests).
  Future<String> _storageKey() async {
    final id = SupabaseService.currentUser?.id;
    if (id != null && id.isNotEmpty) return 'orders_json_$id';
    try {
      final prefs = await SharedPreferences.getInstance();
      final email = (prefs.getString(AuthNotifier.keyUserEmail) ?? '')
          .trim()
          .toLowerCase();
      if (email.isNotEmpty) return 'orders_json_$email';
    } catch (_) {}
    return 'orders_json_guest';
  }

  Future<List<Order>> _readLocal(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      var raw = prefs.getString(key);
      if ((raw == null || raw.isEmpty) && key != _legacyKey) {
        // Migrate orders saved by older versions of the app.
        raw = prefs.getString(_legacyKey);
      }
      if (raw == null || raw.isEmpty) return [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return [
        for (final item in decoded)
          if (item is Map) Order.fromJson(Map<String, dynamic>.from(item)),
      ];
    } catch (_) {
      return [];
    }
  }

  Future<void> _writeLocal(String key, List<Order> orders) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      key,
      jsonEncode([for (final order in orders) order.toJson()]),
    );
  }

  Future<OrderSaveResult> add(Order order) async {
    await _ensureLoaded();
    final key = await _storageKey();
    state = [order, ...state.where((o) => o.id != order.id)];
    await _writeLocal(key, state);

    // Guests have no Supabase identity, so their order is device-local only.
    if (!SupabaseService.isInitialized || SupabaseService.currentUser == null) {
      return OrderSaveResult.localOnly;
    }
    final synced = await SupabaseService.saveOrder(order);
    return synced ? OrderSaveResult.synced : OrderSaveResult.failed;
  }

  Future<bool> updateStatus(String orderId, String newStatus) async {
    await _ensureLoaded();
    final key = await _storageKey();
    state = [
      for (final order in state)
        if (order.id == orderId)
          order.copyWith(status: newStatus)
        else
          order,
    ];
    await _writeLocal(key, state);
    return SupabaseService.updateOrderStatus(orderId, newStatus);
  }

  /// Reloads the cache for the newly signed-in account (or guest).
  Future<void> reset() async {
    state = <Order>[];
    await _load();
  }

  Future<bool> deleteOrder(String orderId) async {
    await _ensureLoaded();
    final key = await _storageKey();
    state = state.where((o) => o.id != orderId).toList();
    await _writeLocal(key, state);
    return SupabaseService.deleteOrder(orderId);
  }
}

final ordersProvider =
    NotifierProvider<OrdersNotifier, List<Order>>(OrdersNotifier.new);
