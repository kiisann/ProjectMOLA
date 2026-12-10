import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:project_mola/app.dart';

import 'helpers/fakes.dart';

class _AdminFakeServer {
  final Map<String, Object?> adminUser = {
    'id': 1,
    'name': 'Admin Mola',
    'email': 'admin@tokodemo.test',
    'phone': '081111111111',
    'role': 'admin',
  };

  final List<Map<String, dynamic>> categories = [
    {
      'id': 1,
      'name': 'Elektronik',
      'slug': 'elektronik',
      'description': 'Produk elektronik',
      'image': null,
      'is_active': true,
    },
    {
      'id': 2,
      'name': 'Fashion',
      'slug': 'fashion',
      'description': 'Produk fashion',
      'image': null,
      'is_active': false,
    },
  ];

  final List<Map<String, dynamic>> products = [
    {
      'id': 1,
      'category': {'id': 1, 'name': 'Elektronik', 'slug': 'elektronik'},
      'name': 'Laptop Asus',
      'slug': 'laptop-asus',
      'sku': 'SKU-0001',
      'description': 'Laptop kerja',
      'price': '7500000.00',
      'stock': 3,
      'weight': '1200.00',
      'image': null,
      'image_url': null,
      'is_active': true,
    },
    {
      'id': 2,
      'category': {'id': 2, 'name': 'Fashion', 'slug': 'fashion'},
      'name': 'Kemeja Linen',
      'slug': 'kemeja-linen',
      'sku': 'SKU-0002',
      'description': 'Kemeja santai',
      'price': '175000.00',
      'stock': 15,
      'weight': '300.00',
      'image': null,
      'image_url': null,
      'is_active': true,
    },
  ];

  final List<Map<String, dynamic>> notifications = [
    {
      'id': 1,
      'title': 'Stok Menipis',
      'message': 'Stok Laptop Asus tersisa 3 unit.',
      'type': 'stock',
      'is_read': false,
      'created_at': '2026-12-09T10:00:00Z',
    },
    {
      'id': 2,
      'title': 'Pesanan Baru',
      'message': 'Pesanan #101 sudah dibayar.',
      'type': 'order',
      'is_read': true,
      'created_at': '2026-12-08T09:00:00Z',
    },
  ];

  final List<Map<String, dynamic>> histories = [
    {
      'id': 1,
      'title': 'Produk Diperbarui',
      'description': 'Admin memperbarui harga Laptop Asus.',
      'user_name': 'Admin Mola',
      'category': 'Produk',
      'created_at': '2026-12-09T11:00:00Z',
    },
  ];

  late final FakeServer fake = FakeServer(_handle);

