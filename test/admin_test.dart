import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:project_mola/app.dart';
import 'package:project_mola/core/network/api_client.dart';
import 'package:project_mola/models/activity_history.dart';
import 'package:project_mola/models/category.dart';
import 'package:project_mola/models/product.dart';
import 'package:project_mola/repositories/admin_repository.dart';
import 'package:project_mola/repositories/catalog_repository.dart';
import 'package:project_mola/services/admin_service.dart';
import 'package:project_mola/services/catalog_service.dart';
import 'package:project_mola/viewmodels/admin_activity_view_model.dart';
import 'package:project_mola/views/admin/admin_product_form_view.dart';
import 'package:project_mola/views/admin/admin_products_view.dart';
import 'package:provider/provider.dart';

import 'helpers/fakes.dart';

class _AdminFakeServer {
  _AdminFakeServer({this.pageSize});

  final int? pageSize;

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
      final page = _toInt(request.queryParameters['page'] ?? 1);
      final (pageItems, pagination) = _paginate(categories, page);
      return (
        200,
        {
          'success': true,
          'data': pageItems,
          'pagination': pagination,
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
      final page = _toInt(request.queryParameters['page'] ?? 1);
      final (pageItems, pagination) = _paginate(products, page);
      return (
        200,
        {
          'success': true,
          'data': pageItems,
          'pagination': pagination,
        },
      );
    }
    if (method == 'POST' && path == '/products') {
      final body = _extractProductBody(request.data);
      final hasImage = _hasImageFile(request.data);
      final categoryId = _toInt(body['category_id']);
      final cat = categories.firstWhere((c) => c['id'] == categoryId);
      final created = {
        'id': 3,
        'category': {'id': cat['id'], 'name': cat['name'], 'slug': cat['slug']},
        'name': body['name'],
        'slug': body['slug'],
        'sku': body['sku'],
        'description': body['description'],
        'price': body['price'],
        'stock': _toInt(body['stock']),
        'weight': body['weight'] ?? 0,
        'image': hasImage ? 'products/uploaded.png' : null,
        'image_url': null,
        'is_active': _toBool(body['is_active'], fallback: true),
      };
      products.add(created);
      return (201, {'success': true, 'data': created});
    }
    if ((method == 'PUT' || method == 'POST') &&
        path.startsWith('/products/')) {
      final id = int.parse(path.split('/').last);
      final body = _extractProductBody(request.data);
      final hasImage = _hasImageFile(request.data);
      final index = products.indexWhere((p) => p['id'] == id);
      final categoryId = _toInt(body['category_id']);
      final cat = categories.firstWhere((c) => c['id'] == categoryId);
      products[index] = {
        ...products[index],
        'category': {'id': cat['id'], 'name': cat['name'], 'slug': cat['slug']},
        'name': body['name'],
        'slug': body['slug'],
        'sku': body['sku'],
        'description': body['description'],
        'price': body['price'],
        'stock': _toInt(body['stock']),
        'weight': body['weight'] ?? 0,
        if (hasImage) 'image': 'products/updated.png',
        'is_active': _toBool(body['is_active'], fallback: true),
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
      final page = _toInt(request.queryParameters['page'] ?? 1);
      final filtered = isReadParam == null
          ? notifications
          : notifications
                .where((n) => n['is_read'] == (isReadParam == 1))
                .toList();
      final (pageItems, pagination) = _paginate(filtered, page);
      return (
        200,
        {
          'success': true,
          'data': pageItems,
          'pagination': pagination,
        },
      );
    }

    if (method == 'GET' && path == '/histories') {
      final page = _toInt(request.queryParameters['page'] ?? 1);
      final (pageItems, pagination) = _paginate(histories, page);
      return (
        200,
        {
          'success': true,
          'data': pageItems,
          'pagination': pagination,
        },
      );
    }

    return (404, {'success': false, 'message': 'Not found'});
  }

  (List<Map<String, dynamic>>, Map<String, int>) _paginate(
    List<Map<String, dynamic>> all,
    int page,
  ) {
    final perPage = pageSize ?? (all.isEmpty ? 10 : all.length);
    final total = all.length;
    final lastPage = total == 0 ? 1 : ((total - 1) ~/ perPage) + 1;
    final start = (page - 1) * perPage;
    final items = start >= total
        ? <Map<String, dynamic>>[]
        : all.sublist(start, (start + perPage).clamp(0, total));
    return (
      items,
      {
        'current_page': page,
        'per_page': perPage,
        'total': total,
        'last_page': lastPage,
      },
    );
  }

  Map<String, dynamic> _extractProductBody(Object? data) {
    if (data is FormData) {
      return {for (final entry in data.fields) entry.key: entry.value};
    }
    return data as Map<String, dynamic>;
  }

  bool _hasImageFile(Object? data) =>
      data is FormData && data.files.any((file) => file.key == 'image');

  int _toInt(Object? value) {
    if (value is num) return value.toInt();
    return int.parse('$value');
  }

  bool _toBool(Object? value, {required bool fallback}) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) return value == '1' || value.toLowerCase() == 'true';
    return fallback;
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

