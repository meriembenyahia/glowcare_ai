import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StoreReview {
  final String id;
  final String productId;
  final String productName;
  final String author;
  final double rating;
  final String text;
  final DateTime date;
  final String? sellerReply;
  final bool isVisible;

  const StoreReview({
    required this.id,
    required this.productId,
    required this.productName,
    required this.author,
    required this.rating,
    required this.text,
    required this.date,
    this.sellerReply,
    this.isVisible = true,
  });

  StoreReview copyWith({
    String? sellerReply,
    bool? isVisible,
  }) =>
      StoreReview(
        id: id,
        productId: productId,
        productName: productName,
        author: author,
        rating: rating,
        text: text,
        date: date,
        sellerReply: sellerReply ?? this.sellerReply,
        isVisible: isVisible ?? this.isVisible,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'productId': productId,
        'productName': productName,
        'author': author,
        'rating': rating,
        'text': text,
        'date': date.toIso8601String(),
        'sellerReply': sellerReply,
        'isVisible': isVisible,
      };

  factory StoreReview.fromJson(Map<String, dynamic> json) => StoreReview(
        id: (json['id'] ?? '').toString(),
        productId: (json['productId'] ?? '').toString(),
        productName: (json['productName'] ?? '').toString(),
        author: (json['author'] ?? '').toString(),
        rating: (json['rating'] as num?)?.toDouble() ?? 5,
        text: (json['text'] ?? '').toString(),
        date: DateTime.tryParse((json['date'] ?? '').toString()) ??
            DateTime.now(),
        sellerReply: json['sellerReply']?.toString(),
        isVisible: json['isVisible'] != false,
      );
}

class ReviewsNotifier extends Notifier<List<StoreReview>> {
  static const _key = 'store_reviews_v1';

  /// Loaded before `runApp`. A seeded review keeps the demo storefront useful.
  static List<StoreReview> initialReviews = [
    StoreReview(
      id: 'seed-review-1',
      productId: '1',
      productName: 'Niacinamide 10% + Zinc 1%',
      author: 'Customer',
      rating: 5,
      text: 'Excellent product for my daily skincare routine! Highly recommended for sensitive skin.',
      date: DateTime.utc(2026, 11, 1),
    ),
  ];

  static Future<void> loadInitialReviews() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        initialReviews = [
          for (final item in decoded)
            if (item is Map)
              StoreReview.fromJson(Map<String, dynamic>.from(item)),
        ];
      }
    } catch (_) {}
  }

  @override
  List<StoreReview> build() => initialReviews;

  /// Reviews visible to shoppers for a given product.
  List<StoreReview> visibleFor(String productId) => state
      .where((r) => r.productId == productId && r.isVisible)
      .toList();

  Future<void> add(StoreReview review) async {
    state = [review, ...state];
    await _persist();
  }

  Future<void> reply(String id, String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    state = [
      for (final review in state)
        review.id == id ? review.copyWith(sellerReply: trimmed) : review,
    ];
    await _persist();
  }

  Future<void> toggleVisibility(String id) async {
    state = [
      for (final review in state)
        review.id == id
            ? review.copyWith(isVisible: !review.isVisible)
            : review,
    ];
    await _persist();
  }

  Future<void> delete(String id) async {
    state = state.where((review) => review.id != id).toList();
    await _persist();
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _key,
        jsonEncode([for (final review in state) review.toJson()]),
      );
    } catch (_) {}
  }
}

final reviewsProvider =
    NotifierProvider<ReviewsNotifier, List<StoreReview>>(ReviewsNotifier.new);
