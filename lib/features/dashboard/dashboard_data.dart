import '../orders/order_model.dart';
import '../shop/product.dart';

/// Pure derivations from the app's real order/product data.
///
/// Nothing here invents numbers: when there is no data the helpers return
/// zeroes/empty collections and the UI shows an honest empty state.
class DashboardData {
  static const monthLabels = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  static bool _counted(Order order) =>
      !order.status.toLowerCase().contains('cancel');

  static double revenue(List<Order> orders) => orders
      .where(_counted)
      .fold<double>(0, (sum, order) => sum + order.total);

  static double revenueBetween(
    List<Order> orders,
    DateTime from,
    DateTime to,
  ) =>
      orders
          .where(
            (o) =>
                _counted(o) &&
                !o.date.isBefore(from) &&
                o.date.isBefore(to),
          )
          .fold<double>(0, (sum, order) => sum + order.total);

  static int countBetween(List<Order> orders, DateTime from, DateTime to) =>
      orders
          .where(
            (o) =>
                _counted(o) &&
                !o.date.isBefore(from) &&
                o.date.isBefore(to),
          )
          .length;

  /// Returns null when there is no previous baseline to compare against.
  static double? changePercent(double current, double previous) {
    if (previous <= 0) return null;
    return ((current - previous) / previous) * 100;
  }

  static List<double> monthlyRevenue(List<Order> orders, int year) {
    final values = List<double>.filled(12, 0);
    for (final order in orders) {
      if (!_counted(order) || order.date.year != year) continue;
      final month = order.date.month - 1;
      if (month >= 0 && month < 12) values[month] += order.total;
    }
    return values;
  }

  static List<({String name, int units, double revenue})> trendingItems(
    List<Order> orders,
    List<Product> products, {
    int limit = 5,
  }) {
    final catalog = {for (final p in products) p.id: p};
    final units = <String, int>{};
    final revenueByItem = <String, double>{};
    for (final order in orders) {
      if (!_counted(order)) continue;
      for (final item in order.items) {
        final name = item.product.name;
        units[name] = (units[name] ?? 0) + item.quantity;
        revenueByItem[name] =
            (revenueByItem[name] ?? 0) + item.product.price * item.quantity;
      }
    }
    final rows = units.entries
        .map(
          (entry) => (
            name: catalog[entry.key]?.name ?? entry.key,
            units: entry.value,
            revenue: revenueByItem[entry.key] ?? 0,
          ),
        )
        .toList()
      ..sort((a, b) => b.units.compareTo(a.units));
    return rows.take(limit).toList();
  }

  static Map<String, double> revenueByCategory(
    List<Order> orders,
    List<Product> products,
  ) {
    final catalog = {for (final p in products) p.id: p};
    final result = <String, double>{};
    for (final order in orders) {
      if (!_counted(order)) continue;
      for (final item in order.items) {
        final category = catalog[item.product.id]?.category.isNotEmpty == true
            ? catalog[item.product.id]!.category
            : (item.product.category.isEmpty
                ? 'Skincare'
                : item.product.category);
        result[category] =
            (result[category] ?? 0) + item.product.price * item.quantity;
      }
    }
    return result;
  }

  static Map<String, int> paymentCounts(List<Order> orders) {
    final result = <String, int>{};
    for (final order in orders) {
      if (!_counted(order)) continue;
      final key = order.paymentMethod.isEmpty ? 'cod' : order.paymentMethod;
      result[key] = (result[key] ?? 0) + 1;
    }
    return result;
  }

  /// Revenue grouped by delivery wilaya — the app's real geographic data.
  static Map<String, double> revenueByWilaya(List<Order> orders) {
    final result = <String, double>{};
    for (final order in orders) {
      if (!_counted(order)) continue;
      final wilaya = order.wilaya.trim().isEmpty ? 'Unknown' : order.wilaya.trim();
      result[wilaya] = (result[wilaya] ?? 0) + order.total;
    }
    return result;
  }

  static List<Order> recent(List<Order> orders, {int limit = 5}) {
    final sorted = [...orders]..sort((a, b) => b.date.compareTo(a.date));
    return sorted.take(limit).toList();
  }
}