    final logoutButton = find.byKey(const Key('profile_logout_button'));
    await tester.scrollUntilVisible(
      logoutButton,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(logoutButton);
    await tester.pumpAndSettle();
    expect(find.text('Keluar dari akun?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Keluar'));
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
    expect(find.textContaining('Admin Mola'), findsOneWidget);
    // Tombol Aksi Cepat duplikat sudah dihapus.
    expect(find.widgetWithText(OutlinedButton, 'Produk'), findsNothing);
    expect(find.widgetWithText(OutlinedButton, 'Kategori'), findsNothing);
    expect(find.widgetWithText(OutlinedButton, 'Aktivitas'), findsNothing);
    // Badge notifikasi belum dibaca di NavigationBar tampil (1).
    expect(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );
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

  group('foto produk admin', () {
    late Uint8List validPng;

    setUp(() {
      validPng = Uint8List.fromList(
        img.encodePng(img.Image(width: 4, height: 4)),
      );
    });

    Future<void> openAdminProductsWithPicker(
      WidgetTester tester,
      _AdminFakeServer server,
      ProductImagePicker pickImage,
    ) async {
      final storage = FakeTokenStorage('99|admin');
      final api = ApiClient(
        tokenStorage: storage,
        dio: Dio()..httpClientAdapter = server.fake,
      );
      final catalogRepo = CatalogRepository(CatalogService(api));
      final adminRepo = AdminRepository(
        service: AdminService(api),
        catalogRepository: catalogRepo,
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: adminRepo),
            Provider.value(value: catalogRepo),
          ],
          child: MaterialApp(
            home: AdminProductsView(pickProductImage: pickImage),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('upload foto saat tambah produk mengirim FormData dengan image', (
      tester,
    ) async {
      final server = _AdminFakeServer();
      await openAdminProductsWithPicker(tester, server, (_) async => validPng);

      await tester.tap(find.text('Tambah Produk'));
      await tester.pumpAndSettle();

      expect(find.text('Upload Foto'), findsOneWidget);
      await tester.tap(find.byKey(const Key('admin_product_pick_image')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pilih dari galeri'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('admin_product_image_preview')), findsOneWidget);
      expect(find.text('Foto baru'), findsOneWidget);
      expect(find.text('Ganti Foto'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('admin_product_name')),
        'Keyboard Mekanik',
      );
      await tester.enterText(
        find.byKey(const Key('admin_product_sku')),
        'SKU-0009',
      );
      await tester.enterText(
        find.byKey(const Key('admin_product_price')),
        '450000',
      );
      await tester.enterText(find.byKey(const Key('admin_product_stock')), '8');

      final addButton = find.widgetWithText(FilledButton, 'Tambah Produk');
      await tester.ensureVisible(addButton);
      await tester.tap(addButton);
      await tester.pumpAndSettle();

      final request = server.fake.requests.singleWhere(
        (r) => r.method == 'POST' && r.path == '/products',
      );
      final form = request.data as FormData;
      final filePart = form.files.single;
      expect(filePart.key, 'image');
      expect(filePart.value.filename, 'product.png');
      expect(filePart.value.contentType.toString(), 'image/png');
      expect(find.text('Produk berhasil ditambahkan.'), findsOneWidget);
    });

    testWidgets('ganti foto saat edit produk mengirim POST FormData dengan _method PUT', (
      tester,
    ) async {
      final server = _AdminFakeServer();
      await openAdminProductsWithPicker(tester, server, (_) async => validPng);

      await tester.tap(find.byTooltip('Edit produk').first);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('admin_product_pick_image')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pilih dari galeri'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('admin_product_image_preview')), findsOneWidget);

      final saveButton = find.widgetWithText(FilledButton, 'Simpan Perubahan');
      await tester.ensureVisible(saveButton);
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      final request = server.fake.requests.singleWhere(
        (r) => r.method == 'POST' && r.path == '/products/1',
      );
      final form = request.data as FormData;
      expect(
        form.fields.any((f) => f.key == '_method' && f.value == 'PUT'),
        isTrue,
      );
      expect(form.files.single.key, 'image');
      expect(find.text('Produk berhasil diperbarui.'), findsOneWidget);
    });

    testWidgets('format foto tidak valid ditolak sebelum pratinjau tampil', (
      tester,
    ) async {
      final server = _AdminFakeServer();
      final invalidGif = Uint8List.fromList('GIF89a'.codeUnits);
      await openAdminProductsWithPicker(tester, server, (_) async => invalidGif);

      await tester.tap(find.text('Tambah Produk'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('admin_product_pick_image')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pilih dari galeri'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('admin_product_image_preview')), findsNothing);
      expect(
        find.text('Format foto harus JPG, PNG, atau WEBP.'),
        findsOneWidget,
      );
    });
  });

  testWidgets('tambah kategori otomatis menyinkronkan dashboard admin', (
    tester,
  ) async {
    final server = _AdminFakeServer();
    await _pumpAdminApp(tester, server);

    expect(find.text('Panel Admin'), findsOneWidget);
    expect(find.text('2'), findsWidgets);

    await _tapNavTab(tester, 'Kategori');
    await tester.tap(find.text('Tambah Kategori'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('admin_category_name')),
      'Olahraga',
    );
    final addButton = find.widgetWithText(FilledButton, 'Tambah Kategori');
    await tester.ensureVisible(addButton);
    await tester.tap(addButton);
    await tester.pumpAndSettle();

    await _tapNavTab(tester, 'Dashboard');
    expect(find.text('3'), findsWidgets);
  });

  testWidgets('dashboard admin mendeteksi stok menipis dari halaman berikutnya', (
    tester,
  ) async {
    final server = _AdminFakeServer(pageSize: 1)
      ..products.clear()
      ..products.addAll([
        {
          'id': 1,
          'category': {'id': 1, 'name': 'Elektronik', 'slug': 'elektronik'},
          'name': 'Monitor Aman',
          'slug': 'monitor-aman',
          'sku': 'SKU-0001',
          'price': '2000000.00',
          'stock': 20,
          'weight': '1000.00',
          'is_active': true,
        },
        {
          'id': 2,
          'category': {'id': 1, 'name': 'Elektronik', 'slug': 'elektronik'},
          'name': 'Mouse Hampir Habis',
          'slug': 'mouse-hampir-habis',
          'sku': 'SKU-0002',
          'price': '150000.00',
          'stock': 2,
          'weight': '100.00',
          'is_active': true,
        },
      ]);
    await _pumpAdminApp(tester, server);

    expect(find.text('Mouse Hampir Habis'), findsOneWidget);
  });

  testWidgets('form edit produk tetap aman jika kategori produk tidak di daftar', (
    tester,
  ) async {
    final server = _AdminFakeServer();
    final storage = FakeTokenStorage('99|admin');
    final api = ApiClient(
      tokenStorage: storage,
      dio: Dio()..httpClientAdapter = server.fake,
    );
    final catalogRepo = CatalogRepository(CatalogService(api));
    final adminRepo = AdminRepository(
      service: AdminService(api),
      catalogRepository: catalogRepo,
    );

    const missingCategory = Category(
      id: 99,
      name: 'Kategori Arsip',
      slug: 'kategori-arsip',
    );
    const product = Product(
      id: 10,
      name: 'Produk Arsip',
      slug: 'produk-arsip',
      sku: 'SKU-0010',
      price: 50000,
      stock: 5,
      category: missingCategory,
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: adminRepo),
          Provider.value(value: catalogRepo),
        ],
        child: const MaterialApp(
          home: AdminProductFormView(
            product: product,
            categories: [
              Category(id: 1, name: 'Elektronik', slug: 'elektronik'),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Kategori Arsip'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('aktivitas admin mendukung pagination notifikasi dan riwayat', (
    tester,
  ) async {
    final server = _AdminFakeServer(pageSize: 1)
      ..histories.add({
        'id': 2,
        'title': 'Riwayat Halaman 2',
        'description': 'Aktivitas halaman kedua.',
        'user_name': 'Admin Mola',
        'category': 'Kategori',
        'created_at': '2026-12-08T11:00:00Z',
      });
    await _pumpAdminApp(tester, server);

    await _tapNavTab(tester, 'Aktivitas');
    expect(find.text('Stok Menipis'), findsWidgets);
    expect(find.text('Pesanan Baru'), findsNothing);

    await tester.tap(find.byKey(const Key('notifications_load_more')));
    await tester.pumpAndSettle();
    expect(find.text('Pesanan Baru'), findsOneWidget);

    await tester.tap(find.text('Riwayat'));
    await tester.pumpAndSettle();
    expect(find.text('Admin memperbarui harga Laptop Asus.'), findsOneWidget);
    expect(find.text('Riwayat Halaman 2'), findsNothing);

    await tester.tap(find.byKey(const Key('histories_load_more')));
    await tester.pumpAndSettle();
    expect(find.text('Riwayat Halaman 2'), findsOneWidget);
  });

  testWidgets('dashboard admin mengecualikan produk nonaktif dari stok menipis dan menampilkan jumlah habis', (
    tester,
  ) async {
    final server = _AdminFakeServer()
      ..products.addAll([
        {
          'id': 3,
          'category': {'id': 1, 'name': 'Elektronik', 'slug': 'elektronik'},
          'name': 'Produk Arsip Habis',
          'slug': 'produk-arsip-habis',
          'sku': 'SKU-0003',
          'price': '100000.00',
          'stock': 0,
          'weight': '200.00',
          'is_active': false,
        },
        {
          'id': 4,
          'category': {'id': 1, 'name': 'Elektronik', 'slug': 'elektronik'},
          'name': 'Keyboard Habis',
          'slug': 'keyboard-habis',
          'sku': 'SKU-0004',
          'price': '350000.00',
          'stock': 0,
          'weight': '500.00',
          'is_active': true,
        },
      ]);
    await _pumpAdminApp(tester, server);

    expect(find.text('Keyboard Habis'), findsOneWidget);
    expect(find.text('1 habis'), findsOneWidget);
    expect(find.text('Produk Arsip Habis'), findsNothing);
  });

  testWidgets('mengetuk item stok menipis di dashboard membuka edit produk', (
    tester,
  ) async {
    final server = _AdminFakeServer();
    await _pumpAdminApp(tester, server);

    final lowStockRow = find.byKey(const Key('dashboard_low_stock_1'));
    await tester.scrollUntilVisible(
      lowStockRow,
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(lowStockRow);
    await tester.pumpAndSettle();

    expect(find.text('Edit Produk'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('admin_product_stock')), '20');
    final saveButton = find.widgetWithText(FilledButton, 'Simpan Perubahan');
    await tester.ensureVisible(saveButton);
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(find.text('Produk berhasil diperbarui.'), findsOneWidget);
    expect(find.text('Semua stok produk masih aman.'), findsOneWidget);
  });

  testWidgets('error parsial notifikasi dan riwayat di dashboard tidak menghapus data utama', (
    tester,
  ) async {
    final baseServer = _AdminFakeServer();
    final server = FakeServer((request) {
      if (request.path == '/notifications') {
        return (500, {'message': 'Server notifikasi bermasalah.'});
      }
      if (request.path == '/histories') {
        return (500, {'message': 'Riwayat sedang gangguan.'});
      }
      return baseServer.fake.handle(request);
    });

    await tester.pumpWidget(
      MyApp(
        tokenStorage: FakeTokenStorage('99|admin'),
        dio: Dio()..httpClientAdapter = server,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Total Produk'), findsOneWidget);
    expect(find.text('Total Kategori'), findsOneWidget);
    expect(find.text('Gagal memuat'), findsOneWidget);
    expect(find.text('Server sedang bermasalah. Coba lagi nanti.'), findsOneWidget);
    expect(find.text('Belum ada riwayat aktivitas.'), findsNothing);
  });

  testWidgets('tambah kategori hanya menyegarkan kategori di dashboard tanpa fetch ulang produk', (
    tester,
  ) async {
    final server = _AdminFakeServer();
    await _pumpAdminApp(tester, server);

    final initialProductFetches = server.fake.requests
        .where((r) => r.method == 'GET' && r.path == '/products')
        .length;

    await _tapNavTab(tester, 'Kategori');
    await tester.tap(find.text('Tambah Kategori'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('admin_category_name')),
      'Hobi',
    );
    final addButton = find.widgetWithText(FilledButton, 'Tambah Kategori');
    await tester.ensureVisible(addButton);
    await tester.tap(addButton);
    await tester.pumpAndSettle();

    final afterCategoryAddProductFetches = server.fake.requests
        .where((r) => r.method == 'GET' && r.path == '/products')
        .length;
    expect(afterCategoryAddProductFetches, initialProductFetches);
  });

  test(
    'AdminActivityViewModel mengabaikan respons lama notifikasi dan riwayat serta deduplikasi id non-kosong',
    () async {
      final firstNotifCompleter = Completer<void>();
      final firstHistoryCompleter = Completer<void>();
      final adapter = _ActivityRaceAdapter(
        firstNotifCompleter: firstNotifCompleter,
        firstHistoryCompleter: firstHistoryCompleter,
      );
      final storage = FakeTokenStorage('99|admin');
      final api = ApiClient(
        tokenStorage: storage,
        dio: Dio()..httpClientAdapter = adapter,
      );
      final adminRepo = AdminRepository(
        service: AdminService(api),
        catalogRepository: CatalogRepository(CatalogService(api)),
      );
      final viewModel = AdminActivityViewModel(adminRepo);
      addTearDown(viewModel.dispose);

      // 1. Race condition filter notifikasi: filter lama selesai belakangan -> diabaikan.
      final oldFilterFuture = viewModel.setNotificationFilter(false);
      final newFilterFuture = viewModel.setNotificationFilter(true);
      await newFilterFuture;
      expect(viewModel.notifications.map((n) => n.id), ['20', '']);

      firstNotifCompleter.complete();
      await oldFilterFuture;
      expect(viewModel.notifications.map((n) => n.id), ['20', '']);

      // 2. Race condition loadHistories: request lama selesai belakangan -> diabaikan.
      final oldHistoryFuture = viewModel.loadHistories();
      final newHistoryFuture = viewModel.loadHistories();
      await newHistoryFuture;
      expect(viewModel.histories.map((h) => h.id), ['h2', '']);

      firstHistoryCompleter.complete();
      await oldHistoryFuture;
      expect(viewModel.histories.map((h) => h.id), ['h2', '']);

      // 3. Deduplikasi loadMore: id non-kosong duplikat dilewati, id kosong dipertahankan.
      await viewModel.loadMoreNotifications();
      expect(viewModel.notifications.map((n) => n.id), ['20', '', '21', '']);

      await viewModel.loadMoreHistories();
      expect(viewModel.histories.map((h) => h.id), ['h2', '', 'h3', '']);
    },
  );

  testWidgets(
    'aktivitas admin menampilkan chip kontras, tipe notifikasi, jam, RefreshIndicator saat kosong, dan auto-sync CRUD',
    (tester) async {
      final server = _AdminFakeServer();
      await _pumpAdminApp(tester, server);

      // Buka tab Aktivitas dan cek UI Notifikasi.
      await _tapNavTab(tester, 'Aktivitas');
      final selectedChip = tester.widget<ChoiceChip>(
        find.widgetWithText(ChoiceChip, 'Semua'),
      );
      expect(selectedChip.labelStyle?.color, Colors.white);
      expect(find.text('Stok'), findsOneWidget);
      expect(find.text('Pesanan'), findsOneWidget);
      expect(find.textContaining(':'), findsWidgets);

      // EmptyState saat filter kosong tetap bisa pull-to-refresh.
      server.notifications.removeWhere((n) => n['is_read'] == false);
      await tester.tap(find.widgetWithText(ChoiceChip, 'Belum dibaca'));
      await tester.pumpAndSettle();
      expect(find.text('Tidak ada notifikasi'), findsOneWidget);
      expect(find.byType(RefreshIndicator), findsOneWidget);

      // Kembali ke tab Riwayat.
      await tester.tap(find.widgetWithText(ChoiceChip, 'Semua'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Riwayat'));
      await tester.pumpAndSettle();
      expect(find.text('Admin memperbarui harga Laptop Asus.'), findsOneWidget);

      // Tambah kategori di tab Kategori dan tambahkan log baru di server tiruan.
      server.histories.insert(0, {
        'id': 9,
        'title': 'Kategori Dibuat',
        'description': 'Admin menambahkan kategori Musik.',
        'user_name': 'Admin Mola',
        'category': 'Kategori',
        'created_at': '2026-12-10T08:15:00Z',
      });
      await _tapNavTab(tester, 'Kategori');
      await tester.tap(find.text('Tambah Kategori'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('admin_category_name')),
        'Musik',
      );
      final addButton = find.widgetWithText(FilledButton, 'Tambah Kategori');
      await tester.ensureVisible(addButton);
      await tester.tap(addButton);
      await tester.pumpAndSettle();

      // Kembali ke tab Aktivitas -> Riwayat sudah otomatis tersinkron tanpa refresh manual.
      await _tapNavTab(tester, 'Aktivitas');
      await tester.tap(find.text('Riwayat'));
      await tester.pumpAndSettle();
      expect(find.text('Admin menambahkan kategori Musik.'), findsOneWidget);
    },
  );

  testWidgets(
    'aktivitas admin menampilkan error saat ganti filter gagal dan banner saat refresh gagal',
    (tester) async {
      var failNotifications = false;
      final baseServer = _AdminFakeServer();
      final server = FakeServer((request) {
        if (failNotifications && request.path == '/notifications') {
          return (500, {'message': 'Gagal memuat notifikasi.'});
        }
        return baseServer.fake.handle(request);
      });

      await tester.pumpWidget(
        MyApp(
          tokenStorage: FakeTokenStorage('99|admin'),
          dio: Dio()..httpClientAdapter = server,
        ),
      );
      await tester.pumpAndSettle();

      await _tapNavTab(tester, 'Aktivitas');
      expect(find.text('Stok Menipis'), findsWidgets);

      // Pull-to-refresh gagal pada daftar yang sudah terisi: tampilkan MessageBanner + Coba lagi, item lama tetap ada.
      failNotifications = true;
      await tester.fling(
        find.text('Stok Menipis').last,
        const Offset(0, 300),
        1000,
      );
      await tester.pumpAndSettle();
      expect(find.text('Server sedang bermasalah. Coba lagi nanti.'), findsOneWidget);
      expect(find.text('Coba lagi'), findsOneWidget);
      expect(find.text('Pesanan Baru'), findsOneWidget);

      // Ganti filter saat gagal: daftar lama tidak boleh tampil sebagai hasil filter baru.
      await tester.tap(find.widgetWithText(ChoiceChip, 'Belum dibaca'));
      await tester.pumpAndSettle();
      expect(find.text('Gagal memuat notifikasi'), findsOneWidget);
      expect(find.text('Pesanan Baru'), findsNothing);
    },
  );

  test(
    'ActivityHistory.fromJson mem-parsing field activity dari BE Mola Store menjadi judul terbaca',
    () {
      final cart = ActivityHistory.fromJson({
        'id': 19,
        'activity': 'cart_item_added',
        'description': 'Menambahkan produk ke keranjang.',
        'metadata': {'source': 'seeder', 'sequence': 1},
        'receipt': null,
        'created_at': '2026-11-22T22:11:39.000000Z',
      });
      expect(cart.activity, 'cart_item_added');
      expect(cart.title, 'Produk Ditambahkan ke Keranjang');
      expect(cart.description, 'Menambahkan produk ke keranjang.');

      final profile = ActivityHistory.fromJson({
        'id': 20,
        'activity': 'profile_updated',
        'description': 'Memperbarui informasi profil.',
      });
      expect(profile.title, 'Profil Diperbarui');

      final checkout = ActivityHistory.fromJson({
        'id': 21,
        'activity': 'checkout_completed',
        'description': 'Menyelesaikan proses checkout.',
      });
      expect(checkout.title, 'Checkout Selesai');

      final custom = ActivityHistory.fromJson({
        'id': 22,
        'activity': 'voucher_redeemed',
        'description': 'Menukarkan voucher.',
      });
      expect(custom.title, 'Voucher Redeemed');
    },
  );

  testWidgets(
    'tamu tidak melihat tab Aktivitas, sedangkan pelanggan yang login melihat notifikasi, badge unread_count, dan riwayat',
    (tester) async {
      final customerUser = {
        'id': 10,
        'name': 'Fitri Handayani',
        'email': 'fitri@example.test',
        'phone': '081200000007',
        'role': 'customer',
      };
      final server = FakeServer((request) {
        if (request.method == 'POST' && request.path == '/login') {
          return (
            200,
            {
              'success': true,
              'data': {
                'user': customerUser,
                'token': '10|customer',
                'token_type': 'Bearer',
              },
            },
          );
        }
        if (request.path == '/profile') {
          return (
            200,
            {
              'success': true,
              'data': {'user': customerUser},
            },
          );
        }
        if (request.path == '/categories') {
          return (
            200,
            {
              'success': true,
              'data': <Object>[],
              'pagination': {
                'current_page': 1,
                'per_page': 10,
                'total': 0,
                'last_page': 1,
              },
            },
          );
        }
        if (request.path == '/products') {
          return (
            200,
            {
              'success': true,
              'data': <Object>[],
              'pagination': {
                'current_page': 1,
                'per_page': 10,
                'total': 0,
                'last_page': 1,
              },
            },
          );
        }
        if (request.path == '/cart') {
          return (
            200,
            {
              'success': true,
              'data': {
                'id': 1,
                'status': 'active',
                'total_items': 0,
                'total_price': 0,
                'items': <Object>[],
              },
            },
          );
        }
        if (request.path == '/notifications') {
          return (
            200,
            {
              'success': true,
              'message': 'Daftar notifikasi berhasil diambil.',
              'unread_count': 1,
              'data': [
                {
                  'id': 19,
                  'title': 'Selamat datang!',
                  'message': 'Terima kasih telah bergabung di Toko Demo.',
                  'type': 'general',
                  'is_read': true,
                  'created_at': '2026-11-23T16:11:39.000000Z',
                },
                {
                  'id': 20,
                  'title': 'Promo spesial untuk Anda',
                  'message': 'Dapatkan penawaran menarik untuk produk pilihan.',
                  'type': 'promotion',
                  'is_read': false,
                  'created_at': '2026-11-22T16:11:39.000000Z',
                },
              ],
              'pagination': {
                'current_page': 1,
                'per_page': 10,
                'total': 2,
                'last_page': 1,
              },
            },
          );
        }
        if (request.path == '/histories') {
          return (
            200,
            {
              'success': true,
              'message': 'Riwayat aktivitas berhasil diambil.',
              'data': [
                {
                  'id': 19,
                  'activity': 'cart_item_added',
                  'description': 'Menambahkan produk ke keranjang.',
                  'metadata': {'source': 'seeder', 'sequence': 1},
                  'receipt': null,
                  'created_at': '2026-11-22T22:11:39.000000Z',
                },
                {
                  'id': 20,
                  'activity': 'checkout_completed',
                  'description': 'Menyelesaikan proses checkout.',
                  'metadata': {'source': 'seeder', 'sequence': 3},
                  'receipt': null,
                  'created_at': '2026-11-22T20:11:39.000000Z',
                },
              ],
              'pagination': {
                'current_page': 1,
                'per_page': 10,
                'total': 2,
                'last_page': 1,
              },
            },
          );
        }
        return (404, {'success': false, 'message': 'Not found'});
      });

      // 1. Tamu tidak melihat menu Aktivitas dan tidak memanggil API notifikasi/riwayat.
      await tester.pumpWidget(
        MyApp(
          tokenStorage: FakeTokenStorage(),
          dio: Dio()..httpClientAdapter = server,
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Aktivitas'),
        ),
        findsNothing,
      );
      expect(
        server.requests.where(
          (r) => r.path == '/notifications' || r.path == '/histories',
        ),
        isEmpty,
      );

      // 2. Customer login dari tab Profil -> menu Aktivitas muncul dengan badge unread_count, notifikasi, dan riwayat.
      await _tapNavTab(tester, 'Profil');
      await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('login_email')),
        'fitri@example.test',
      );
      await tester.enterText(
        find.byKey(const Key('login_password')),
        'password123',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Aktivitas'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );

      await _tapNavTab(tester, 'Aktivitas');
      expect(find.text('Selamat datang!'), findsOneWidget);
      expect(find.text('Promo spesial untuk Anda'), findsOneWidget);
      expect(find.text('Umum'), findsOneWidget);
      expect(find.text('Promo'), findsOneWidget);

      await tester.tap(find.text('Riwayat'));
      await tester.pumpAndSettle();
      expect(find.text('Produk Ditambahkan ke Keranjang'), findsOneWidget);
      expect(find.text('Checkout Selesai'), findsOneWidget);
    },
  );
}

class _ActivityRaceAdapter implements HttpClientAdapter {
  _ActivityRaceAdapter({
    required this.firstNotifCompleter,
    required this.firstHistoryCompleter,
  });

  final Completer<void> firstNotifCompleter;
  final Completer<void> firstHistoryCompleter;
  var _notifCall = 0;
  var _historyCall = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    await requestStream?.drain<void>();
    if (options.path == '/notifications') {
      final page = options.queryParameters['page'] ?? 1;
      if (page == 2) {
        return _json({
          'success': true,
          'data': [
            {'id': 20, 'title': 'Dup', 'message': 'dup', 'is_read': true},
            {'id': 21, 'title': 'Baru', 'message': 'baru', 'is_read': true},
            {'id': '', 'title': 'Kosong 2', 'message': 'k2', 'is_read': true},
          ],
          'pagination': {
            'current_page': 2,
            'per_page': 2,
            'total': 5,
            'last_page': 2,
          },
        });
      }
      final call = ++_notifCall;
      if (call == 1) {
        await firstNotifCompleter.future;
        return _json({
          'success': true,
          'data': [
            {'id': 10, 'title': 'Lama', 'message': 'lama', 'is_read': false},
          ],
          'pagination': {
            'current_page': 1,
            'per_page': 2,
            'total': 1,
            'last_page': 1,
          },
        });
      }
      return _json({
        'success': true,
        'data': [
          {'id': 20, 'title': 'Baru P1', 'message': 'p1', 'is_read': true},
          {'id': '', 'title': 'Kosong 1', 'message': 'k1', 'is_read': true},
        ],
        'pagination': {
          'current_page': 1,
          'per_page': 2,
          'total': 5,
          'last_page': 2,
        },
      });
    }

    if (options.path == '/histories') {
      final page = options.queryParameters['page'] ?? 1;
      if (page == 2) {
        return _json({
          'success': true,
          'data': [
            {'id': 'h2', 'title': 'Dup H', 'description': 'dup'},
            {'id': 'h3', 'title': 'Baru H', 'description': 'baru'},
            {'id': '', 'title': 'Kosong H2', 'description': 'kh2'},
          ],
          'pagination': {
            'current_page': 2,
            'per_page': 2,
            'total': 5,
            'last_page': 2,
          },
        });
      }
      final call = ++_historyCall;
      if (call == 1) {
        await firstHistoryCompleter.future;
        return _json({
          'success': true,
          'data': [
            {'id': 'h1', 'title': 'Lama H', 'description': 'lama'},
          ],
          'pagination': {
            'current_page': 1,
            'per_page': 2,
            'total': 1,
            'last_page': 1,
          },
        });
      }
      return _json({
        'success': true,
        'data': [
          {'id': 'h2', 'title': 'Baru H1', 'description': 'h1'},
          {'id': '', 'title': 'Kosong H1', 'description': 'kh1'},
        ],
        'pagination': {
          'current_page': 1,
          'per_page': 2,
          'total': 5,
          'last_page': 2,
        },
      });
    }

    return _json({'success': true, 'data': <Object>[]});
  }

  ResponseBody _json(Map<String, dynamic> body) => ResponseBody.fromString(
    jsonEncode(body),
    200,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );

  @override
  void close({bool force = false}) {}
}
