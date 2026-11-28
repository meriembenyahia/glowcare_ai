import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/localization/app_strings.dart';
import '../../core/theme/widgets/app_colors.dart';
import '../../features/shop/product_details_screen.dart';
import '../../features/shop/product_provider.dart';
import 'app_notification.dart';
import 'notification_provider.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifications = ref.watch(notificationProvider);
    final colors = AppThemeColors.of(context);
    final s = AppStrings.of(context);

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.background,
        elevation: 0,
        title: Text(
          s.t('Notifications'),
          style: GoogleFonts.playfairDisplay(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: colors.text,
          ),
        ),
        actions: [
          if (notifications.isNotEmpty)
            TextButton(
              onPressed: () =>
                  ref.read(notificationProvider.notifier).markAllRead(),
              child: Text(
                s.t('Mark all read'),
                style: GoogleFonts.poppins(fontSize: 12, color: colors.primary),
              ),
            ),
        ],
      ),
      body: notifications.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.notifications_none,
                      size: 52, color: colors.mutedText),
                  const SizedBox(height: 12),
                  Text(
                    s.t('No notifications yet'),
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: colors.mutedText,
                    ),
                  ),
                ],
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: notifications.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final notification = notifications[index];
                final icon = notification.type ==
                        AppNotificationType.productAvailable
                    ? Icons.inventory_2_outlined
                    : notification.type == AppNotificationType.routineReminder
                        ? Icons.self_improvement_outlined
                        : Icons.info_outline;
                final time =
                    '${notification.createdAt.hour.toString().padLeft(2, '0')}:'
                    '${notification.createdAt.minute.toString().padLeft(2, '0')}';

                return Card(
                  color: notification.isRead
                      ? colors.cardBackground
                      : colors.primary.withValues(alpha: 0.08),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: colors.primary.withValues(alpha: 0.15),
                      child: Icon(icon, color: colors.primary, size: 20),
                    ),
                    title: Text(
                      s.t(notification.titleKey),
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: notification.isRead
                            ? FontWeight.w400
                            : FontWeight.w700,
                        color: colors.text,
                      ),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        '${s.tf(notification.bodyKey, notification.args)}  ·  $time',
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          color: colors.mutedText,
                        ),
                      ),
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () => ref
                          .read(notificationProvider.notifier)
                          .remove(notification.id),
                    ),
                    onTap: () {
                      ref
                          .read(notificationProvider.notifier)
                          .markRead(notification.id);
                      final productId = notification.productId;
                      if (productId == null || !context.mounted) return;
                      final product = ref
                          .read(productsProvider)
                          .value
                          ?.where((p) => p.id == productId)
                          .firstOrNull;
                      if (product != null && context.mounted) {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                ProductDetailsScreen(product: product),
                          ),
                        );
                      }
                    },
                  ),
                );
              },
            ),
    );
  }
}
