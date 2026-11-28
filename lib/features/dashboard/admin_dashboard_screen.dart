import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/localization/app_strings.dart';
import '../../core/notifications/notifications_screen.dart';
import '../../core/notifications/notification_provider.dart';
import '../../core/role/role_access.dart';
import '../../core/role/role_provider.dart';
import '../../core/theme/widgets/app_logo.dart';
import '../../core/theme/widgets/product_image.dart';
import '../ai_advisor/ai_chat_screen.dart';
import '../auth/auth_provider.dart';
import '../loyalty/loyalty_provider.dart';
import '../orders/order_model.dart';
import '../orders/orders_provider.dart';
import '../orders/payment_method.dart';
import '../seller/add_product_dialog.dart';
import '../seller/reviews_provider.dart';
import '../seller/seller_dashboard_screen.dart';
import '../shop/product.dart';
import '../shop/product_provider.dart';
import 'dashboard_charts.dart';
import 'dashboard_data.dart';
import 'dashboard_widgets.dart';

/// A NOVA-style merchant console built on the app's existing Riverpod data.
/// The classic seller panel stays available from Settings → Classic panel.
class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() =>
      _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  int _page = 0;
  bool _sidebarOpen = false;
  final TextEditingController _searchController = TextEditingController();
  int _chartMonths = 12;
  String _orderFilter = 'All';

  static const _menu = <({
    IconData icon,
    String label,
  })>[
    (icon: Icons.dashboard_outlined, label: 'Dashboard'),
    (icon: Icons.auto_awesome, label: 'Merchant AI'),
    (icon: Icons.inventory_2_outlined, label: 'Products'),
    (icon: Icons.analytics_outlined, label: 'Performances'),
    (icon: Icons.question_answer_outlined, label: 'Enquiries'),
    (icon: Icons.calendar_month_outlined, label: 'Meetings'),
    (icon: Icons.receipt_long_outlined, label: 'Transactions'),
    (icon: Icons.flag_outlined, label: 'Targets'),
    (icon: Icons.settings_outlined, label: 'Settings'),
    (icon: Icons.help_outline, label: 'Help'),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _go(int index) {
    setState(() {
      _page = index;
      _sidebarOpen = false;
      _searchController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final orders = ref.watch(ordersProvider);
    final productsAsync = ref.watch(productsProvider);
    final products = productsAsync.value ?? const <Product>[];
    final reviews = ref.watch(reviewsProvider);
    final notifications = ref.watch(notificationProvider);
    final auth = ref.read(authProvider.notifier);
    final loyalty = ref.watch(loyaltyProvider);
    final unread = notifications.where((n) => !n.isRead).length;

    return Scaffold(
      backgroundColor: colors.surface,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 1000;
            final content = Column(
              children: [
                _topBar(colors, auth.userName, unread, wide),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    child: KeyedSubtree(
                      key: ValueKey(_page),
                      child: _pageBody(
                        orders: orders,
                        products: products,
                        productsLoading: productsAsync.isLoading,
                        reviews: reviews,
                        loyalty: loyalty,
                        wide: wide,
                      ),
                    ),
                  ),
                ),
              ],
            );
            if (wide) {
              return Row(
                children: [
                  SizedBox(width: 238, child: _sidebar(colors)),
                  Expanded(child: content),
                ],
              );
            }
            return Stack(
              children: [
                content,
                if (_sidebarOpen)
                  Positioned.fill(
                    child: Row(
                      children: [
                        SizedBox(width: 238, child: _sidebar(colors)),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _sidebarOpen = false),
                            child: Container(color: Colors.black26),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- sidebar
  Widget _sidebar(ColorScheme colors) {
    final text = Theme.of(context).textTheme;
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(right: BorderSide(color: colors.outline.withValues(alpha: 0.12))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
            child: Row(
              children: [
                const AppLogo(size: 38),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'GlowCare AI',
                        style: GoogleFonts.playfairDisplay(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: colors.primary,
                        ),
                      ),
                      Text(
                        'MERCHANT CONSOLE',
                        style: text.bodySmall?.copyWith(
                          fontSize: 8,
                          letterSpacing: 1.4,
                          color: colors.onSurface.withValues(alpha: 0.45),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: _menu.length,
              itemBuilder: (context, index) {
                final item = _menu[index];
                final selected = _page == index;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    decoration: BoxDecoration(
                      color: selected
                          ? colors.primary.withValues(alpha: 0.12)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: ListTile(
                        dense: true,
                        selected: selected,
                        selectedTileColor: colors.primary.withValues(alpha: 0.12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        leading: Icon(
                          item.icon,
                          size: 19,
                          color: selected ? colors.primary : colors.onSurface.withValues(alpha: 0.55),
                        ),
                        title: Text(
                          AppStrings.of(context).t(item.label),
                          style: text.bodyMedium?.copyWith(
                            fontSize: 13,
                            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                            color: selected ? colors.primary : colors.onSurface.withValues(alpha: 0.72),
                          ),
                        ),
                        onTap: () => _go(index),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 18),
            child: Material(
              color: Colors.transparent,
              child: ListTile(
                dense: true,
                leading: Icon(Icons.logout, size: 19, color: Colors.red.shade600),
                title: Text(
                  AppStrings.of(context).t('Log Out'),
                  style: text.bodyMedium?.copyWith(
                    fontSize: 13,
                    color: Colors.red.shade600,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onTap: _logout,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- top bar
  Widget _topBar(ColorScheme colors, String userName, int unread, bool wide) {
    final s = AppStrings.of(context);
    return Container(
      height: 68,
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(bottom: BorderSide(color: colors.outline.withValues(alpha: 0.12))),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          if (!wide)
            IconButton(
              icon: const Icon(Icons.menu),
              onPressed: () => setState(() => _sidebarOpen = true),
            ),
          if (wide)
            SizedBox(
              width: 320,
              child: TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: s.t('Search orders or products...'),
                  prefixIcon: const Icon(Icons.search, size: 18),
                  filled: true,
                  fillColor: colors.surfaceContainerLowest,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            )
          else
            const Spacer(),
          const Spacer(),
          IconButton(
            tooltip: s.t('Notifications'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const NotificationsScreen()),
            ),
            icon: Badge(
              isLabelVisible: unread > 0,
              label: Text('$unread'),
              child: const Icon(Icons.notifications_none_outlined),
            ),
          ),
          const SizedBox(width: 10),
          AvatarCircle(name: userName, color: colors.primary),
          const SizedBox(width: 8),
          PopupMenuButton<String>(
            onSelected: (value) async {
              if (value == 'developer') {
                await ref.read(roleProvider.notifier).setRole(AppRole.developer);
              } else if (value == 'logout') {
                await _logout();
              }
            },
            itemBuilder: (_) => [
              if (isAdminEmail(ref.read(authProvider.notifier).userEmail))
                PopupMenuItem(
                  value: 'developer',
                  child: Text(s.t('Developer Console')),
                ),
              PopupMenuItem(
                value: 'logout',
                child: Text(s.t('Log Out'), style: TextStyle(color: Colors.red.shade600)),
              ),
            ],
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  userName,
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(fontWeight: FontWeight.w600, fontSize: 12),
                ),
                const Icon(Icons.keyboard_arrow_down, size: 16),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _logout() async {
    await ref.read(authProvider.notifier).logOut();
  }

  // ------------------------------------------------------------------ pages
  Widget _pageBody({
    required List<Order> orders,
    required List<Product> products,
    required bool productsLoading,
    required List<StoreReview> reviews,
    required LoyaltyState loyalty,
    required bool wide,
  }) {
    switch (_page) {
      case 1:
        // Seller-only assistant: store operations, powered by live data.
        return const AiChatScreen(merchant: true, embedded: true);
      case 2:
        return _productsPage(products, productsLoading);
      case 3:
        return _performancesPage(orders, products, wide);
      case 4:
        return _enquiriesPage(reviews, products);
      case 5:
        return _meetingsPage();
      case 6:
        return _transactionsPage(orders);
      case 7:
        return _targetsPage(loyalty, orders);
      case 8:
        return _settingsPage();
      case 9:
        return _helpPage();
      default:
        return _dashboardPage(orders, products, reviews, wide);
    }
  }

  Widget _scroll(Widget child) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
        child: child,
      );

  // ------------------------------------------------------------- dashboard
  Widget _dashboardPage(
    List<Order> orders,
    List<Product> products,
    List<StoreReview> reviews,
    bool wide,
  ) {
    final s = AppStrings.of(context);
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final now = DateTime.now();
    final last30 = now.subtract(const Duration(days: 30));
    final previous30 = now.subtract(const Duration(days: 60));
    final revenue = DashboardData.revenue(orders);
    final currentRevenue = DashboardData.revenueBetween(orders, last30, now);
    final previousRevenue = DashboardData.revenueBetween(orders, previous30, last30);
    final currentOrders = DashboardData.countBetween(orders, last30, now);
    final previousOrders = DashboardData.countBetween(orders, previous30, last30);
    final trending = DashboardData.trendingItems(orders, products);
    final pending = orders.where((o) => o.status.toLowerCase() == 'pending').length;

    final greeting = now.hour < 12
        ? s.t('Good Morning!')
        : (now.hour < 18 ? s.t('Good Afternoon!') : s.t('Good Evening!'));
    final announcement = pending > 0
        ? s.tf('You have {count} orders waiting for confirmation.', {'count': '$pending'})
        : (products.isEmpty
            ? s.t('Add your first product to start selling.')
            : s.t('Everything is up to date in your store.'));

    return _scroll(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      greeting,
                      style: GoogleFonts.playfairDisplay(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        color: colors.primary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      s.t('Welcome back to your GlowCare store.'),
                      style: text.bodyMedium
                          ?.copyWith(color: colors.onSurface.withValues(alpha: 0.6)),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => _export(orders, products),
                icon: const Icon(Icons.file_download_outlined, size: 16),
                label: Text(s.t('Export')),
                style: OutlinedButton.styleFrom(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: colors.primary.withValues(alpha: 0.18)),
            ),
            child: Row(
              children: [
                Icon(Icons.campaign_outlined, color: colors.primary, size: 19),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    announcement,
                    style: text.bodySmall?.copyWith(color: colors.onSurface),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          LayoutBuilder(
            builder: (context, constraints) {
              final cardWidth = constraints.maxWidth >= 1100
                  ? (constraints.maxWidth - 40) / 3
                  : constraints.maxWidth;
              return Wrap(
                spacing: 20,
                runSpacing: 20,
                children: [
                  SizedBox(
                    width: cardWidth,
                    child: _revenueCard(s, revenue, currentRevenue, previousRevenue),
                  ),
                  SizedBox(
                    width: cardWidth,
                    child: _ordersCard(s, orders.length, currentOrders, previousOrders),
                  ),
                  SizedBox(
                    width: cardWidth,
                    child: _trendingCard(s, trending),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          LayoutBuilder(
            builder: (context, constraints) {
              final chart = _analyticsCard(s, orders);
              final recent = _recentCard(s, orders);
              if (constraints.maxWidth >= 1050) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 3, child: chart),
                    const SizedBox(width: 20),
                    Expanded(flex: 2, child: recent),
                  ],
                );
              }
              return Column(
                children: [
                  chart,
                  const SizedBox(height: 20),
                  recent,
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          LayoutBuilder(
            builder: (context, constraints) {
              final cards = <Widget>[
                _insightsCard(s, orders, products),
                _sourcesCard(s, orders),
                _geographyCard(s, orders),
              ];
              if (constraints.maxWidth >= 1250) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < cards.length; i++) ...[
                      if (i > 0) const SizedBox(width: 20),
                      Expanded(child: cards[i]),
                    ],
                  ],
                );
              }
              return Column(
                children: [
                  for (var i = 0; i < cards.length; i++) ...[
                    if (i > 0) const SizedBox(height: 20),
                    cards[i],
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _revenueCard(
    AppStrings s,
    double total,
    double current,
    double previous,
  ) {
    final colors = Theme.of(context).colorScheme;
    return DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.monetization_on_outlined, size: 19, color: colors.primary),
              ),
              const Spacer(),
              TrendPill(
                change: DashboardData.changePercent(current, previous),
                note: s.t('vs. previous 30 days'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(s.money(total), style: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(s.t('Total Revenue'), style: TextStyle(color: colors.onSurface.withValues(alpha: 0.55), fontSize: 12)),
        ],
      ),
    );
  }

  Widget _ordersCard(
    AppStrings s,
    int total,
    int current,
    int previous,
  ) {
    final colors = Theme.of(context).colorScheme;
    return DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: Colors.blue.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.shopping_bag_outlined, size: 19, color: Colors.blue),
              ),
              const Spacer(),
              TrendPill(
                change: DashboardData.changePercent(current.toDouble(), previous.toDouble()),
                note: s.t('vs. previous 30 days'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text('$total', style: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(s.t('Total Orders'), style: TextStyle(color: colors.onSurface.withValues(alpha: 0.55), fontSize: 12)),
        ],
      ),
    );
  }

  Widget _trendingCard(
    AppStrings s,
    List<({String name, int units, double revenue})> items,
  ) {
    final colors = Theme.of(context).colorScheme;
    return DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.trending_up, size: 19, color: Colors.amber),
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(s.t('Trending Items'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700))),
            ],
          ),
          const SizedBox(height: 12),
          if (items.isEmpty)
            EmptyState(icon: Icons.inventory_2_outlined, title: s.t('No orders yet'))
          else
            ...items.take(3).map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 13,
                          backgroundColor: colors.primary.withValues(alpha: 0.1),
                          child: Text(
                            item.name.isEmpty ? '?' : item.name[0].toUpperCase(),
                            style: TextStyle(fontSize: 11, color: colors.primary),
                          ),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            item.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                        Text('${item.units}×', style: TextStyle(fontSize: 11, color: colors.onSurface.withValues(alpha: 0.6))),
                      ],
                    ),
                  ),
                ),
        ],
      ),
    );
  }

  Widget _analyticsCard(AppStrings s, List<Order> orders) {
    final colors = Theme.of(context).colorScheme;
    final year = DateTime.now().year;
    final current = DashboardData.monthlyRevenue(orders, year);
    final previous = DashboardData.monthlyRevenue(orders, year - 1);
    final labels = DashboardData.monthLabels.sublist(12 - _chartMonths);
    return DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: s.t('Sales Analytics'),
            subtitle: s.t('Revenue by month'),
            trailing: DropdownButton<int>(
              value: _chartMonths,
              items: [
                DropdownMenuItem(value: 6, child: Text(s.t('Last 6 months'))),
                DropdownMenuItem(value: 12, child: Text(s.t('Last 12 months'))),
              ],
              onChanged: (value) => setState(() => _chartMonths = value ?? 12),
              underline: const SizedBox.shrink(),
              style: TextStyle(color: colors.onSurface, fontSize: 11),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _legendDot(s.t('This year'), colors.primary),
              const SizedBox(width: 16),
              _legendDot(s.t('Last year'), colors.primary.withValues(alpha: 0.38)),
            ],
          ),
          const SizedBox(height: 6),
          SmoothLineChart(
            series: [
              LineSeries(
                label: s.t('This year'),
                values: current.sublist(12 - _chartMonths),
                color: colors.primary,
              ),
              LineSeries(
                label: s.t('Last year'),
                values: previous.sublist(12 - _chartMonths),
                color: colors.primary.withValues(alpha: 0.38),
              ),
            ],
            xLabels: labels,
            height: 230,
            formatValue: (v) => v >= 1000 ? '${(v / 1000).toStringAsFixed(0)}k' : v.toStringAsFixed(0),
          ),
        ],
      ),
    );
  }

  Widget _legendDot(String label, Color color) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 5),
          Text(label, style: const TextStyle(fontSize: 10)),
        ],
      );

  Widget _recentCard(AppStrings s, List<Order> orders) {
    final colors = Theme.of(context).colorScheme;
    final recent = DashboardData.recent(orders);
    return DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(title: s.t('Recent Transactions')),
          const SizedBox(height: 10),
          if (recent.isEmpty)
            EmptyState(icon: Icons.receipt_long_outlined, title: s.t('No transactions yet'))
          else
            ...recent.map(
              (order) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    AvatarCircle(
                      name: '${order.firstName} ${order.lastName}'.trim().isEmpty
                          ? s.t('Customer')
                          : '${order.firstName} ${order.lastName}',
                      color: colors.primary,
                      size: 32,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${order.firstName} ${order.lastName}'.trim().isEmpty
                                ? s.t('Customer')
                                : '${order.firstName} ${order.lastName}',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            '${order.date.toString().substring(0, 10)} · ${s.t(order.status)}',
                            style: TextStyle(fontSize: 10, color: colors.onSurface.withValues(alpha: 0.5)),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      s.money(order.total),
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _insightsCard(AppStrings s, List<Order> orders, List<Product> products) {
    final colors = Theme.of(context).colorScheme;
    final data = DashboardData.revenueByCategory(orders, products);
    final bars = <BarDatum>[];
    var index = 0;
    for (final entry in data.entries) {
      bars.add(
        BarDatum(
          label: s.t(entry.key),
          value: entry.value,
          color: Color.lerp(colors.primary, Colors.amber, index / 4) ?? colors.primary,
        ),
      );
      index++;
    }
    return DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(title: s.t('Sales Insights'), subtitle: s.t('Revenue by category')),
          const SizedBox(height: 8),
          if (bars.isEmpty)
            EmptyState(icon: Icons.bar_chart, title: s.t('No sales yet'))
          else
            VerticalBarChart(
              data: bars,
              height: 200,
              formatValue: (v) => v >= 1000 ? '${(v / 1000).toStringAsFixed(0)}k' : v.toStringAsFixed(0),
            ),
        ],
      ),
    );
  }

  Widget _sourcesCard(AppStrings s, List<Order> orders) {
    final colors = Theme.of(context).colorScheme;
    final counts = DashboardData.paymentCounts(orders);
    final palette = [
      colors.primary,
      Colors.amber.shade700,
      Colors.blue.shade600,
      Colors.purple.shade500,
    ];
    final slices = <SliceDatum>[];
    var index = 0;
    for (final entry in counts.entries) {
      slices.add(
        SliceDatum(
          label: s.t(paymentMethodFromName(entry.key).labelKey),
          value: entry.value.toDouble(),
          color: palette[index % palette.length],
        ),
      );
      index++;
    }
    final total = slices.fold<double>(0, (sum, item) => sum + item.value);
    return DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(title: s.t('Sales Sources'), subtitle: s.t('Payment methods')),
          if (slices.isEmpty)
            EmptyState(icon: Icons.pie_chart_outline, title: s.t('No sales yet'))
          else ...[
            DoughnutChart(
              data: slices,
              centerLabel: '$total',
              height: 185,
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 10,
              runSpacing: 6,
              children: [
                for (final slice in slices)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(width: 7, height: 7, decoration: BoxDecoration(color: slice.color, shape: BoxShape.circle)),
                      const SizedBox(width: 4),
                      Text(
                        '${slice.label} ${total == 0 ? 0 : (slice.value / total * 100).round()}%',
                        style: const TextStyle(fontSize: 10),
                      ),
                    ],
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _geographyCard(AppStrings s, List<Order> orders) {
    final colors = Theme.of(context).colorScheme;
    final wilayas = DashboardData.revenueByWilaya(orders);
    final total = wilayas.values.fold<double>(0, (sum, value) => sum + value);
    final top = wilayas.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(title: s.t('Sales by Wilaya'), subtitle: s.t('Geographic statistics')),
          if (top.isEmpty)
            EmptyState(icon: Icons.public_off_outlined, title: s.t('No orders yet'))
          else ...[
            RegionMap(
              markers: const [
                MapMarker(label: 'Algeria', x: 0.48, y: 0.44),
              ],
              landColor: colors.primary.withValues(alpha: 0.16),
              markerColor: colors.primary,
              height: 150,
            ),
            const SizedBox(height: 6),
            ...top.take(4).map(
                  (entry) => Padding(
                    padding: const EdgeInsets.only(bottom: 7),
                    child: Row(
                      children: [
                        Icon(Icons.location_city_outlined, size: 14, color: colors.primary),
                        const SizedBox(width: 6),
                        Expanded(child: Text(entry.key, style: const TextStyle(fontSize: 11))),
                        Text(
                          '${total == 0 ? 0 : (entry.value / total * 100).round()}%',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ),
          ],
        ],
      ),
    );
  }

  // --------------------------------------------------------------- products
  Widget _productsPage(List<Product> products, bool loading) {
    final s = AppStrings.of(context);
    final query = _searchController.text.trim().toLowerCase();
    final filtered = products
        .where((p) =>
            query.isEmpty ||
            p.name.toLowerCase().contains(query) ||
            p.brand.toLowerCase().contains(query) ||
            p.category.toLowerCase().contains(query))
        .toList();
    return _scroll(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: s.t('Products'),
            subtitle: s.tf('{count} items in catalog', {'count': '${products.length}'}),
            trailing: ElevatedButton.icon(
              onPressed: () => showDialog(
                context: context,
                builder: (_) => const AddProductDialog(),
              ),
              icon: const Icon(Icons.add, size: 16),
              label: Text(s.t('Add Item')),
              style: ElevatedButton.styleFrom(
                // The app theme uses Size.fromHeight (infinite min width),
                // which is invalid inside the unbounded Row of SectionHeader.
                minimumSize: const Size(0, 46),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          const SizedBox(height: 18),
          // No ever-spinning indicator here: if the catalog is slow the
          // merchant still sees the Add button and can retry immediately.
          if (loading && products.isEmpty)
            DashboardCard(
              child: Row(
                children: [
                  const Icon(Icons.hourglass_empty, size: 18),
                  const SizedBox(width: 10),
                  Expanded(child: Text(s.t('Loading...'))),
                  TextButton(
                    onPressed: () => ref.invalidate(productsProvider),
                    child: Text(s.t('Retry')),
                  ),
                ],
              ),
            )
          else if (filtered.isEmpty)
            DashboardCard(child: EmptyState(icon: Icons.inventory_2_outlined, title: s.t('No matching products')))
          else
            ...filtered.map(
              (product) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: DashboardCard(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      ProductImage(path: product.image, size: 52),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(product.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                            Text(
                              '${product.brand} · ${s.t(product.category.isEmpty ? 'Skincare' : product.category)}',
                              style: TextStyle(
                                fontSize: 11,
                                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.55),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(s.money(product.price), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                      IconButton(
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        onPressed: () => showDialog(
                          context: context,
                          builder: (_) => AddProductDialog(productToEdit: product),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, size: 18, color: Colors.redAccent),
                        onPressed: () => _confirmDeleteProduct(product),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _confirmDeleteProduct(Product product) {
    final s = AppStrings.of(context);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(s.t('Delete product')),
        content: Text(
          s.tf('Are you sure you want to remove "{name}" from your catalog?', {'name': product.name}),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(s.t('Cancel'))),
          ElevatedButton(
            onPressed: () {
              ref.read(productsProvider.notifier).deleteProduct(product.id);
              Navigator.of(context).pop();
            },
            child: Text(s.t('Delete')),
          ),
        ],
      ),
    );
  }

  // ----------------------------------------------------------- performances
  Widget _performancesPage(List<Order> orders, List<Product> products, bool wide) {
    final s = AppStrings.of(context);
    return _scroll(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(title: s.t('Performances'), subtitle: s.t('Analytics based on real store orders')),
          const SizedBox(height: 18),
          _analyticsCard(s, orders),
          const SizedBox(height: 20),
          if (wide)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _insightsCard(s, orders, products)),
                const SizedBox(width: 20),
                Expanded(child: _sourcesCard(s, orders)),
              ],
            )
          else ...[
            _insightsCard(s, orders, products),
            const SizedBox(height: 20),
            _sourcesCard(s, orders),
          ],
          const SizedBox(height: 20),
          _geographyCard(s, orders),
        ],
      ),
    );
  }

  // -------------------------------------------------------------- enquiries
  Widget _enquiriesPage(List<StoreReview> reviews, List<Product> products) {
    final s = AppStrings.of(context);
    return _scroll(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: s.t('Enquiries'),
            subtitle: s.t('Customer reviews and questions'),
            trailing: IconButton(
              tooltip: s.t('Add review'),
              icon: const Icon(Icons.add_comment_outlined),
              onPressed: () => _showAddReviewDialog(products),
            ),
          ),
          const SizedBox(height: 18),
          if (reviews.isEmpty)
            DashboardCard(child: EmptyState(icon: Icons.question_answer_outlined, title: s.t('No enquiries yet')))
          else
            ...reviews.map(
              (review) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: DashboardCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text('★' * review.rating.round(), style: const TextStyle(color: Colors.amber, fontSize: 13)),
                          const Spacer(),
                          Text(
                            s.t(review.isVisible ? 'Visible' : 'Hidden'),
                            style: TextStyle(fontSize: 10, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(review.productName, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      Text('${review.author} · ${review.date.toString().substring(0, 10)}', style: const TextStyle(fontSize: 10)),
                      const SizedBox(height: 8),
                      Text(review.text, style: const TextStyle(fontSize: 12)),
                      if (review.sellerReply != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text('${s.t('Seller reply')}: ${review.sellerReply}', style: const TextStyle(fontSize: 11)),
                        ),
                      const SizedBox(height: 6),
                      Wrap(
                        children: [
                          TextButton.icon(
                            onPressed: () => _showReplyDialog(review),
                            icon: const Icon(Icons.reply, size: 15),
                            label: Text(s.t('Reply')),
                          ),
                          TextButton.icon(
                            onPressed: () => ref.read(reviewsProvider.notifier).toggleVisibility(review.id),
                            icon: const Icon(Icons.visibility_outlined, size: 15),
                            label: Text(s.t(review.isVisible ? 'Hide' : 'Show')),
                          ),
                          TextButton.icon(
                            onPressed: () => ref.read(reviewsProvider.notifier).delete(review.id),
                            icon: const Icon(Icons.delete_outline, size: 15),
                            label: Text(s.t('Delete')),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _showReplyDialog(StoreReview review) {
    final s = AppStrings.of(context);
    final controller = TextEditingController(text: review.sellerReply ?? '');
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(s.t('Reply')),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: InputDecoration(hintText: s.t('Your reply')),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(s.t('Cancel'))),
          ElevatedButton(
            onPressed: () {
              ref.read(reviewsProvider.notifier).reply(review.id, controller.text);
              Navigator.of(context).pop();
            },
            child: Text(s.t('Save')),
          ),
        ],
      ),
    );
  }

  void _showAddReviewDialog(List<Product> products) {
    final s = AppStrings.of(context);
    if (products.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.t('Add a product first'))));
      return;
    }
    String productId = products.first.id;
    double rating = 5;
    final author = TextEditingController();
    final text = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(s.t('Add review')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: productId,
                  items: [
                    for (final product in products)
                      DropdownMenuItem(value: product.id, child: Text(product.name)),
                  ],
                  onChanged: (value) => setDialogState(() => productId = value ?? products.first.id),
                ),
                const SizedBox(height: 10),
                TextField(controller: author, decoration: InputDecoration(labelText: s.t('Author'))),
                const SizedBox(height: 10),
                TextField(controller: text, maxLines: 3, decoration: InputDecoration(labelText: s.t('Review'))),
                const SizedBox(height: 10),
                Slider(
                  value: rating,
                  min: 1,
                  max: 5,
                  divisions: 4,
                  label: rating.toStringAsFixed(0),
                  onChanged: (value) => setDialogState(() => rating = value),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(s.t('Cancel'))),
            ElevatedButton(
              onPressed: () {
                final selected = products.firstWhere(
                  (p) => p.id == productId,
                  orElse: () => products.first,
                );
                ref.read(reviewsProvider.notifier).add(
                      StoreReview(
                        id: 'review_${DateTime.now().microsecondsSinceEpoch}',
                        productId: selected.id,
                        productName: selected.name,
                        author: author.text.trim().isEmpty ? s.t('Customer') : author.text.trim(),
                        rating: rating,
                        text: text.text.trim().isEmpty ? s.t('No comment') : text.text.trim(),
                        date: DateTime.now(),
                      ),
                    );
                Navigator.of(context).pop();
              },
              child: Text(s.t('Save')),
            ),
          ],
        ),
      ),
    );
  }

  // --------------------------------------------------------------- meetings
  Widget _meetingsPage() {
    final s = AppStrings.of(context);
    return _scroll(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(title: s.t('Meetings'), subtitle: s.t('Schedule and team coordination')),
          const SizedBox(height: 18),
          DashboardCard(
            child: EmptyState(
              icon: Icons.event_note_outlined,
              title: s.t('No meetings scheduled'),
              message: s.t('Meetings are not part of GlowCare AI yet.'),
            ),
          ),
        ],
      ),
    );
  }

  // ----------------------------------------------------------- transactions
  Widget _transactionsPage(List<Order> orders) {
    final s = AppStrings.of(context);
    final query = _searchController.text.trim().toLowerCase();
    var filtered = orders;
    if (_orderFilter != 'All') {
      filtered = filtered.where((o) => o.status.toLowerCase() == _orderFilter.toLowerCase()).toList();
    }
    if (query.isNotEmpty) {
      filtered = filtered
          .where((o) =>
              '${o.firstName} ${o.lastName}'.toLowerCase().contains(query) ||
              o.id.toLowerCase().contains(query) ||
              o.wilaya.toLowerCase().contains(query))
          .toList();
    }
    final colors = Theme.of(context).colorScheme;
    return _scroll(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: s.t('Transactions'),
            subtitle: s.tf('{count} orders', {'count': '${orders.length}'}),
            trailing: OutlinedButton.icon(
              onPressed: () => _export(orders, const <Product>[]),
              icon: const Icon(Icons.file_download_outlined, size: 15),
              label: Text(s.t('Export')),
              style: OutlinedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            ),
          ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final filter in ['All', 'Pending', 'Confirmed', 'Shipped', 'Delivered', 'Cancelled'])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(s.t(filter), style: const TextStyle(fontSize: 11)),
                      selected: _orderFilter == filter,
                      selectedColor: colors.primary.withValues(alpha: 0.18),
                      onSelected: (value) {
                        if (value) setState(() => _orderFilter = filter);
                      },
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (filtered.isEmpty)
            DashboardCard(child: EmptyState(icon: Icons.receipt_long_outlined, title: s.t('No transactions yet')))
          else
            ...filtered.map(
              (order) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: DashboardCard(
                  child: Row(
                    children: [
                      AvatarCircle(
                        name: '${order.firstName} ${order.lastName}'.trim().isEmpty
                            ? s.t('Customer')
                            : '${order.firstName} ${order.lastName}',
                        color: colors.primary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${s.t('Order')} #${order.id}',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                            Text(
                              '${order.date.toString().substring(0, 16)} · ${order.wilaya} · ${s.t(paymentMethodFromName(order.paymentMethod).labelKey)}',
                              style: TextStyle(fontSize: 10, color: colors.onSurface.withValues(alpha: 0.55)),
                            ),
                          ],
                        ),
                      ),
                      Text(s.money(order.total), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      const SizedBox(width: 8),
                      PopupMenuButton<String>(
                        onSelected: (status) async {
                          final ok = await ref.read(ordersProvider.notifier).updateStatus(order.id, status);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(ok ? s.t('Status updated') : s.t('Could not update status'))),
                            );
                          }
                        },
                        itemBuilder: (_) => [
                          for (final status in ['Pending', 'Confirmed', 'Shipped', 'Delivered', 'Cancelled'])
                            PopupMenuItem(value: status, child: Text(s.t(status))),
                        ],
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: colors.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            s.t(order.status),
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: colors.primary),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- targets
  Widget _targetsPage(LoyaltyState loyalty, List<Order> orders) {
    final s = AppStrings.of(context);
    final colors = Theme.of(context).colorScheme;
    final tier = loyalty.tier;
    final isMaxTier = tier == LoyaltyTier.platinum;
    final next = tier.nextTierThreshold;
    final progress = isMaxTier
        ? 1.0
        : (loyalty.totalPoints / next).clamp(0.0, 1.0);
    final pending = orders.where((o) => o.status.toLowerCase() == 'pending').length;
    return _scroll(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(title: s.t('Targets'), subtitle: s.t('Loyalty progress and store goals')),
          const SizedBox(height: 18),
          DashboardCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(tier.emoji, style: const TextStyle(fontSize: 24)),
                    const SizedBox(width: 10),
                    Text(tier.label, style: GoogleFonts.playfairDisplay(fontSize: 20, fontWeight: FontWeight.w700)),
                    const Spacer(),
                    Text('${loyalty.totalPoints} pts', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                  ],
                ),
                const SizedBox(height: 16),
                LinearProgressIndicator(
                  value: progress.toDouble(),
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(8),
                  color: colors.primary,
                ),
                const SizedBox(height: 8),
                Text(
                  isMaxTier
                      ? s.t('Highest loyalty tier reached')
                      : s.tf('{points} points to {tier}', {
                          'points': '${next - loyalty.totalPoints}',
                          'tier': tier.label,
                        }),
                  style: TextStyle(fontSize: 11, color: colors.onSurface.withValues(alpha: 0.6)),
                ),
                const SizedBox(height: 12),
                ...tier.benefits.map(
                  (benefit) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.check, size: 13, color: colors.primary),
                        const SizedBox(width: 6),
                        Expanded(child: Text(s.t(benefit), style: const TextStyle(fontSize: 11))),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 20,
            runSpacing: 20,
            children: [
              SizedBox(
                width: 260,
                child: DashboardCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.pending_actions_outlined, size: 22),
                      const SizedBox(height: 10),
                      Text('$pending', style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.w700)),
                      Text(s.t('Orders to process'), style: const TextStyle(fontSize: 11)),
                    ],
                  ),
                ),
              ),
              SizedBox(
                width: 260,
                child: DashboardCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.inventory_2_outlined, size: 22),
                      const SizedBox(height: 10),
                      Text('${DashboardData.trendingItems(orders, const <Product>[]).length}',
                          style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.w700)),
                      Text(s.t('Items ordered'), style: const TextStyle(fontSize: 11)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------------------- settings
  Widget _settingsPage() {
    final s = AppStrings.of(context);
    final colors = Theme.of(context).colorScheme;
    return _scroll(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(title: s.t('Settings'), subtitle: s.t('Store details and preferences')),
          const SizedBox(height: 18),
          DashboardCard(
            child: Column(
              children: [
                _settingTile(Icons.store, s.t('Store Commercial Name'), 'GlowCare Cosmetics SARL'),
                const Divider(),
                _settingTile(Icons.badge, s.t('Commercial License'),
                    s.t('E-Commerce Retail (Algeria - 58 Wilayas)')),
                const Divider(),
                _settingTile(Icons.local_shipping, s.t('Default Delivery Fee'), s.money(500)),
                const Divider(),
                _settingTile(Icons.currency_exchange, s.t('Operating Currency'),
                    s.t('Algerian Dinar (DZD / DA)')),
              ],
            ),
          ),
          const SizedBox(height: 20),
          DashboardCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.t('Tools'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SellerDashboardScreen()),
                  ),
                  icon: const Icon(Icons.tune, size: 16),
                  label: Text(s.t('Open classic seller panel')),
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () async {
                    await ref.read(productsProvider.notifier).resetToDefaults();
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(s.t('Original catalog restored'))),
                      );
                    }
                  },
                  icon: const Icon(Icons.restore, size: 16),
                  label: Text(s.t('Restore original 16 products catalog')),
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    foregroundColor: colors.primary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _settingTile(IconData icon, String title, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Icon(icon, size: 18, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 11)),
                  Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ],
        ),
      );

  // ------------------------------------------------------------------- help
  Widget _helpPage() {
    final s = AppStrings.of(context);
    final tips = <String>[
      s.t('Add products from the Products page to make them visible to shoppers.'),
      s.t('Update order status from Transactions so customers see progress.'),
      s.t('Reply to customer reviews from Enquiries.'),
      s.t('Use Export to copy current orders and catalog as JSON.'),
    ];
    return _scroll(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(title: s.t('Help'), subtitle: s.t('Using your merchant console')),
          const SizedBox(height: 18),
          DashboardCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final tip in tips)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.check_circle_outline,
                            size: 16, color: Theme.of(context).colorScheme.primary),
                        const SizedBox(width: 10),
                        Expanded(child: Text(tip, style: const TextStyle(fontSize: 12))),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _export(List<Order> orders, List<Product> products) {
    final s = AppStrings.of(context);
    final payload = jsonEncode({
      'exportedAt': DateTime.now().toIso8601String(),
      'orders': [for (final order in orders) order.toJson()],
      'products': [for (final product in products) product.toJson()],
    });
    Clipboard.setData(ClipboardData(text: payload));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(s.t('Exported to clipboard'))),
    );
  }
}
