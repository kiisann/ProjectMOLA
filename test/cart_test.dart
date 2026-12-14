// Tes fitur keranjang belanja: parsing model, tambah produk, ubah kuantitas,
// hapus satu item, dan kosongkan keranjang.
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:project_mola/app.dart';
import 'package:project_mola/models/cart.dart';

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
      expect(
        tester.widget<Text>(find.byKey(const Key('cart_qty_11'))).data,
        '2',
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('cart_total_price'))).data,
        'Rp 10.998.000',
      );

      // Tambah jumlah menjadi 3: kuantitas, subtotal, dan total harga langsung
      // berubah seketika di UI, lalu setelah debounce mengirim PUT ke backend.
      await tester.tap(find.byKey(const Key('cart_inc_11')));
      await tester.pump();
      expect(
        tester.widget<Text>(find.byKey(const Key('cart_qty_11'))).data,
        '3',
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('cart_subtotal_11'))).data,
        'Rp 16.497.000',
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('cart_total_price'))).data,
        'Rp 16.497.000',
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
      expect(
        tester.widget<Text>(find.byKey(const Key('cart_qty_11'))).data,
        '2',
      );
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

      // Hapus 1 item (DELETE /cart/items/11).
      await tester.tap(find.byKey(const Key('cart_remove_11')));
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
}
