import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/notifications/app_notification.dart';
import '../../core/notifications/notification_provider.dart';
import 'product.dart';

class SearchAlert {
  final String query;
  final DateTime createdAt;

  const SearchAlert({required this.query, required this.createdAt});

  String get normalized => query.trim().toLowerCase();

  Map<String, dynamic> toJson() => {
        'query': query,
        'createdAt': createdAt.toIso8601String(),
      };

  factory SearchAlert.fromJson(Map<String, dynamic> json) => SearchAlert(
        query: (json['query'] ?? '').toString(),
        createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
            DateTime.now(),
      );
}

class SearchAlertNotifier extends Notifier<List<SearchAlert>> {
  static const _key = 'search_alerts_v1';

  /// Loaded before `runApp`. Alerts stay local so they work for guests too.
  static List<SearchAlert> initialAlerts = [];

  static Future<void> loadInitialAlerts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null || raw.isEmpty) {
        initialAlerts = [];
        return;
      }
      final decoded = jsonDecode(raw);
      initialAlerts = decoded is List
          ? [
              for (final item in decoded)
                if (item is Map)
                  SearchAlert.fromJson(Map<String, dynamic>.from(item)),
            ]
          : [];
    } catch (_) {
      initialAlerts = [];
    }
  }

  @override
  List<SearchAlert> build() => initialAlerts;

  bool has(String query) {
    final normalized = query.trim().toLowerCase();
    return normalized.isNotEmpty &&
        state.any((alert) => alert.normalized == normalized);
  }

  Future<void> toggle(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    final normalized = trimmed.toLowerCase();
    state = state.any((alert) => alert.normalized == normalized)
        ? state.where((alert) => alert.normalized != normalized).toList()
        : [
            ...state,
            SearchAlert(query: trimmed, createdAt: DateTime.now()),
          ];
    await _persist();
  }

  /// Called whenever the catalogue changes. One notification per matching
  /// product per search; duplicate ids make repeated checks harmless.
  void checkAvailability(
    List<Product> products,
    NotificationNotifier notifications,
  ) {
    for (final alert in state) {
      final query = alert.normalized;
      if (query.isEmpty) continue;
      for (final product in products) {
        final haystack =
            '${product.name} ${product.brand} ${product.category}'.toLowerCase();
        if (!haystack.contains(query)) continue;
        notifications.add(
          AppNotification(
            id: 'search_${query}_${product.id}',
            type: AppNotificationType.productAvailable,
            titleKey: 'Product available',
            bodyKey: '{name} is now available.',
            args: {'name': product.name},
            productId: product.id,
            createdAt: DateTime.now(),
          ),
        );
      }
    }
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _key,
        jsonEncode([for (final alert in state) alert.toJson()]),
      );
    } catch (_) {}
  }
}

final searchAlertProvider =
    NotifierProvider<SearchAlertNotifier, List<SearchAlert>>(
  SearchAlertNotifier.new,
);
