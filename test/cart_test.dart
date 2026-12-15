// Tes fitur keranjang belanja: parsing model, tambah produk, ubah kuantitas,
// hapus satu item, kosongkan keranjang, serta guard race condition & UI.
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:project_mola/app.dart';
import 'package:project_mola/core/network/api_client.dart';
import 'package:project_mola/models/cart.dart';
import 'package:project_mola/repositories/auth_repository.dart';
import 'package:project_mola/repositories/cart_repository.dart';
import 'package:project_mola/services/auth_service.dart';
import 'package:project_mola/services/cart_service.dart';

import 'helpers/fakes.dart';

const _user = {'id': 14, 'name': 'Budi Santoso', 'email': 'budi@example.com'};

const _product = {
  'id': 1,
  'category': {'id': 1, 'name': 'Elektronik', 'slug': 'elektronik'},
  'name': 'Samsung Galaxy A55',
  'slug': 'samsung-galaxy-a55',
  'sku': 'HP-SAM-A55-001',
  'description': 'Smartphone layar AMOLED.',
  'price': '5499000.00',
  'stock': 10,
  'weight': '213.00',
  'image': null,
  'image_url': null,
  'is_active': true,
};

class _CartServer {
  _CartServer({List<Map<String, dynamic>>? initialItems})
    : items = [
        if (initialItems != null)
          for (final item in initialItems) Map<String, dynamic>.from(item),
      ];

  final List<Map<String, dynamic>> items;
  int _nextItemId = 11;

  late final FakeServer fake = FakeServer(_handle);

  Map<String, dynamic> get _cartData {
    var totalItems = 0;
    var totalPrice = 0;
    for (final item in items) {
      totalItems += item['quantity'] as int;
      totalPrice += item['subtotal'] as int;
    }
    return {
      'id': 7,
      'status': 'active',
      'total_items': totalItems,
      'total_price': totalPrice,
      'items': [for (final item in items) Map<String, dynamic>.from(item)],
    };
  }

  FakeReply _handle(RequestOptions request) {
    if (request.path == '/profile') {
      return (
        200,
        {
          'success': true,
          'data': {'user': _user},
        },
      );
    }
    if (request.path == '/categories') {
      return (
        200,
        {
          'success': true,
          'data': [
            {
              'id': 1,
              'name': 'Elektronik',
              'slug': 'elektronik',
              'is_active': true,
            },
          ],
          'pagination': {
            'current_page': 1,
            'per_page': 10,
            'total': 1,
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
          'data': [_product],
          'pagination': {
            'current_page': 1,
            'per_page': 10,
            'total': 1,
            'last_page': 1,
          },
        },
      );
    }
    if (request.path == '/products/1') {
      return (200, {'success': true, 'data': _product});
    }
    if (request.method == 'GET' && request.path == '/cart') {
      return (
        200,
        {
          'success': true,
          'message': 'Keranjang berhasil diambil.',
          'data': _cartData,
        },
      );
    }
    if (request.method == 'POST' && request.path == '/cart/items') {
      final data = request.data as Map<String, dynamic>;
      final productId = (data['product_id'] as num).toInt();
      final quantity = (data['quantity'] as num).toInt();
      final existingIndex = items.indexWhere(
        (item) => (item['product'] as Map<String, dynamic>)['id'] == productId,
      );
      if (existingIndex >= 0) {
        final newQty = (items[existingIndex]['quantity'] as int) + quantity;
        items[existingIndex]['quantity'] = newQty;
        items[existingIndex]['subtotal'] = 5499000 * newQty;
      } else {
        items.add({
          'id': _nextItemId++,
          'product': {
            'id': productId,
            'name': 'Samsung Galaxy A55',
            'sku': 'HP-SAM-A55-001',
            'image_url': null,
            'is_active': true,
          },
          'quantity': quantity,
          'price': '5499000.00',
          'subtotal': 5499000 * quantity,
        });
      }
      return (
        200,
        {
          'success': true,
          'message': 'Produk ditambahkan ke keranjang.',
          'data': _cartData,
        },
      );
    }
    if (request.method == 'PUT' && request.path.startsWith('/cart/items/')) {
      final itemId = int.parse(request.path.split('/').last);
      final quantity = ((request.data as Map<String, dynamic>)['quantity'] as num)
          .toInt();
      final item = items.firstWhere((e) => e['id'] == itemId);
      item['quantity'] = quantity;
      item['subtotal'] = 5499000 * quantity;
      return (
        200,
        {
          'success': true,
          'message': 'Kuantitas diperbarui.',
          'data': _cartData,
        },
      );
    }
    if (request.method == 'DELETE' && request.path.startsWith('/cart/items/')) {
      final itemId = int.parse(request.path.split('/').last);
      items.removeWhere((e) => e['id'] == itemId);
      return (
        200,
        {
          'success': true,
          'message': 'Item dihapus dari keranjang.',
          'data': _cartData,
        },
      );
    }
    if (request.method == 'DELETE' && request.path == '/cart') {
      items.clear();
      return (
        200,
        {
          'success': true,
          'message': 'Keranjang berhasil dikosongkan.',
          'data': _cartData,
        },
      );
    }
    return (404, {'success': false, 'message': 'Not found'});
  }
}

String? _cartQtyText(WidgetTester tester, int itemId) =>
    tester.widget<TextField>(find.byKey(Key('cart_qty_$itemId'))).controller?.text;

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

