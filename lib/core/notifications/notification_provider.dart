import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_notification.dart';

class NotificationNotifier extends Notifier<List<AppNotification>> {
  static const _key = 'app_notifications_v1';
  static const _routinePrefix = 'routine_';

  /// Loaded before `runApp` so early alerts are not overwritten.
  static List<AppNotification> initialNotifications = [];

  static Future<void> loadInitialNotifications() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null || raw.isEmpty) {
        initialNotifications = [];
        return;
      }
      final decoded = jsonDecode(raw);
      initialNotifications = decoded is List
          ? [
              for (final item in decoded)
                if (item is Map)
                  AppNotification.fromJson(Map<String, dynamic>.from(item)),
            ]
          : [];
    } catch (_) {
      initialNotifications = [];
    }
  }

  @override
  List<AppNotification> build() => initialNotifications;

  int get unreadCount => state.where((n) => !n.isRead).length;

  /// Duplicate ids are ignored: one alert per product/search and one per day.
  void add(AppNotification notification) {
    if (notification.id.isEmpty ||
        state.any((n) => n.id == notification.id)) {
      return;
    }
    state = [notification, ...state];
    _persist();
  }

  void markRead(String id) {
    state = [
      for (final n in state) n.id == id ? n.copyWith(isRead: true) : n,
    ];
    _persist();
  }

  void markAllRead() {
    state = [for (final n in state) n.copyWith(isRead: true)];
    _persist();
  }

  void remove(String id) {
    state = state.where((n) => n.id != id).toList();
    _persist();
  }

  void clear() {
    state = [];
    _persist();
  }

  /// Reminds the user once per day when their saved routine is incomplete.
  /// Uses the same per-day key written by RoutineScreen.
  Future<void> checkRoutineReminder() async {
    final now = DateTime.now();
    final date = _dateKey(now);
    final id = 'routine_$date';
    if (state.any((n) => n.id == id)) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('$_routinePrefix$date');
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return;

      bool allDone(dynamic value) {
        if (value is! List || value.isEmpty) return false;
        return value.every((e) => e is Map && e['done'] == true);
      }

      if (allDone(decoded['morning']) && allDone(decoded['night'])) return;

      add(
        AppNotification(
          id: id,
          type: AppNotificationType.routineReminder,
          titleKey: 'Routine reminder',
          bodyKey: 'You have not completed your skincare routine today.',
          createdAt: now,
        ),
      );
    } catch (_) {}
  }

  static String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _key,
        jsonEncode([for (final n in state) n.toJson()]),
      );
    } catch (_) {}
  }
}

final notificationProvider =
    NotifierProvider<NotificationNotifier, List<AppNotification>>(
  NotificationNotifier.new,
);
