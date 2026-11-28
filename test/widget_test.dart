import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:glowcare_ai/core/notifications/app_notification.dart';
import 'package:glowcare_ai/core/role/role_access.dart';
import 'package:glowcare_ai/core/notifications/notification_provider.dart';
import 'package:glowcare_ai/core/services/ai_service.dart';
import 'package:glowcare_ai/core/theme/widgets/app_theme.dart';
import 'package:glowcare_ai/features/ai_advisor/ai_chat_screen.dart';
import 'package:glowcare_ai/features/cart/cart_provider.dart';
import 'package:glowcare_ai/features/dashboard/admin_dashboard_screen.dart';
import 'package:glowcare_ai/features/dashboard/dashboard_data.dart';
import 'package:glowcare_ai/features/ingredients/ingredient_rules.dart';
import 'package:glowcare_ai/features/loyalty/loyalty_provider.dart';
import 'package:glowcare_ai/features/orders/order_model.dart';
import 'package:glowcare_ai/features/seller/reviews_provider.dart';
import 'package:glowcare_ai/features/shop/product.dart';
import 'package:glowcare_ai/features/shop/search_alert_provider.dart';
import 'package:glowcare_ai/features/shop/product_provider.dart';

class _StuckProductsNotifier extends ProductsNotifier {
  @override
  Future<List<Product>> build() => Completer<List<Product>>().future;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  test('Loyalty tier and points calculation test', () {
    expect(LoyaltyState.pointsForOrder(1000), 10);
    expect(LoyaltyState.pointsForOrder(5000), 50);

    const bronze = LoyaltyState(totalPoints: 100, history: []);
    expect(bronze.tier, LoyaltyTier.bronze);

    const silver = LoyaltyState(totalPoints: 500, history: []);
    expect(silver.tier, LoyaltyTier.silver);

    const gold = LoyaltyState(totalPoints: 1000, history: []);
    expect(gold.tier, LoyaltyTier.gold);

    const platinum = LoyaltyState(totalPoints: 2000, history: []);
    expect(platinum.tier, LoyaltyTier.platinum);

    expect(LoyaltyTier.bronze.discountRate, 0);
    expect(LoyaltyTier.silver.discountRate, 0.05);
    expect(LoyaltyTier.gold.hasFreeDelivery, true);
  });

  test('Order total applies member discount', () {
    final order = Order(
      id: 'test',
      firstName: 'A',
      lastName: 'B',
      phone: '0555123456',
      wilaya: 'Alger',
      address: 'Test address',
      items: [],
      subtotal: 1000,
      discount: 100,
      delivery: 0,
      date: DateTime.utc(2026),
    );
    expect(order.total, 900);
    expect(Order.fromJson(order.toJson()).discount, 100);
  });

  test('Ingredient pair rule engine detects conflicts', () {
    expect(checkPair('Retinol', 'Vitamin C'), contains('Not recommended'));
    expect(checkPair('Niacinamide', 'Hyaluronic Acid'), contains('Safe'));
    expect(checkPair('Retinol', 'Retinol'), contains('different'));
  });

  test('Search alerts notify once per matching product', () {
    SearchAlertNotifier.initialAlerts = [
      SearchAlert(query: 'vitamin c', createdAt: DateTime.utc(2026)),
    ];
    NotificationNotifier.initialNotifications = [];
    final container = ProviderContainer();
    addTearDown(container.dispose);

    const product = Product(
      id: 'vc-1',
      name: 'Vitamin C Serum',
      brand: 'GlowCare',
      price: 1000,
      rating: 4.5,
      category: 'Skincare',
      image: '',
    );

    final alerts = container.read(searchAlertProvider.notifier);
    final notifications = container.read(notificationProvider.notifier);
    alerts.checkAvailability([product], notifications);
    alerts.checkAvailability([product], notifications);

    final result = container.read(notificationProvider);
    expect(result.length, 1);
    expect(result.first.productId, 'vc-1');
    expect(result.first.titleKey, 'Product available');
  });

  test('Notification survives JSON round-trip', () {
    final notification = AppNotification(
      id: 'routine_2026-11-27',
      type: AppNotificationType.routineReminder,
      titleKey: 'Routine reminder',
      bodyKey: 'You have not completed your skincare routine today.',
      args: {'name': 'Test'},
      createdAt: DateTime.utc(2026),
    );
    final restored = AppNotification.fromJson(notification.toJson());
    expect(restored.id, notification.id);
    expect(restored.type, AppNotificationType.routineReminder);
    expect(restored.args['name'], 'Test');
  });

  test('Seller can reply to and hide reviews', () {
    ReviewsNotifier.initialReviews = [
      StoreReview(
        id: 'r1',
        productId: 'p1',
        productName: 'Serum',
        author: 'Customer',
        rating: 5,
        text: 'Great',
        date: DateTime.utc(2026),
      ),
    ];
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(reviewsProvider.notifier);

    notifier.reply('r1', 'Thanks!');
    notifier.toggleVisibility('r1');

    final reviews = container.read(reviewsProvider);
    expect(reviews.first.sellerReply, 'Thanks!');
    expect(reviews.first.isVisible, false);
    expect(notifier.visibleFor('p1'), isEmpty);
  });

  test('Admin 1 and Admin 2 emails are recognised', () {
    expect(isAdminEmail('admin1@glowcare.dz'), true);
    expect(isAdminEmail('admin2@glowcare.dz'), true);
    expect(isAdminEmail('someone@example.com'), false);
  });