  test('Cart.fromJson mem-parse price String desimal dan angka subtotal', () {
    final cart = Cart.fromJson({
      'id': 7,
      'status': 'active',
      'total_items': 2,
      'total_price': 10998000,
      'items': [
        {
          'id': 11,
          'product': {
            'id': 1,
            'name': 'Samsung Galaxy A55',
            'sku': 'HP-SAM-A55-001',
            'image_url': null,
            'is_active': true,
          },
          'quantity': 2,
          'price': '5499000.00',
          'subtotal': 10998000,
        },
      ],
    });

    expect(cart.id, 7);
    expect(cart.status, 'active');
    expect(cart.totalItems, 2);
    expect(cart.totalPrice, 10998000);
    expect(cart.items, hasLength(1));
    expect(cart.items.single.id, 11);
    expect(cart.items.single.product.name, 'Samsung Galaxy A55');
    expect(cart.items.single.product.imageUrl, isNull);
    expect(cart.items.single.price, 5499000);
    expect(cart.items.single.subtotal, 10998000);
  });

  testWidgets(
    'tambah produk ke keranjang, ubah kuantitas, dan hapus item',
    (tester) async {
      final server = _CartServer();
      await tester.pumpWidget(
        MyApp(
          tokenStorage: FakeTokenStorage('14|abc'),
          dio: Dio()..httpClientAdapter = server.fake,
        ),
      );
      await tester.pumpAndSettle();

      // Buka detail produk dan pilih jumlah 2.
      await tester.tap(find.text('Samsung Galaxy A55'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('detail_qty_inc')));
      await tester.pump();
      expect(
        tester.widget<Text>(find.byKey(const Key('detail_qty_value'))).data,
        '2',
      );

      final addButton = find.widgetWithText(
        FilledButton,
        'Tambah ke Keranjang',
      );
      await tester.ensureVisible(addButton);
      await tester.tap(addButton);
      await tester.pumpAndSettle();

      expect(find.text('Produk ditambahkan ke keranjang.'), findsOneWidget);
      final addRequest = server.fake.requests.singleWhere(
        (r) => r.method == 'POST' && r.path == '/cart/items',
      );
      expect(addRequest.data, {'product_id': 1, 'quantity': 2});

      // Buka tab Keranjang dan pastikan item & total tampil.
      await tester.tap(find.text('Keranjang'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('cart_item_11')), findsOneWidget);
      expect(_cartQtyText(tester, 11), '2');
      expect(
        tester.widget<Text>(find.byKey(const Key('cart_total_price'))).data,
        'Rp 10.998.000',
      );

      // Tambah jumlah menjadi 3: kuantitas, subtotal, dan total harga langsung
      // berubah seketika di UI sebelum debounce, sedangkan badge NavigationBar
      // dan ringkasan tetap menghitung jumlah jenis produk (1 produk).
      await tester.tap(find.byKey(const Key('cart_inc_11')));
      await tester.pump();
      expect(_cartQtyText(tester, 11), '3');
      expect(
        tester.widget<Text>(find.byKey(const Key('cart_subtotal_11'))).data,
        'Rp 16.497.000',
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('cart_total_price'))).data,
        'Rp 16.497.000',
      );
      expect(find.text('Total (1 produk)'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('3'),
        ),
        findsNothing,
      );
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(
        tester.widget<Text>(find.byKey(const Key('cart_total_price'))).data,
        'Rp 16.497.000',
      );
      expect(
        server.fake.requests
            .lastWhere((r) => r.method == 'PUT' && r.path == '/cart/items/11')
            .data,
        {'quantity': 3},
      );

