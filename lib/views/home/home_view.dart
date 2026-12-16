import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../repositories/admin_repository.dart';
import '../../repositories/auth_repository.dart';
import '../../repositories/cart_repository.dart';
import '../admin/admin_activity_view.dart';
import '../admin/admin_home_view.dart';
import '../cart/cart_view.dart';
import '../catalog/catalog_view.dart';
import '../profile/profile_view.dart';

class HomeView extends StatelessWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.select<AuthRepository, bool>(
      (auth) => auth.isAdmin,
    );
    return isAdmin ? const AdminHomeView() : const _HomeContent();
  }
}

enum _HomeTab { catalog, cart, activity, profile }

class _HomeContent extends StatefulWidget {
  const _HomeContent();

  @override
  State<_HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends State<_HomeContent> {
  _HomeTab _currentTab = _HomeTab.catalog;

  void _selectTab(_HomeTab tab) => setState(() => _currentTab = tab);

  @override
  Widget build(BuildContext context) {
    final cartCount = context.select<CartRepository, int>(
      (cart) => cart.productCount,
    );
    final isLoggedIn = context.select<AuthRepository, bool>(
      (auth) => auth.currentUser != null,
    );
    final rawUnreadCount = context.select<AdminRepository, int>(
      (repo) => repo.unreadNotificationsCount,
    );
    final unreadCount = isLoggedIn ? rawUnreadCount : 0;

    final tabs = [
      _HomeTab.catalog,
      _HomeTab.cart,
      if (isLoggedIn) _HomeTab.activity,
      _HomeTab.profile,
    ];
    final activeTab = tabs.contains(_currentTab)
        ? _currentTab
        : _HomeTab.catalog;
    final selectedIndex = tabs.indexOf(activeTab);

    return Scaffold(
      body: IndexedStack(
        index: selectedIndex,
        children: [
          CatalogView(
            key: const ValueKey(_HomeTab.catalog),
            onOpenProfile: () => _selectTab(_HomeTab.profile),
          ),
          CartView(
            key: const ValueKey(_HomeTab.cart),
            onShop: () => _selectTab(_HomeTab.catalog),
          ),
          if (isLoggedIn)
            const AdminActivityView(key: ValueKey(_HomeTab.activity)),
          const ProfileView(key: ValueKey(_HomeTab.profile)),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          boxShadow: [
            BoxShadow(
              color: Color(0x0F0F172A),
              blurRadius: 20,
              offset: Offset(0, -4),
            ),
          ],
        ),
        child: NavigationBar(
          selectedIndex: selectedIndex,
          onDestinationSelected: (index) => _selectTab(tabs[index]),
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.storefront_outlined),
              selectedIcon: Icon(Icons.storefront_rounded),
              label: 'Produk',
            ),
            NavigationDestination(
              icon: Badge.count(
                count: cartCount,
                isLabelVisible: cartCount > 0,
                child: const Icon(Icons.shopping_cart_outlined),
              ),
              selectedIcon: Badge.count(
                count: cartCount,
                isLabelVisible: cartCount > 0,
                child: const Icon(Icons.shopping_cart_rounded),
              ),
              label: 'Keranjang',
            ),
            if (isLoggedIn)
              NavigationDestination(
                icon: Badge.count(
                  count: unreadCount,
                  isLabelVisible: unreadCount > 0,
                  child: const Icon(Icons.notifications_outlined),
                ),
                selectedIcon: Badge.count(
                  count: unreadCount,
                  isLabelVisible: unreadCount > 0,
                  child: const Icon(Icons.notifications_rounded),
                ),
                label: 'Aktivitas',
              ),
            const NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Profil',
            ),
          ],
        ),
      ),
    );
  }
}