  test('Seller portal is restricted to seller and admin emails', () {
    expect(isSellerEmail('seller@glowcare.dz'), true);
    expect(isSellerEmail(' Admin1@GlowCare.dz '), true);
    expect(isSellerEmail('customer@example.com'), false);
    expect(isSellerEmail(null), false);
  });

  test('AiService initial state test', () {
    final ai = AiService.instance;
    expect(ai.hasKey, false);
  });

  test('Dashboard statistics are derived only from real order data', () {
    final product = Product(
      id: 'p1',
      name: 'Serum',
      brand: 'GlowCare',
      price: 100,
      rating: 5,
      category: 'Skincare',
      image: '',
    );
    final base = DateTime(2026, 5, 10);
    final orders = [
      Order(
        id: 'o1',
        firstName: 'A',
        lastName: 'B',
        phone: '',
        wilaya: 'Alger',
        address: '',
        items: [CartItem(product: product, quantity: 2)],
        subtotal: 200,
        delivery: 0,
        date: base,
        status: 'Delivered',
        paymentMethod: 'cod',
      ),
      Order(
        id: 'o2',
        firstName: 'C',
        lastName: 'D',
        phone: '',
        wilaya: 'Oran',
        address: '',
        items: [CartItem(product: product, quantity: 1)],
        subtotal: 100,
        delivery: 0,
        date: base,
        status: 'Cancelled',
        paymentMethod: 'baridimob',
      ),
    ];

    expect(DashboardData.revenue(orders), 200);
    expect(DashboardData.monthlyRevenue(orders, 2026)[4], 200);
    expect(DashboardData.monthlyRevenue(orders, 2025).reduce((a, b) => a + b), 0);
    expect(DashboardData.trendingItems(orders, [product]).single.units, 2);
    expect(DashboardData.paymentCounts(orders), {'cod': 1});
    expect(DashboardData.revenueByWilaya(orders), {'Alger': 200});
    expect(DashboardData.changePercent(200, 100), 100);
    expect(DashboardData.changePercent(1, 0), isNull);
  });

  testWidgets('Merchant console renders its navigation and dashboard',
      (tester) async {
    // Desktop viewport so the fixed sidebar is part of the tree.
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: AdminDashboardScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('GlowCare AI'), findsOneWidget);
    expect(find.byIcon(Icons.dashboard_outlined), findsOneWidget);
    expect(find.byIcon(Icons.inventory_2_outlined), findsWidgets);
    expect(find.byIcon(Icons.notifications_none_outlined), findsOneWidget);
    // The seller-only merchant assistant lives in the console now.
    expect(find.text('Merchant AI'), findsOneWidget);
    expect(find.byIcon(Icons.auto_awesome), findsOneWidget);
    // The old customer-view switch is gone from the console.
    expect(find.text('Customer View'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Merchant console collapses the sidebar on narrow screens',
      (tester) async {
    tester.view.physicalSize = const Size(420, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: AdminDashboardScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('GlowCare AI'), findsNothing);
    expect(find.byIcon(Icons.menu), findsOneWidget);

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    expect(find.text('GlowCare AI'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Customer AI chatbot renders and answers offline', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: AiChatScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AiChatScreen), findsOneWidget);
    expect(find.textContaining('Hello!'), findsOneWidget);

    await tester.enterText(
      find.byType(TextField).last,
      'Can I mix Retinol with Vitamin C?',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    // Bounded pump: the typing indicator animates while the offline engine
    // answers, so pumpAndSettle would never become stable here.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // One in the input field, one in the sent bubble.
    expect(find.text('Can I mix Retinol with Vitamin C?'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Merchant AI answers store questions, not skincare ones',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: AdminDashboardScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Merchant AI'));
    await tester.pumpAndSettle();

    expect(find.textContaining('merchant assistant'), findsOneWidget);
    expect(find.text('How are my sales today?'), findsOneWidget);
    expect(find.textContaining('skincare companion'), findsNothing);

    await tester.enterText(
      find.byType(TextField).last,
      'How are my sales today?',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    // The chat input keeps its cursor blinking (and the typing indicator
    // animates while the offline answer is built), so settle is impossible.
    await tester.pump();
    // The local engine reads SharedPreferences through a real platform
    // channel, so give it real async time before the next frame.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.textContaining('Revenue snapshot'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Merchant Products page is reachable and never blocks',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: AdminDashboardScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Products').first);
    await tester.pumpAndSettle();

    expect(find.text('Add Item'), findsOneWidget);
    expect(find.text('16 items in catalog'), findsOneWidget);
    expect(find.byIcon(Icons.edit_outlined), findsWidgets);
    expect(find.byIcon(Icons.delete_outline), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Products page stays usable when catalog fetch never returns',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [productsProvider.overrideWith(_StuckProductsNotifier.new)],
        child: const MaterialApp(home: AdminDashboardScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Products').first);
    await tester.pumpAndSettle();

    expect(find.text('Add Item'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Products page lays out with the real app theme', (tester) async {
    // The app theme gives ElevatedButton an infinite minimum width; inside an
    // unbounded Row that used to throw "BoxConstraints forces an infinite
    // width" on every frame and froze the merchant Products page.
    tester.view.physicalSize = const Size(1280, 860);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light,
          home: const AdminDashboardScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Products').first);
    await tester.pumpAndSettle();

    expect(find.text('Add Item'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
