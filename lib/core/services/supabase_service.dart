import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../features/shop/product.dart';
import '../../features/orders/order_model.dart';

class SupabaseService {
  // Publishable keys are public by design; access control is enforced by RLS.
  // Override per environment with: --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_PUBLISHABLE_KEY=...
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://ppphfquwtjyacbeewjyc.supabase.co',
  );
  static const String supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_u2Jm05Gm3t0Tx04GPOfdSA_h3RSumi-',
  );

  /// Kept for compatibility with older call sites.
  static const String supabaseAnonKey = supabasePublishableKey;

  static bool _ready = false;

  static Future<void> initialize() async {
    final uri = Uri.tryParse(supabaseUrl);
    if (supabasePublishableKey.isEmpty ||
        uri == null ||
        uri.scheme.isEmpty ||
        uri.host.isEmpty) {
      return;
    }
    try {
      await Supabase.initialize(
        url: supabaseUrl,
        publishableKey: supabasePublishableKey,
      );
      _ready = true;
    } catch (e) {
      _ready = false;
      _log('Supabase initialize error: $e');
    }
  }

  static void _log(String message) {
    if (kDebugMode) debugPrint(message);
  }

  static SupabaseClient get client => Supabase.instance.client;
  static bool get isInitialized => _ready;

  // ================= 🔐 AUTHENTICATION =================
  static User? get currentUser => isInitialized ? client.auth.currentUser : null;

  static Future<AuthResponse?> signUp({
    required String email,
    required String password,
    String name = '',
  }) async {
    if (!isInitialized) return null;
    return await client.auth.signUp(
      email: email,
      password: password,
      data: name.isEmpty ? null : {'full_name': name},
    );
  }

  static Future<void> resetPassword(String email) async {
    if (!isInitialized) return;
    await client.auth.resetPasswordForEmail(email);
  }

  static Future<AuthResponse?> signIn({
    required String email,
    required String password,
  }) async {
    if (!isInitialized) return null;
    return await client.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  static Future<void> signOut() async {
    if (!isInitialized) return;
    await client.auth.signOut();
  }

  // ================= 🛍️ PRODUCTS =================
  static Future<List<Product>?> getProducts() async {
    if (!isInitialized) return null;
    try {
      final response = await client.from('products').select();
      final data = response as List<dynamic>;
      if (data.isEmpty) return null;

      return data.map((json) {
        final Map<String, dynamic> j = Map<String, dynamic>.from(json as Map);
        final rawIng = j['ingredients'];
        final List<String> ingredients = [];
        if (rawIng is List) {
          for (final item in rawIng) {
            if (item != null) ingredients.add(item.toString());
          }
        }
        return Product(
          id: (j['id'] ?? '').toString(),
          name: (j['name'] ?? '').toString(),
          brand: (j['brand'] ?? 'GlowCare').toString(),
          price: (j['price'] as num?)?.toDouble() ?? 0.0,
          rating: (j['rating'] as num?)?.toDouble() ?? 4.5,
          category: (j['category'] ?? 'Skincare').toString(),
          image: (j['image'] ?? '').toString(),
          description: (j['description'] ?? '').toString(),
          ingredients: ingredients,
        );
      }).toList();
    } catch (e) {
      _log('Supabase getProducts error: $e');
      return null;
    }
  }

  // ================= 🛒 ORDERS =================
  static Future<bool> saveOrder(Order order) async {
    if (!isInitialized) return false;
    try {
      final userId = currentUser?.id;
      await client.from('orders').insert({
        'id': order.id,
        'user_id': userId,
        'first_name': order.firstName,
        'last_name': order.lastName,
        'phone': order.phone,
        'wilaya': order.wilaya,
        'address': order.address,
        'subtotal': order.subtotal,
        'discount': order.discount,
        'delivery': order.delivery,
        'total': order.total,
        'items': order.toJson()['items'],
        'status': order.status,
        'payment_method': order.paymentMethod,
        'payment_status': order.paymentStatus,
        'payment_reference': order.paymentReference,
        'created_at': order.date.toIso8601String(),
      });
      return true;
    } catch (e) {
      _log('Supabase saveOrder error: $e');
      return false;
    }
  }

  /// Persists seller status changes / deletions. Only authenticated users with
  /// the RLS policies from `supabase_schema.sql` can update rows.
  static Future<bool> updateOrderStatus(String id, String status) async {
    if (!isInitialized || currentUser == null) return false;
    try {
      await client
          .from('orders')
          .update({'status': status})
          .eq('id', id)
          .eq('user_id', currentUser!.id);
      return true;
    } catch (e) {
      _log('Supabase updateOrderStatus error: $e');
      return false;
    }
  }

  static Future<bool> deleteOrder(String id) async {
    if (!isInitialized || currentUser == null) return false;
    try {
      await client
          .from('orders')
          .delete()
          .eq('id', id)
          .eq('user_id', currentUser!.id);
      return true;
    } catch (e) {
      _log('Supabase deleteOrder error: $e');
      return false;
    }
  }

  static Future<List<Order>?> getOrders() async {
    if (!isInitialized) return null;
    try {
      final userId = currentUser?.id;
      if (userId == null) return [];
      final response = await client
          .from('orders')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false);
      final data = response as List<dynamic>;

      return data.map((row) {
        final j = Map<String, dynamic>.from(row as Map);
        final Map<String, dynamic> json = {
          'id': j['id'] ?? '',
          'firstName': j['first_name'] ?? '',
          'lastName': j['last_name'] ?? '',
          'phone': j['phone'] ?? '',
          'wilaya': j['wilaya'] ?? '',
          'address': j['address'] ?? '',
          'subtotal': j['subtotal'] ?? 0,
          'discount': j['discount'] ?? 0,
          'delivery': j['delivery'] ?? 0,
          'date': j['created_at'] ?? DateTime.now().toIso8601String(),
          'status': j['status'] ?? 'Pending',
          'paymentMethod': j['payment_method'] ?? 'cod',
          'paymentStatus': j['payment_status'] ?? 'cod',
          'paymentReference': j['payment_reference'] ?? '',
          'items': j['items'] is List ? j['items'] : [],
        };
        return Order.fromJson(json);
      }).toList();
    } catch (e) {
      _log('Supabase getOrders error: $e');
      return null;
    }
  }

  // ================= 📦 CATALOG WRITES (seller portal) =================
  static Future<bool> saveProduct(Product product) async {
    if (!isInitialized || currentUser == null) return false;
    try {
      await client.from('products').upsert(product.toJson());
      return true;
    } catch (e) {
      _log('Supabase saveProduct error: $e');
      return false;
    }
  }

  static Future<bool> deleteProduct(String id) async {
    if (!isInitialized || currentUser == null) return false;
    try {
      await client.from('products').delete().eq('id', id);
      return true;
    } catch (e) {
      _log('Supabase deleteProduct error: $e');
      return false;
    }
  }
}
