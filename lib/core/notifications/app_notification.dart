enum AppNotificationType { productAvailable, routineReminder, info }

/// A persisted in-app notification. Text is stored as translation keys so the
/// same notification is displayed in the user's current language.
class AppNotification {
  final String id;
  final AppNotificationType type;
  final String titleKey;
  final String bodyKey;
  final Map<String, String> args;
  final DateTime createdAt;
  final bool isRead;
  final String? productId;

  const AppNotification({
    required this.id,
    required this.type,
    required this.titleKey,
    required this.bodyKey,
    this.args = const {},
    required this.createdAt,
    this.isRead = false,
    this.productId,
  });

  AppNotification copyWith({bool? isRead}) => AppNotification(
        id: id,
        type: type,
        titleKey: titleKey,
        bodyKey: bodyKey,
        args: args,
        createdAt: createdAt,
        isRead: isRead ?? this.isRead,
        productId: productId,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'titleKey': titleKey,
        'bodyKey': bodyKey,
        'args': args,
        'createdAt': createdAt.toIso8601String(),
        'isRead': isRead,
        'productId': productId,
      };

  factory AppNotification.fromJson(Map<String, dynamic> json) => AppNotification(
        id: (json['id'] ?? '').toString(),
        type: AppNotificationType.values.firstWhere(
          (t) => t.name == json['type'],
          orElse: () => AppNotificationType.info,
        ),
        titleKey: (json['titleKey'] ?? '').toString(),
        bodyKey: (json['bodyKey'] ?? '').toString(),
        args: (json['args'] as Map?)?.map(
              (k, v) => MapEntry(k.toString(), v.toString()),
            ) ??
            const {},
        createdAt:
            DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
            DateTime.now(),
        isRead: json['isRead'] == true,
        productId: json['productId']?.toString(),
      );
}