      // Kurangi jumlah kembali ke 2: total harga juga langsung berubah di UI.
      await tester.tap(find.byKey(const Key('cart_dec_11')));
      await tester.pump();
      expect(_cartQtyText(tester, 11), '2');
      expect(
        tester.widget<Text>(find.byKey(const Key('cart_total_price'))).data,
        'Rp 10.998.000',
      );
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(
        tester.widget<Text>(find.byKey(const Key('cart_total_price'))).data,
        'Rp 10.998.000',
      );

      // Hapus 1 item memakai konfirmasi: Batal mempertahankan item, Hapus
      // mengirim DELETE /cart/items/11.
      await tester.tap(find.byKey(const Key('cart_remove_11')));
      await tester.pumpAndSettle();
      expect(find.text('Hapus item?'), findsOneWidget);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('cart_item_11')), findsOneWidget);
      expect(
        server.fake.requests.where(
          (r) => r.method == 'DELETE' && r.path == '/cart/items/11',
        ),
        isEmpty,
      );

      await tester.tap(find.byKey(const Key('cart_remove_11')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
      await tester.pumpAndSettle();
      expect(
        server.fake.requests.where(
          (r) => r.method == 'DELETE' && r.path == '/cart/items/11',
        ),
        hasLength(1),
      );
      expect(find.text('Keranjang masih kosong'), findsOneWidget);
    },
  );

  testWidgets('kosongkan seluruh isi keranjang lewat DELETE /cart', (
    tester,
  ) async {
    final server = _CartServer(
      initialItems: [
        {
          'id': 11,
          'product': {
            'id': 1,
            'name': 'Samsung Galaxy A55',
            'sku': 'HP-SAM-A55-001',
            'image_url': null,
            'is_active': true,
          },
          'quantity': 2,
          'price': '5499000.00',
          'subtotal': 10998000,
        },
      ],
    );
    await tester.pumpWidget(
      MyApp(
        tokenStorage: FakeTokenStorage('14|abc'),
        dio: Dio()..httpClientAdapter = server.fake,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Keranjang'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('cart_item_11')), findsOneWidget);

    await tester.tap(find.byKey(const Key('cart_clear_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Kosongkan'));
    await tester.pumpAndSettle();

    expect(
      server.fake.requests.where(
        (r) => r.method == 'DELETE' && r.path == '/cart',
      ),
      hasLength(1),
    );
    expect(find.text('Keranjang berhasil dikosongkan.'), findsOneWidget);
    expect(find.text('Keranjang masih kosong'), findsOneWidget);
  });

  test(
    'GET /cart yang datang terlambat tidak menimpa hasil POST /cart/items',
    () async {
      final getCompleter = Completer<void>();
      final adapter = _DelayedCartAdapter(getCompleter);
      final storage = FakeTokenStorage('14|abc');
      final api = ApiClient(
        tokenStorage: storage,
        dio: Dio()..httpClientAdapter = adapter,
      );
      final authRepo = AuthRepository(
        service: AuthService(api),
        tokenStorage: storage,
      );
      final cartRepo = CartRepository(
        service: CartService(api),
        authRepository: authRepo,
      );
      await authRepo.login(email: 'budi@example.com', password: 'password123');

      // Mulai GET /cart (terlambat), lalu jalankan POST /cart/items lebih dulu selesai.
      final fetchFuture = cartRepo.fetch();
      await cartRepo.addItem(productId: 1, quantity: 2);
      expect(cartRepo.current?.items, hasLength(1));
      expect(cartRepo.totalItems, 2);

      // GET /cart yang lama selesai belakangan (kosong) — harus diabaikan.
      getCompleter.complete();
      await fetchFuture;
      expect(cartRepo.current?.items, hasLength(1));
      expect(cartRepo.totalItems, 2);
    },
  );

  testWidgets(
    'item nonaktif menampilkan status dan menonaktifkan tombol tambah',
    (tester) async {
      final server = _CartServer(
        initialItems: [
          {
            'id': 11,
            'product': {
              'id': 1,
              'name': 'Produk Arsip',
              'sku': 'SKU-ARSIP',
              'image_url': null,
              'is_active': false,
            },
            'quantity': 2,
            'price': '50000.00',
            'subtotal': 100000,
          },
        ],
      );
      await tester.pumpWidget(
        MyApp(
          tokenStorage: FakeTokenStorage('14|abc'),
          dio: Dio()..httpClientAdapter = server.fake,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Keranjang'));
      await tester.pumpAndSettle();

      expect(find.text('Produk tidak aktif'), findsOneWidget);
      final incButton = tester.widget<IconButton>(
        find.byKey(const Key('cart_inc_11')),
      );
      expect(incButton.onPressed, isNull);
    },
  );

  testWidgets(
    'layar sempit dengan subtotal besar dan kuantitas 3 digit tidak overflow',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final server = _CartServer(
        initialItems: [
          {
            'id': 11,
            'product': {
              'id': 1,
              'name': 'Laptop Workstation Pro Sangat Panjang Namanya',
              'sku': 'SKU-WORK-001',
              'image_url': null,
              'is_active': true,
            },
            'quantity': 120,
            'price': '9990000.00',
            'subtotal': 1198800000,
          },
        ],
      );
      await tester.pumpWidget(
        MyApp(
          tokenStorage: FakeTokenStorage('14|abc'),
          dio: Dio()..httpClientAdapter = server.fake,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Keranjang'));
      await tester.pumpAndSettle();

      expect(_cartQtyText(tester, 11), '120');
      expect(find.byKey(const Key('cart_subtotal_11')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'tamu yang login sebagai admin dari Tambah ke Keranjang tidak mengirim POST /cart/items',
    (tester) async {
      final storage = FakeTokenStorage();
      final server = FakeServer((request) {
        if (request.path == '/login') {
          return (
            200,
            {
              'success': true,
              'data': {
                'user': {
                  'id': 1,
                  'name': 'Admin Mola',
                  'email': 'admin@tokodemo.test',
                  'role': 'admin',
                },
                'token': '99|admin',
                'token_type': 'Bearer',
              },
            },
          );
        }
        if (request.path == '/categories') {
          return (
            200,
            {
              'success': true,
              'data': [
                {
                  'id': 1,
                  'name': 'Elektronik',
                  'slug': 'elektronik',
                  'is_active': true,
                },
              ],
              'pagination': {
                'current_page': 1,
                'per_page': 10,
                'total': 1,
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
              'data': [_product],
              'pagination': {
                'current_page': 1,
                'per_page': 10,
                'total': 1,
                'last_page': 1,
              },
            },
          );
        }
        if (request.path == '/products/1') {
          return (200, {'success': true, 'data': _product});
        }
        return (200, {'success': true, 'data': <Object>[]});
      });

      await tester.pumpWidget(
        MyApp(
          tokenStorage: storage,
          dio: Dio()..httpClientAdapter = server,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Samsung Galaxy A55'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(FilledButton, 'Tambah ke Keranjang'),
      );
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
      expect(
        server.requests.where((r) => r.path == '/cart/items'),
        isEmpty,
      );
      expect(find.text('Produk ditambahkan ke keranjang.'), findsNothing);
    },
  );

  testWidgets(
    'gagal tambah ke keranjang hanya menampilkan error, bukan pesan sukses',
    (tester) async {
      final server = FakeServer((request) {
        if (request.path == '/profile') {
          return (
            200,
            {
              'success': true,
              'data': {'user': _user},
            },
          );
        }
        if (request.path == '/categories') {
          return (
            200,
            {
              'success': true,
              'data': [
                {
                  'id': 1,
                  'name': 'Elektronik',
                  'slug': 'elektronik',
                  'is_active': true,
                },
              ],
              'pagination': {
                'current_page': 1,
                'per_page': 10,
                'total': 1,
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
              'data': [_product],
              'pagination': {
                'current_page': 1,
                'per_page': 10,
                'total': 1,
                'last_page': 1,
              },
            },
          );
        }
        if (request.path == '/products/1') {
          return (200, {'success': true, 'data': _product});
        }
        if (request.method == 'GET' && request.path == '/cart') {
          return (
            200,
            {
              'success': true,
              'data': {
                'id': 7,
                'status': 'active',
                'total_items': 0,
                'total_price': 0,
                'items': <Object>[],
              },
            },
          );
        }
        if (request.method == 'POST' && request.path == '/cart/items') {
          return (422, {'success': false, 'message': 'Stok tidak mencukupi.'});
        }
        return (404, {'success': false, 'message': 'Not found'});
      });

      await tester.pumpWidget(
        MyApp(
          tokenStorage: FakeTokenStorage('14|abc'),
          dio: Dio()..httpClientAdapter = server,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Samsung Galaxy A55'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(FilledButton, 'Tambah ke Keranjang'),
      );
      await tester.pumpAndSettle();

      expect(find.text('Stok tidak mencukupi.'), findsOneWidget);
      expect(find.text('Produk ditambahkan ke keranjang.'), findsNothing);
    },
  );

  testWidgets(
    'banner error ubah kuantitas hilang setelah refresh keranjang',
    (tester) async {
      var failPut = true;
      final baseServer = _CartServer(
        initialItems: [
          {
            'id': 11,
            'product': {
              'id': 1,
              'name': 'Samsung Galaxy A55',
              'sku': 'HP-SAM-A55-001',
              'image_url': null,
              'is_active': true,
            },
            'quantity': 2,
            'price': '5499000.00',
            'subtotal': 10998000,
          },
        ],
      );
      final server = FakeServer((request) {
        if (failPut &&
            request.method == 'PUT' &&
            request.path.startsWith('/cart/items/')) {
          return (422, {'success': false, 'message': 'Melebihi stok tersedia.'});
        }
        return baseServer.fake.handle(request);
      });

      await tester.pumpWidget(
        MyApp(
          tokenStorage: FakeTokenStorage('14|abc'),
          dio: Dio()..httpClientAdapter = server,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Keranjang'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('cart_inc_11')));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      expect(find.text('Melebihi stok tersedia.'), findsOneWidget);

      // Refresh (tarik ke bawah pada RefreshIndicator) harus membersihkan banner error.
      failPut = false;
      await tester.fling(
        find.byKey(const Key('cart_item_11')),
        const Offset(0, 300),
        1000,
      );
      await tester.pumpAndSettle();

      expect(find.text('Melebihi stok tersedia.'), findsNothing);
    },
  );

  testWidgets(
    'badge dan ringkasan keranjang menghitung jenis produk bukan total kuantitas',
    (tester) async {
      final server = _CartServer(
        initialItems: [
          {
            'id': 11,
            'product': {
              'id': 1,
              'name': 'Samsung Galaxy A55',
              'sku': 'HP-SAM-A55-001',
              'image_url': null,
              'is_active': true,
            },
            'quantity': 5,
            'price': '5499000.00',
            'subtotal': 27495000,
          },
          {
            'id': 12,
            'product': {
              'id': 2,
              'name': 'Charger 65W',
              'sku': 'CHG-002',
              'image_url': null,
              'is_active': true,
            },
            'quantity': 3,
            'price': '200000.00',
            'subtotal': 600000,
          },
        ],
      );
      await tester.pumpWidget(
        MyApp(
          tokenStorage: FakeTokenStorage('14|abc'),
          dio: Dio()..httpClientAdapter = server.fake,
        ),
      );
      await tester.pumpAndSettle();

      // 2 jenis produk dengan total kuantitas 8 -> badge harus menampilkan 2, bukan 8.
      expect(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('2'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('8'),
        ),
        findsNothing,
      );

      await tester.tap(find.text('Keranjang'));
      await tester.pumpAndSettle();
      expect(find.text('Total (2 produk)'), findsOneWidget);

      // Tambah kuantitas produk pertama -> badge & ringkasan tetap 2 produk.
      await tester.tap(find.byKey(const Key('cart_inc_11')));
      await tester.pump();
      expect(find.text('Total (2 produk)'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('2'),
        ),
        findsOneWidget,
      );
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      // Hapus produk kedua -> badge & ringkasan berubah menjadi 1 produk.
      await tester.tap(find.byKey(const Key('cart_remove_12')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
      await tester.pumpAndSettle();

      expect(find.text('Total (1 produk)'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'tombol tambah di keranjang otomatis nonaktif saat kuantitas mencapai batas stok',
    (tester) async {
      final limitedProduct = {..._product, 'stock': 7};
      final baseServer = _CartServer(
        initialItems: [
          {
            'id': 11,
            'product': {
              'id': 1,
              'name': 'Samsung Galaxy A55',
              'sku': 'HP-SAM-A55-001',
              'image_url': null,
              'is_active': true,
            },
            'quantity': 6,
            'price': '5499000.00',
            'subtotal': 32994000,
          },
        ],
      );
      final server = FakeServer((request) {
        if (request.path == '/products/1') {
          return (200, {'success': true, 'data': limitedProduct});
        }
        return baseServer.fake.handle(request);
      });

      await tester.pumpWidget(
        MyApp(
          tokenStorage: FakeTokenStorage('14|abc'),
          dio: Dio()..httpClientAdapter = server,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Keranjang'));
      await tester.pumpAndSettle();

      // Saat qty 6 dari stok 7, tombol '+' masih aktif.
      expect(
        tester.widget<IconButton>(find.byKey(const Key('cart_inc_11'))).onPressed,
        isNotNull,
      );

      // Tekan '+' -> qty menjadi 7, tombol '+' langsung nonaktif dan pill tampil.
      await tester.tap(find.byKey(const Key('cart_inc_11')));
      await tester.pump();
      expect(_cartQtyText(tester, 11), '7');
      expect(find.text('Stok maksimal (7)'), findsOneWidget);
      expect(
        tester.widget<IconButton>(find.byKey(const Key('cart_inc_11'))).onPressed,
        isNull,
      );

      // Ketuk ulang tombol '+' tidak boleh menaikkan qty ke 8.
      await tester.tap(find.byKey(const Key('cart_inc_11')), warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(_cartQtyText(tester, 11), '7');
    },
  );

  testWidgets(
    'detail produk membatasi kuantitas sesuai sisa stok yang belum ada di keranjang',
    (tester) async {
      final limitedProduct = {..._product, 'stock': 7};
      final baseServer = _CartServer(
        initialItems: [
          {
            'id': 11,
            'product': {
              'id': 1,
              'name': 'Samsung Galaxy A55',
              'sku': 'HP-SAM-A55-001',
              'image_url': null,
              'is_active': true,
            },
            'quantity': 5,
            'price': '5499000.00',
            'subtotal': 27495000,
          },
        ],
      );
      final server = FakeServer((request) {
        if (request.path == '/products') {
          return (
            200,
            {
              'success': true,
              'data': [limitedProduct],
              'pagination': {
                'current_page': 1,
                'per_page': 10,
                'total': 1,
                'last_page': 1,
              },
            },
          );
        }
        if (request.path == '/products/1') {
          return (200, {'success': true, 'data': limitedProduct});
        }
        return baseServer.fake.handle(request);
      });

      await tester.pumpWidget(
        MyApp(
          tokenStorage: FakeTokenStorage('14|abc'),
          dio: Dio()..httpClientAdapter = server,
        ),
      );
      await tester.pumpAndSettle();

      // Stok 7, sudah ada 5 di keranjang -> sisa bisa ditambah maksimal 2.
      await tester.tap(find.text('Samsung Galaxy A55'));
      await tester.pumpAndSettle();

      expect(
        find.text('Sudah ada 5 di keranjang · Sisa bisa ditambah: 2 unit'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('detail_qty_inc')));
      await tester.pump();
      expect(
        tester.widget<Text>(find.byKey(const Key('detail_qty_value'))).data,
        '2',
      );
      expect(
        tester.widget<IconButton>(find.byKey(const Key('detail_qty_inc'))).onPressed,
        isNull,
      );

      // Tambahkan sisa 2 -> total di keranjang menjadi 7 (pas dengan stok).
      await tester.tap(find.widgetWithText(FilledButton, 'Tambah ke Keranjang'));
      await tester.pumpAndSettle();

      // Buka lagi detail produk -> tombol tambah ke keranjang nonaktif.
      await tester.tap(find.text('Samsung Galaxy A55'));
      await tester.pumpAndSettle();
      expect(find.text('Stok di Keranjang Maksimal'), findsOneWidget);
      final maxButton = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Stok di Keranjang Maksimal'),
      );
      expect(maxButton.onPressed, isNull);
    },
  );

  testWidgets(
    'item keranjang dengan product null tetap bisa ditampilkan dan dihapus',
    (tester) async {
      final server = _CartServer(
        initialItems: [
          {
            'id': 14,
            'product': null,
            'quantity': 2,
            'price': '275000.00',
            'subtotal': 550000,
          },
        ],
      );
      await tester.pumpWidget(
        MyApp(
          tokenStorage: FakeTokenStorage('14|abc'),
          dio: Dio()..httpClientAdapter = server.fake,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Keranjang'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('cart_item_14')), findsOneWidget);
      expect(find.text('Produk tidak tersedia'), findsWidgets);
      expect(
        tester.widget<IconButton>(find.byKey(const Key('cart_inc_14'))).onPressed,
        isNull,
      );
      expect(
        tester.widget<IconButton>(find.byKey(const Key('cart_dec_14'))).onPressed,
        isNull,
      );

      await tester.tap(find.byKey(const Key('cart_remove_14')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
      await tester.pumpAndSettle();
      expect(find.text('Keranjang masih kosong'), findsOneWidget);
    },
  );

  testWidgets(
    'kuantitas di keranjang dapat diketik langsung, otomatis dibatasi stok, dan memulihkan input kosong/0',
    (tester) async {
      final limitedProduct = {..._product, 'stock': 7};
      final baseServer = _CartServer(
        initialItems: [
          {
            'id': 11,
            'product': {
              'id': 1,
              'name': 'Samsung Galaxy A55',
              'sku': 'HP-SAM-A55-001',
              'image_url': null,
              'is_active': true,
            },
            'quantity': 2,
            'price': '5499000.00',
            'subtotal': 10998000,
          },
        ],
      );
      final server = FakeServer((request) {
        if (request.path == '/products/1') {
          return (200, {'success': true, 'data': limitedProduct});
        }
        return baseServer.fake.handle(request);
      });

      await tester.pumpWidget(
        MyApp(
          tokenStorage: FakeTokenStorage('14|abc'),
          dio: Dio()..httpClientAdapter = server,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Keranjang'));
      await tester.pumpAndSettle();

      final qtyField = find.byKey(const Key('cart_qty_11'));

      // 1. Ketik angka valid (5) -> subtotal langsung berubah dan dikirim ke BE.
      await tester.enterText(qtyField, '5');
      await tester.pump();
      expect(_cartQtyText(tester, 11), '5');
      expect(
        tester.widget<Text>(find.byKey(const Key('cart_subtotal_11'))).data,
        'Rp 27.495.000',
      );
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(
        server.requests
            .lastWhere((r) => r.method == 'PUT' && r.path == '/cart/items/11')
            .data,
        {'quantity': 5},
      );

      // 2. Ketik angka melebihi stok (12 dari stok 7) -> otomatis dibatasi ke 7 dan '+' nonaktif.
      await tester.enterText(qtyField, '12');
      await tester.pump();
      expect(_cartQtyText(tester, 11), '7');
      expect(find.text('Stok maksimal (7)'), findsOneWidget);
      expect(
        tester.widget<IconButton>(find.byKey(const Key('cart_inc_11'))).onPressed,
        isNull,
      );
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(
        server.requests
            .lastWhere((r) => r.method == 'PUT' && r.path == '/cart/items/11')
            .data,
        {'quantity': 7},
      );

      // 3. Ketik angka lebih kecil (3) -> mengurangi jumlah dan '+' aktif kembali.
      await tester.enterText(qtyField, '3');
      await tester.pump();
      expect(_cartQtyText(tester, 11), '3');
      expect(
        tester.widget<IconButton>(find.byKey(const Key('cart_inc_11'))).onPressed,
        isNotNull,
      );
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(
        server.requests
            .lastWhere((r) => r.method == 'PUT' && r.path == '/cart/items/11')
            .data,
        {'quantity': 3},
      );

      // 4. Input 0 atau kosong lalu submit -> kembali ke jumlah valid terakhir (3).
      await tester.enterText(qtyField, '0');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(_cartQtyText(tester, 11), '3');

      await tester.enterText(qtyField, '');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(_cartQtyText(tester, 11), '3');
    },
  );
}

class _DelayedCartAdapter implements HttpClientAdapter {
  _DelayedCartAdapter(this.getCompleter);

  final Completer<void> getCompleter;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    await requestStream?.drain<void>();
    if (options.method == 'POST' && options.path == '/login') {
      return ResponseBody.fromString(
        jsonEncode({
          'success': true,
          'data': {'user': _user, 'token': '14|abc'},
        }),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    if (options.method == 'GET' && options.path == '/cart') {
      await getCompleter.future;
      return ResponseBody.fromString(
        jsonEncode({
          'success': true,
          'data': {
            'id': 7,
            'status': 'active',
            'total_items': 0,
            'total_price': 0,
            'items': <Object>[],
          },
        }),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    return ResponseBody.fromString(
      jsonEncode({
        'success': true,
        'data': {
          'id': 7,
          'status': 'active',
          'total_items': 2,
          'total_price': 10998000,
          'items': [
            {
              'id': 11,
              'product': {
                'id': 1,
                'name': 'Samsung Galaxy A55',
                'sku': 'HP-SAM-A55-001',
                'image_url': null,
                'is_active': true,
              },
              'quantity': 2,
              'price': '5499000.00',
              'subtotal': 10998000,
            },
          ],
        },
      }),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
