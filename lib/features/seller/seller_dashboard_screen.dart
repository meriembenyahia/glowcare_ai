import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/localization/app_strings.dart';
import '../../core/theme/widgets/app_colors.dart';
import '../../core/theme/widgets/app_logo.dart';
import '../../core/theme/widgets/product_image.dart';
import '../orders/order_model.dart';
import '../orders/orders_provider.dart';
import '../orders/payment_method.dart';
import 'reviews_provider.dart';
import '../shop/product.dart';
import '../shop/product_provider.dart';
import 'add_product_dialog.dart';

class SellerDashboardScreen extends ConsumerStatefulWidget {
  const SellerDashboardScreen({super.key});

  @override
  ConsumerState<SellerDashboardScreen> createState() => _SellerDashboardScreenState();
}

class _SellerDashboardScreenState extends ConsumerState<SellerDashboardScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  String _orderFilter = 'All';
  String _productQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'delivered':
        return Colors.green;
      case 'shipped':
        return Colors.purple;
      case 'confirmed':
        return Colors.blue;
      case 'cancelled':
        return Colors.redAccent;
      case 'pending':
      default:
        return Colors.amber.shade800;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final orders = ref.watch(ordersProvider);
    final productsAsync = ref.watch(productsProvider);
    final s = AppStrings.of(context);

    // KPI Metrics calculation
    final totalRevenue = orders
        .where((o) => !o.status.toLowerCase().contains('cancel'))
        .fold<double>(0.0, (sum, o) => sum + o.total);
    final pendingOrders = orders.where((o) => o.status.toLowerCase() == 'pending').length;
    final productsCount = productsAsync.value?.length ?? 0;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.background,
        elevation: 0,
        title: Row(
          children: [
            const AppLogo(size: 34),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.t('Seller Dashboard'),
                    style: GoogleFonts.playfairDisplay(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: colors.text,
                    ),
                  ),
                  Text(
                    s.t('GlowCare Merchant Portal'),
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: colors.mutedText,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: colors.primary,
          unselectedLabelColor: colors.mutedText,
          indicatorColor: colors.primary,
          labelStyle: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600),
          unselectedLabelStyle: GoogleFonts.poppins(fontSize: 13),
          tabs: [
            Tab(icon: const Icon(Icons.receipt_long, size: 20), text: s.t('Orders')),
            Tab(icon: const Icon(Icons.inventory_2, size: 20), text: s.t('Products')),
            Tab(icon: const Icon(Icons.analytics, size: 20), text: s.t('Analytics & Settings')),
            Tab(icon: const Icon(Icons.reviews_outlined, size: 20), text: s.t('Reviews')),
          ],
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // KPI Summary Row
            _buildKpiRow(colors, isDark, totalRevenue, orders.length, pendingOrders, productsCount),

            // Tab Views
            Expanded(
              // Defensive bound: on some web window sizes the tab viewport can
              // hand down unconstrained width, which breaks Row/TextField.
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width,
                ),
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildOrdersTab(colors, isDark, orders),
                    _buildProductsTab(colors, isDark, productsAsync),
                    _buildSettingsTab(colors, isDark, totalRevenue, orders.length),
                    _buildReviewsTab(colors),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKpiRow(
    AppThemeColors colors,
    bool isDark,
    double totalRevenue,
    int ordersCount,
    int pendingCount,
    int productsCount,
  ) {
    final s = AppStrings.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        border: Border(bottom: BorderSide(color: colors.primary.withValues(alpha: 0.1))),
      ),
      child: Row(
        children: [
          _kpiCard(colors, s.t('Total Sales'), s.money(totalRevenue), Icons.monetization_on_outlined, colors.primary),
          const SizedBox(width: 8),
          _kpiCard(colors, s.t('Orders'), '$ordersCount', Icons.shopping_bag_outlined, Colors.blue),
          const SizedBox(width: 8),
          _kpiCard(colors, s.t('Pending'), '$pendingCount', Icons.hourglass_top, Colors.amber.shade800),
          const SizedBox(width: 8),
          _kpiCard(colors, s.t('Catalog'), '$productsCount', Icons.category_outlined, Colors.purple),
        ],
      ),
    );
  }

  Widget _kpiCard(AppThemeColors colors, String title, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 14, color: color),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(fontSize: 10, color: colors.mutedText),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w700, color: colors.text),
            ),
          ],
        ),
      ),
    );
  }

  // ================= 1. ORDERS TAB =================
  Widget _buildOrdersTab(AppThemeColors colors, bool isDark, List<Order> orders) {
    final s = AppStrings.of(context);
    final filtered = _orderFilter == 'All'
        ? orders
        : orders.where((o) => o.status.toLowerCase() == _orderFilter.toLowerCase()).toList();

    return Column(
      children: [
        // Filter chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: Row(
            children: [
              for (final f in ['All', 'Pending', 'Confirmed', 'Shipped', 'Delivered', 'Cancelled'])
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ChoiceChip(
                    label: Text(s.t(f), style: GoogleFonts.poppins(fontSize: 11)),
                    selected: _orderFilter == f,
                    selectedColor: colors.primary,
                    labelStyle: TextStyle(
                      color: _orderFilter == f
                          ? (isDark ? const Color(0xFF141D1A) : AppColors.white)
                          : colors.text,
                    ),
                    backgroundColor: colors.cardBackground,
                    onSelected: (val) {
                      if (val) setState(() => _orderFilter = f);
                    },
                  ),
                ),
            ],
          ),
        ),

        // Orders list
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.inbox_outlined, size: 54, color: colors.mutedText),
                      const SizedBox(height: 10),
                      Text(
                        _orderFilter == 'All'
                            ? s.t('No customer orders received yet')
                            : s.tf('No orders with status "{status}"',
                                {'status': s.t(_orderFilter)}),
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(fontSize: 13, color: colors.mutedText),
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, i) {
                    final order = filtered[i];
                    final statusColor = _statusColor(order.status);
                    final payment = paymentMethodFromName(order.paymentMethod);

                    return Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: colors.cardBackground,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: colors.primary.withValues(alpha: 0.1)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Header: Order ID & Status Badge
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    s.tf('Order #{id}', {'id': order.id.toString()}),
                                    style: GoogleFonts.poppins(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: colors.text,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '${order.date.day}/${order.date.month}/${order.date.year}',
                                    style: GoogleFonts.poppins(fontSize: 11, color: colors.mutedText),
                                  ),
                                ],
                              ),
                              _statusBadge(order.status, statusColor),
                            ],
                          ),
                          const Divider(height: 18),

                          // Customer Info
                          Row(
                            children: [
                              Icon(Icons.person, size: 16, color: colors.primary),
                              const SizedBox(width: 6),
                              Text(
                                '${order.firstName} ${order.lastName}',
                                style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: colors.text),
                              ),
                              const Spacer(),
                              Icon(Icons.phone, size: 14, color: colors.mutedText),
                              const SizedBox(width: 4),
                              Text(order.phone, style: GoogleFonts.poppins(fontSize: 12, color: colors.text)),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(Icons.location_on_outlined, size: 16, color: colors.mutedText),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  '${order.wilaya} · ${order.address}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.poppins(fontSize: 12, color: colors.mutedText),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Icon(payment.icon, size: 15, color: colors.mutedText),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  '${s.t('Payment')}: ${s.t(payment.labelKey)}'
                                  '${order.paymentReference.isNotEmpty ? ' · ${order.paymentReference}' : ''}',
                                  style: GoogleFonts.poppins(fontSize: 11, color: colors.mutedText),
                                ),
                              ),
                              if (order.paymentStatus == 'pending')
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: Colors.orange.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    s.t('Awaiting payment verification'),
                                    style: GoogleFonts.poppins(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.orange.shade800,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),

                          // Items preview
                          Text(
                            s.tf('Items ordered ({count}):', {'count': '${order.items.length}'}),
                            style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w600, color: colors.mutedText),
                          ),
                          const SizedBox(height: 4),
                          for (final it in order.items)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text('• ${it.product.name} (x${it.quantity})',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.poppins(fontSize: 12, color: colors.text)),
                                  ),
                                  Text(s.money(it.product.price * it.quantity),
                                      style: GoogleFonts.poppins(fontSize: 12, color: colors.text)),
                                ],
                              ),
                            ),
                          const SizedBox(height: 8),

                          // Total and Status update action
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${s.t('Total')}: ${s.money(order.total)}',
                                style: GoogleFonts.poppins(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: colors.primary,
                                ),
                              ),
                              PopupMenuButton<String>(
                                onSelected: (newStatus) {
                                  ref.read(ordersProvider.notifier).updateStatus(order.id, newStatus);
                                },
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                color: colors.cardBackground,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: colors.primary.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        s.t('Update Status'),
                                        style: GoogleFonts.poppins(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: colors.primary,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Icon(Icons.arrow_drop_down, size: 16, color: colors.primary),
                                    ],
                                  ),
                                ),
                                itemBuilder: (context) => [
                                  for (final st in ['Pending', 'Confirmed', 'Shipped', 'Delivered', 'Cancelled'])
                                    PopupMenuItem(
                                      value: st,
                                      child: Text(s.t(st), style: TextStyle(color: colors.text, fontSize: 13)),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _statusBadge(String status, Color color) {
    final s = AppStrings.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        s.t(status),
        style: GoogleFonts.poppins(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }

  // ================= 2. PRODUCTS TAB =================
  Widget _buildProductsTab(AppThemeColors colors, bool isDark, AsyncValue<List<Product>> productsAsync) {
    final s = AppStrings.of(context);
    return Column(
      children: [
        // Search & Add product bar
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  onChanged: (v) => setState(() => _productQuery = v.trim().toLowerCase()),
                  style: GoogleFonts.poppins(fontSize: 13, color: colors.text),
                  decoration: InputDecoration(
                    hintText: s.t('Search inventory...'),
                    hintStyle: GoogleFonts.poppins(fontSize: 12, color: colors.mutedText),
                    prefixIcon: Icon(Icons.search, size: 18, color: colors.mutedText),
                    fillColor: colors.inputFill,
                    filled: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              ElevatedButton.icon(
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (_) => const AddProductDialog(),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: colors.primary,
                  foregroundColor: isDark ? const Color(0xFF141D1A) : AppColors.white,
                  // Theme minimumSize is Size.fromHeight (infinite width) and
                  // would assert inside this unbounded Row.
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                icon: const Icon(Icons.add, size: 18),
                label: Text(s.t('Add Item'), style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ),

        // Products list
        Expanded(
          child: productsAsync.when(
            loading: () => Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.hourglass_empty, size: 18),
                  const SizedBox(width: 8),
                  Text(s.t('Loading...'), style: TextStyle(color: colors.text)),
                  TextButton(
                    onPressed: () => ref.invalidate(productsProvider),
                    child: Text(s.t('Retry')),
                  ),
                ],
              ),
            ),
            error: (e, _) => Center(
                child: Text(s.tf('Error: {error}', {'error': '$e'}),
                    style: TextStyle(color: colors.text))),
            data: (products) {
              final list = _productQuery.isEmpty
                  ? products
                  : products.where((p) =>
                      p.name.toLowerCase().contains(_productQuery) ||
                      p.brand.toLowerCase().contains(_productQuery) ||
                      p.category.toLowerCase().contains(_productQuery)).toList();

              if (list.isEmpty) {
                return Center(
                  child: Text(
                      s.tf('No products found matching "{query}"',
                          {'query': _productQuery}),
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(color: colors.mutedText)),
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, i) {
                  final p = list[i];
                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colors.cardBackground,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: colors.primary.withValues(alpha: 0.08)),
                    ),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: ProductImage(path: p.image, size: 60),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: colors.text,
                                ),
                              ),
                              Text(
                                '${p.brand} · ${s.t(p.category)}',
                                style: GoogleFonts.poppins(fontSize: 11, color: colors.mutedText),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                s.money(p.price),
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: colors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.edit_outlined, color: colors.primary, size: 20),
                          tooltip: s.t('Edit Product'),
                          onPressed: () {
                            showDialog(
                              context: context,
                              builder: (_) => AddProductDialog(productToEdit: p),
                            );
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                          tooltip: s.t('Delete Product'),
                          onPressed: () {
                            _confirmDeleteProduct(p);
                          },
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  void _confirmDeleteProduct(Product product) {
    final s = AppStrings.of(context);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(s.t('Delete Product')),
        content: Text(s.tf(
          'Are you sure you want to remove "{name}" from your catalog?',
          {'name': product.name},
        )),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(s.t('Cancel')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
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

  // ================= 4. REVIEWS TAB =================
  Widget _buildReviewsTab(AppThemeColors colors) {
    final s = AppStrings.of(context);
    final reviews = ref.watch(reviewsProvider);
    final notifier = ref.read(reviewsProvider.notifier);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  s.t('Reviews'),
                  style: GoogleFonts.playfairDisplay(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: colors.text,
                  ),
                ),
              ),
              IconButton(
                tooltip: s.t('Add review'),
                icon: Icon(Icons.add_comment_outlined, color: colors.primary),
                onPressed: _showAddReviewDialog,
              ),
            ],
          ),
        ),
        Expanded(
          child: reviews.isEmpty
              ? Center(
                  child: Text(
                    s.t('No reviews yet'),
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: colors.mutedText,
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  itemCount: reviews.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final review = reviews[index];
                    final stars = '★' * review.rating.round();
                    return Card(
                      color: colors.cardBackground,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '$stars  ${review.rating.toStringAsFixed(1)}',
                                    style: GoogleFonts.poppins(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.amber.shade800,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: review.isVisible
                                        ? Colors.green.withValues(alpha: 0.12)
                                        : Colors.grey.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    s.t(review.isVisible ? 'Visible' : 'Hidden'),
                                    style: GoogleFonts.poppins(
                                      fontSize: 10,
                                      color: review.isVisible
                                          ? Colors.green.shade800
                                          : colors.mutedText,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              review.productName,
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: colors.primary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${review.author} · ${review.date.toString().substring(0, 10)}',
                              style: GoogleFonts.poppins(
                                fontSize: 10,
                                color: colors.mutedText,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              review.text,
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                color: colors.text,
                              ),
                            ),
                            if (review.sellerReply != null) ...[
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: colors.primary.withValues(alpha: 0.07),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '${s.t('Seller reply')}: ${review.sellerReply}',
                                  style: GoogleFonts.poppins(
                                    fontSize: 11,
                                    color: colors.text,
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 4,
                              children: [
                                TextButton.icon(
                                  onPressed: () => _showReplyDialog(review),
                                  icon: const Icon(Icons.reply, size: 16),
                                  label: Text(s.t('Reply')),
                                ),
                                TextButton.icon(
                                  onPressed: () =>
                                      notifier.toggleVisibility(review.id),
                                  icon: Icon(
                                    review.isVisible
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined,
                                    size: 16,
                                  ),
                                  label: Text(
                                      s.t(review.isVisible ? 'Hide' : 'Show')),
                                ),
                                TextButton.icon(
                                  onPressed: () => notifier.delete(review.id),
                                  icon: const Icon(Icons.delete_outline, size: 16),
                                  label: Text(s.t('Delete')),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  void _showReplyDialog(StoreReview review) {
    final s = AppStrings.of(context);
    final colors = AppThemeColors.of(context);
    final controller = TextEditingController(text: review.sellerReply ?? '');

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: colors.background,
        title: Text(s.t('Reply'),
            style: GoogleFonts.playfairDisplay(
                fontWeight: FontWeight.w700, color: colors.text)),
        content: TextField(
          controller: controller,
          maxLines: 3,
          style: TextStyle(color: colors.text),
          decoration: InputDecoration(
            hintText: s.t('Your reply'),
            fillColor: colors.inputFill,
            filled: true,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(s.t('Cancel')),
          ),
          ElevatedButton(
            onPressed: () {
              ref
                  .read(reviewsProvider.notifier)
                  .reply(review.id, controller.text);
              Navigator.of(context).pop();
            },
            child: Text(s.t('Save')),
          ),
        ],
      ),
    );
  }

  void _showAddReviewDialog() {
    final s = AppStrings.of(context);
    final colors = AppThemeColors.of(context);
    final products = ref.read(productsProvider).value ?? const [];
    if (products.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.t('Add a product first'))),
      );
      return;
    }

    String productId = products.first.id;
    double rating = 5;
    final authorController = TextEditingController();
    final textController = TextEditingController();

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          backgroundColor: colors.background,
          title: Text(s.t('Add review'),
              style: GoogleFonts.playfairDisplay(
                  fontWeight: FontWeight.w700, color: colors.text)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: productId,
                  decoration: InputDecoration(labelText: s.t('Product')),
                  items: [
                    for (final product in products)
                      DropdownMenuItem(
                        value: product.id,
                        child: Text(product.name),
                      ),
                  ],
                  onChanged: (value) =>
                      setDialogState(() => productId = value ?? products.first.id),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: authorController,
                  style: TextStyle(color: colors.text),
                  decoration: InputDecoration(
                    labelText: s.t('Author'),
                    fillColor: colors.inputFill,
                    filled: true,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: textController,
                  maxLines: 3,
                  style: TextStyle(color: colors.text),
                  decoration: InputDecoration(
                    labelText: s.t('Review'),
                    fillColor: colors.inputFill,
                    filled: true,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text(s.t('Rating'),
                        style: GoogleFonts.poppins(
                            fontSize: 12, color: colors.mutedText)),
                    Expanded(
                      child: Slider(
                        value: rating,
                        min: 1,
                        max: 5,
                        divisions: 4,
                        label: rating.toStringAsFixed(0),
                        onChanged: (value) =>
                            setDialogState(() => rating = value),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(s.t('Cancel')),
            ),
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
                        author: authorController.text.trim().isEmpty
                            ? s.t('Customer')
                            : authorController.text.trim(),
                        rating: rating,
                        text: textController.text.trim().isEmpty
                            ? s.t('No comment')
                            : textController.text.trim(),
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

  // ================= 3. SETTINGS & ANALYTICS TAB =================
  Widget _buildSettingsTab(AppThemeColors colors, bool isDark, double totalRevenue, int ordersCount) {
    final s = AppStrings.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.t('Store Details & Commercial Settings'),
              style: GoogleFonts.playfairDisplay(fontSize: 18, fontWeight: FontWeight.w700, color: colors.text)),
          const SizedBox(height: 12),

          _settingCard(colors, [
            _tile(colors, Icons.store, s.t('Store Commercial Name'), 'GlowCare Cosmetics SARL'),
            _tile(colors, Icons.badge, s.t('Commercial License'),
                s.t('E-Commerce Retail (Algeria - 58 Wilayas)')),
            _tile(colors, Icons.local_shipping, s.t('Default Delivery Fee'), s.money(500)),
            _tile(colors, Icons.currency_exchange, s.t('Operating Currency'),
                s.t('Algerian Dinar (DZD / DA)')),
          ]),
          const SizedBox(height: 20),

          Text(s.t('Inventory & Demo Data Actions'),
              style: GoogleFonts.playfairDisplay(fontSize: 18, fontWeight: FontWeight.w700, color: colors.text)),
          const SizedBox(height: 12),

          _settingCard(colors, [
            ListTile(
              leading: Icon(Icons.refresh, color: colors.primary),
              title: Text(s.t('Reset Catalog to Demo Default'), style: GoogleFonts.poppins(fontSize: 13, color: colors.text)),
              subtitle: Text(s.t('Restore the original demo catalog'), style: GoogleFonts.poppins(fontSize: 11, color: colors.mutedText)),
              trailing: ElevatedButton(
                onPressed: () async {
                  await ref.read(productsProvider.notifier).resetToDefaults();
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(s.t('Catalog restored to defaults'))),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: colors.primary,
                  foregroundColor: isDark ? const Color(0xFF141D1A) : AppColors.white,
                  minimumSize: const Size(80, 36),
                ),
                child: Text(s.t('Reset'), style: const TextStyle(fontSize: 12)),
              ),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _settingCard(AppThemeColors colors, List<Widget> children) {
    return Material(
      color: colors.cardBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: colors.primary.withValues(alpha: 0.1)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }

  Widget _tile(AppThemeColors colors, IconData icon, String title, String value) {
    return ListTile(
      leading: Icon(icon, color: colors.primary, size: 22),
      title: Text(title, style: GoogleFonts.poppins(fontSize: 12, color: colors.mutedText)),
      subtitle: Text(value, style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600, color: colors.text)),
    );
  }
}