  FakeReply _handle(RequestOptions request) {
    final method = request.method;
    final path = request.path;

    if (method == 'POST' && path == '/login') {
      return (
        200,
        {
          'success': true,
          'data': {
            'user': adminUser,
            'token': '99|admin',
            'token_type': 'Bearer',
          },
        },
      );
    }
    if (method == 'POST' && path == '/logout') {
      return (200, {'success': true, 'message': 'Logout berhasil.'});
    }
    if (method == 'GET' && path == '/profile') {
      return (
        200,
        {
          'success': true,
          'data': {'user': adminUser},
        },
      );
    }

    if (method == 'GET' && path == '/categories') {
      return (
        200,
        {
          'success': true,
          'data': categories,
          'pagination': {
            'current_page': 1,
            'per_page': 10,
            'total': categories.length,
            'last_page': 1,
          },
        },
      );
    }
    if (method == 'POST' && path == '/categories') {
      final body = request.data as Map<String, dynamic>;
      final created = {
        'id': 3,
        'name': body['name'],
        'slug': body['slug'],
        'description': body['description'],
        'image': null,
        'is_active': body['is_active'] ?? true,
      };
      categories.add(created);
      return (201, {'success': true, 'data': created});
    }
    if (method == 'PUT' && path.startsWith('/categories/')) {
      final id = int.parse(path.split('/').last);
      final body = request.data as Map<String, dynamic>;
      final index = categories.indexWhere((c) => c['id'] == id);
      categories[index] = {
        ...categories[index],
        'name': body['name'],
        'slug': body['slug'],
        'description': body['description'],
        'is_active': body['is_active'],
      };
      return (200, {'success': true, 'data': categories[index]});
    }
    if (method == 'DELETE' && path.startsWith('/categories/')) {
      final id = int.parse(path.split('/').last);
      categories.removeWhere((c) => c['id'] == id);
      return (200, {'success': true, 'message': 'Kategori dihapus.'});
    }

    if (method == 'GET' && path == '/products') {
      return (
        200,
        {
          'success': true,
          'data': products,
          'pagination': {
            'current_page': 1,
            'per_page': 10,
            'total': products.length,
            'last_page': 1,
          },
        },
      );
    }
    if (method == 'POST' && path == '/products') {
      final body = request.data as Map<String, dynamic>;
      final cat = categories.firstWhere((c) => c['id'] == body['category_id']);
      final created = {
        'id': 3,
        'category': {'id': cat['id'], 'name': cat['name'], 'slug': cat['slug']},
        'name': body['name'],
        'slug': body['slug'],
        'sku': body['sku'],
        'description': body['description'],
        'price': body['price'],
        'stock': body['stock'],
        'weight': body['weight'] ?? 0,
        'image': null,
        'image_url': null,
        'is_active': body['is_active'] ?? true,
      };
      products.add(created);
      return (201, {'success': true, 'data': created});
    }
    if (method == 'PUT' && path.startsWith('/products/')) {
      final id = int.parse(path.split('/').last);
      final body = request.data as Map<String, dynamic>;
      final index = products.indexWhere((p) => p['id'] == id);
      final cat = categories.firstWhere((c) => c['id'] == body['category_id']);
      products[index] = {
        ...products[index],
        'category': {'id': cat['id'], 'name': cat['name'], 'slug': cat['slug']},
        'name': body['name'],
        'slug': body['slug'],
        'sku': body['sku'],
        'description': body['description'],
        'price': body['price'],
        'stock': body['stock'],
        'weight': body['weight'] ?? 0,
        'is_active': body['is_active'],
      };
      return (200, {'success': true, 'data': products[index]});
    }
    if (method == 'DELETE' && path.startsWith('/products/')) {
      final id = int.parse(path.split('/').last);
      products.removeWhere((p) => p['id'] == id);
      return (200, {'success': true, 'message': 'Produk dihapus.'});
    }

    if (method == 'GET' && path == '/notifications') {
      final isReadParam = request.queryParameters['is_read'];
      final filtered = isReadParam == null
          ? notifications
          : notifications
                .where((n) => n['is_read'] == (isReadParam == 1))
                .toList();
      return (
        200,
        {
          'success': true,
          'data': filtered,
          'pagination': {
            'current_page': 1,
            'per_page': 10,
            'total': filtered.length,
            'last_page': 1,
          },
        },
      );
    }

    if (method == 'GET' && path == '/histories') {
      return (
        200,
        {
          'success': true,
          'data': histories,
          'pagination': {
            'current_page': 1,
            'per_page': 10,
            'total': histories.length,
            'last_page': 1,
          },
        },
      );
    }

    return (404, {'success': false, 'message': 'Not found'});
  }
}

