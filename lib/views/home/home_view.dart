import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../repositories/auth_repository.dart';
import '../admin/admin_home_view.dart';
import '../auth/login_view.dart';
import '../catalog/catalog_view.dart';
import '../profile/profile_view.dart';
import '../widgets/empty_state.dart';

/// Halaman utama dengan navigasi sesuai peran: `AdminHomeView` untuk admin,
/// atau tampilan katalog pelanggan untuk tamu & customer.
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

class _HomeContent extends StatefulWidget {
  const _HomeContent();

  @override
  State<_HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends State<_HomeContent> {
  int _currentIndex = 0;

  void _select(int index) => setState(() => _currentIndex = index);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          CatalogView(onOpenProfile: () => _select(2)),
          _CartPlaceholderTab(onShop: () => _select(0)),
          const ProfileView(),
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
          selectedIndex: _currentIndex,
          onDestinationSelected: _select,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.storefront_outlined),
              selectedIcon: Icon(Icons.storefront_rounded),
              label: 'Produk',
            ),
            NavigationDestination(
              icon: Icon(Icons.shopping_cart_outlined),
              selectedIcon: Icon(Icons.shopping_cart_rounded),
              label: 'Keranjang',
            ),
            NavigationDestination(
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

class _CartPlaceholderTab extends StatelessWidget {
  const _CartPlaceholderTab({required this.onShop});

  final VoidCallback onShop;

  @override
  Widget build(BuildContext context) {
    final isLoggedIn = context.select<AuthRepository, bool>(
      (auth) => auth.isLoggedIn,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Keranjang')),
      body: isLoggedIn
          ? EmptyState(
              icon: Icons.shopping_cart_outlined,
              title: 'Keranjang masih kosong',
              message:
                  'Fitur keranjang belanja akan segera hadir. Sambil menunggu, '
                  'yuk lihat-lihat produk dulu!',
              action: FilledButton.icon(
                onPressed: onShop,
                icon: const Icon(Icons.storefront_outlined),
                label: const Text('Mulai Belanja'),
              ),
            )
          : EmptyState(
              icon: Icons.shopping_cart_outlined,
              title: 'Masuk untuk lihat keranjang',
              message:
                  'Silakan masuk ke akunmu untuk menambahkan dan melihat produk '
                  'di keranjang belanja.',
              action: FilledButton.icon(
                onPressed: () => LoginView.open(
                  context,
                  subtitle: 'Masuk dulu untuk melihat keranjang belanjamu.',
                ),
                icon: const Icon(Icons.login_rounded),
                label: const Text('Masuk'),
              ),
            ),
    );
  }
}
