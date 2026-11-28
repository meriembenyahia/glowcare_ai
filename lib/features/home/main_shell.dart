import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/localization/app_strings.dart';
import '../../core/role/role_access.dart';
import '../../core/role/role_provider.dart';
import '../../core/theme/widgets/app_colors.dart';
import '../auth/auth_provider.dart';
import '../dashboard/admin_dashboard_screen.dart';
import '../developer/developer_console_screen.dart';
import '../ingredients/ingredient_checker_screen.dart';
import '../orders/order_history_screen.dart';
import '../orders/orders_provider.dart';
import '../routine/routine_screen.dart';
import '../shop/shop_screen.dart';
import 'home_screen.dart';

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  int _index = 0;
  AuthStatus? _previousAuthStatus;
  String? _autoRoutedEmail;

  final List<Widget> _pages = const [
    HomeScreen(),
    ShopScreen(),
    IngredientCheckerScreen(),
    RoutineScreen(),
    OrderHistoryScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final activeRole = ref.watch(roleProvider);
    final authStatus = ref.watch(authProvider);
    final email = ref.read(authProvider.notifier).userEmail;
    final isAdmin = isVerifiedAdmin(email);
    final loggedIn = authStatus == AuthStatus.loggedIn;

    // Hard guard: never expose seller/dev portals to guests or non-admins,
    // even if a stale role was restored from local storage.
    if (_previousAuthStatus != null && _previousAuthStatus != authStatus) {
      // Never leave one account's orders or role visible to the next user.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(ordersProvider.notifier).reset();
        ref.read(roleProvider.notifier).setRole(AppRole.customer);
      });
    }
    _previousAuthStatus = authStatus;

    // A signed-in owner account (seller or admin e-mail) lands directly in the
    // merchant console, once per account, so an explicit later role change is
    // not overridden on every rebuild.
    if (loggedIn && isSellerEmail(email)) {
      if (_autoRoutedEmail != email) {
        _autoRoutedEmail = email;
        if (activeRole == AppRole.customer) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            ref.read(roleProvider.notifier).setRole(AppRole.seller);
          });
        }
      }
    } else {
      _autoRoutedEmail = null;
    }

    // The merchant console only opens for the store owner e-mails above;
    // guests stay in the read-only customer shell and developer is admin-only.
    final canUseSeller = loggedIn && isSellerEmail(email);
    final canUseDeveloper = isAdmin;
    final effectiveRole = (activeRole == AppRole.seller && !canUseSeller) ||
            (activeRole == AppRole.developer && !canUseDeveloper)
        ? AppRole.customer
        : activeRole;
    if (effectiveRole != activeRole) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(roleProvider.notifier).setRole(AppRole.customer);
      });
    }

    // Switch view according to active commercial role
    if (effectiveRole == AppRole.seller) {
      return const AdminDashboardScreen();
    }
    if (effectiveRole == AppRole.developer) {
      return const DeveloperConsoleScreen();
    }

    final colors = AppThemeColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final strings = AppStrings.of(context);

    return Scaffold(
      backgroundColor: colors.background,
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: NavigationBar(
        backgroundColor: colors.background,
        indicatorColor: isDark ? colors.cardBackground : AppColors.cream,
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          NavigationDestination(
            icon: Icon(Icons.home_outlined, color: colors.mutedText),
            selectedIcon: Icon(Icons.home, color: colors.primary),
            label: strings.navHome,
          ),
          NavigationDestination(
            icon: Icon(Icons.shopping_bag_outlined, color: colors.mutedText),
            selectedIcon: Icon(Icons.shopping_bag, color: colors.primary),
            label: strings.navShop,
          ),
          NavigationDestination(
            icon: Icon(Icons.science_outlined, color: colors.mutedText),
            selectedIcon: Icon(Icons.science, color: colors.primary),
            label: strings.navBeautyLab,
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined, color: colors.mutedText),
            selectedIcon: Icon(Icons.calendar_month, color: colors.primary),
            label: strings.navRoutine,
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined, color: colors.mutedText),
            selectedIcon: Icon(Icons.receipt_long, color: colors.primary),
            label: strings.navOrders,
          ),
        ],
      ),
    );
  }
}
