import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/localization/locale_provider.dart';
import 'core/notifications/notification_provider.dart';
import 'core/role/role_provider.dart';
import 'core/services/ai_service.dart';
import 'core/services/supabase_service.dart';
import 'core/theme/theme_provider.dart';
import 'core/theme/widgets/app_theme.dart';
import 'features/auth/auth_provider.dart';
import 'features/cart/cart_provider.dart';
import 'features/loyalty/loyalty_provider.dart';
import 'features/onboarding/splash_screen.dart';
import 'features/seller/reviews_provider.dart';
import 'features/shop/product_provider.dart';
import 'features/shop/search_alert_provider.dart';
import 'features/shop/wishlist_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // One optional service failing must never leave the user with a blank screen.
  await _safeInit(SupabaseService.initialize);
  await _safeInit(AiService.instance.init);
  await LocaleNotifier.loadInitialLocale();
  await ThemeNotifier.loadInitialTheme();
  await RoleNotifier.loadInitialRole();
  await AuthNotifier.loadInitialSession();
  await CartNotifier.loadInitialItems();
  await WishlistNotifier.loadInitialIds();
  await LoyaltyNotifier.loadInitialState();
  await NotificationNotifier.loadInitialNotifications();
  await SearchAlertNotifier.loadInitialAlerts();
  await ReviewsNotifier.loadInitialReviews();

  runApp(const ProviderScope(child: GlowCareApp()));
}

Future<void> _safeInit(Future<void> Function() initialize) async {
  try {
    await initialize();
  } catch (_) {
    // The app falls back to local/offline behaviour.
  }
}

class GlowCareApp extends ConsumerWidget {
  const GlowCareApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeProvider);
    final locale = ref.watch(localeProvider);

    final app = MaterialApp(
      title: 'GlowCare AI',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      locale: locale,
      supportedLocales: const [
        Locale('ar'),
        Locale('fr'),
        Locale('en'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const SplashScreen(),
    );
    return _NotificationBridge(child: app);
  }
}

/// Turns catalogue changes and daily routine state into in-app notifications.
class _NotificationBridge extends ConsumerStatefulWidget {
  const _NotificationBridge({required this.child});

  final Widget child;

  @override
  ConsumerState<_NotificationBridge> createState() => _NotificationBridgeState();
}

class _NotificationBridgeState extends ConsumerState<_NotificationBridge> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(notificationProvider.notifier).checkRoutineReminder();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(productsProvider, (previous, next) {
      final products = next.value;
      if (products == null) return;
      ref.read(searchAlertProvider.notifier).checkAvailability(
            products,
            ref.read(notificationProvider.notifier),
          );
    });
    return widget.child;
  }
}