Future<void> _pumpAdminApp(
  WidgetTester tester,
  _AdminFakeServer server, {
  FakeTokenStorage? storage,
}) async {
  await tester.pumpWidget(
    MyApp(
      tokenStorage: storage ?? FakeTokenStorage('99|admin'),
      dio: Dio()..httpClientAdapter = server.fake,
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tapNavTab(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    PackageInfo.setMockInitialValues(
      appName: 'BFF Store',
      packageName: 'project_mola',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );
  });

  testWidgets('login sebagai admin otomatis membuka Panel Admin dan bisa logout', (
    tester,
  ) async {
    final server = _AdminFakeServer();
    final storage = FakeTokenStorage();
    await _pumpAdminApp(tester, server, storage: storage);

    expect(find.text('Katalog Produk'), findsOneWidget);

    await _tapNavTab(tester, 'Profil');
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('login_email')),
      'admin@tokodemo.test',
    );
    await tester.enterText(
      find.byKey(const Key('login_password')),
      'password123',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('Panel Admin'), findsOneWidget);
    expect(storage.token, '99|admin');

    await _tapNavTab(tester, 'Profil');
    expect(find.byKey(const Key('profile_admin_badge')), findsOneWidget);
    expect(find.text('Administrator'), findsOneWidget);

    await tester.tap(find.byTooltip('Logout'));
    await tester.pumpAndSettle();

    expect(find.text('Katalog Produk'), findsOneWidget);
    expect(storage.token, isNull);
  });

  testWidgets('dashboard admin menampilkan ringkasan statistik dan stok menipis', (
    tester,
  ) async {
    final server = _AdminFakeServer();
    await _pumpAdminApp(tester, server);

    expect(find.text('Panel Admin'), findsOneWidget);
    expect(find.text('Halo, Admin'), findsOneWidget);
    expect(find.text('Total Produk'), findsOneWidget);
    expect(find.text('Total Kategori'), findsOneWidget);
    expect(find.text('Stok Menipis'), findsOneWidget);
    expect(find.text('Notifikasi Baru'), findsOneWidget);
    expect(find.text('Sisa 3'), findsOneWidget);
    expect(find.text('Produk Diperbarui'), findsOneWidget);
  });

  testWidgets('admin dapat menambah, mengubah, dan menghapus produk', (
    tester,
  ) async {
    final server = _AdminFakeServer();
    await _pumpAdminApp(tester, server);

    await _tapNavTab(tester, 'Produk');
    expect(find.text('Kelola Produk'), findsOneWidget);
    expect(find.text('Laptop Asus'), findsOneWidget);

    // Tambah produk baru.
    await tester.tap(find.text('Tambah Produk'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('admin_product_name')),
      'Mouse Wireless',
    );
    await tester.enterText(
      find.byKey(const Key('admin_product_sku')),
      'SKU-0003',
    );
    await tester.enterText(
      find.byKey(const Key('admin_product_price')),
      '250000',
    );
    await tester.enterText(find.byKey(const Key('admin_product_stock')), '20');
    final addButton = find.widgetWithText(FilledButton, 'Tambah Produk');
    await tester.ensureVisible(addButton);
    await tester.tap(addButton);
    await tester.pumpAndSettle();

    expect(find.text('Produk berhasil ditambahkan.'), findsOneWidget);
    expect(find.text('Mouse Wireless'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    // Edit produk pertama.
    await tester.tap(find.byTooltip('Edit produk').first);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('admin_product_name')),
      'Laptop Asus Pro',
    );
    final saveButton = find.widgetWithText(FilledButton, 'Simpan Perubahan');
    await tester.ensureVisible(saveButton);
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(find.text('Produk berhasil diperbarui.'), findsOneWidget);
    expect(find.text('Laptop Asus Pro'), findsOneWidget);

    // Hapus produk pertama.
    await tester.tap(find.byTooltip('Hapus produk').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();

    expect(find.text('Produk berhasil dihapus.'), findsOneWidget);
    expect(find.text('Laptop Asus Pro'), findsNothing);
  });

  testWidgets('admin dapat menambah, mengubah, dan menghapus kategori', (
    tester,
  ) async {
    final server = _AdminFakeServer();
    await _pumpAdminApp(tester, server);

    await _tapNavTab(tester, 'Kategori');
    expect(find.text('Kelola Kategori'), findsOneWidget);
    expect(find.text('Elektronik'), findsOneWidget);

    // Tambah kategori.
    await tester.tap(find.text('Tambah Kategori'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('admin_category_name')),
      'Dekorasi Rumah',
    );
    await tester.enterText(
      find.byKey(const Key('admin_category_slug')),
      'dekorasi',
    );
    final addButton = find.widgetWithText(FilledButton, 'Tambah Kategori');
    await tester.ensureVisible(addButton);
    await tester.tap(addButton);
    await tester.pumpAndSettle();

    expect(find.text('Kategori berhasil ditambahkan.'), findsOneWidget);
    expect(find.text('Dekorasi Rumah'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    // Edit kategori pertama.
    await tester.tap(find.byTooltip('Edit kategori').first);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('admin_category_name')),
      'Elektronik & Gadget',
    );
    final saveButton = find.widgetWithText(FilledButton, 'Simpan Perubahan');
    await tester.ensureVisible(saveButton);
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(find.text('Kategori berhasil diperbarui.'), findsOneWidget);
    expect(find.text('Elektronik & Gadget'), findsOneWidget);

    // Hapus kategori pertama.
    await tester.tap(find.byTooltip('Hapus kategori').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();

    expect(find.text('Kategori berhasil dihapus.'), findsOneWidget);
    expect(find.text('Elektronik & Gadget'), findsNothing);
  });

  testWidgets('admin dapat melihat notifikasi dengan filter dan riwayat aktivitas', (
    tester,
  ) async {
    final server = _AdminFakeServer();
    await _pumpAdminApp(tester, server);

    await _tapNavTab(tester, 'Aktivitas');
    expect(find.text('Notifikasi'), findsOneWidget);
    expect(find.text('Stok Menipis'), findsWidgets);
    expect(find.text('Pesanan Baru'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Belum dibaca'));
    await tester.pumpAndSettle();

    expect(find.text('Pesanan Baru'), findsNothing);
    expect(
      server.fake.requests.any(
        (r) => r.path == '/notifications' && r.queryParameters['is_read'] == 0,
      ),
      isTrue,
    );

    await tester.tap(find.text('Riwayat'));
    await tester.pumpAndSettle();

    expect(find.text('Admin memperbarui harga Laptop Asus.'), findsOneWidget);
  });
}
