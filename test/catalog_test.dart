import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:project_mola/app.dart';
import 'package:project_mola/core/storage/token_storage.dart';
import 'package:project_mola/core/utils/formatters.dart';
import 'package:project_mola/models/product.dart';

class _FakeTokenStorage implements TokenStorage {
  _FakeTokenStorage([this.token]);

  String? token;

  @override
  Future<String?> read() async => token;

  @override
  Future<void> save(String value) async => token = value;

  @override
  Future<void> clear() async => token = null;
}

typedef _FakeReply = (int status, Map<String, dynamic> body);

class _FakeServer implements HttpClientAdapter {
  _FakeServer(this.handle);

  final _FakeReply Function(RequestOptions request) handle;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final reply = handle(options);
    return ResponseBody.fromString(
      jsonEncode(reply.$2),
      reply.$1,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

const _user = {'id': 14, 'name': 'Budi Santoso', 'email': 'budi@example.com'};

const _categories = [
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
    'is_active': true,
  },
];

Map<String, dynamic> _productJson({
  required int id,
  required String name,
  required int categoryId,
  required String categoryName,
  String price = '150000.00',
  int stock = 10,
}) => {
  'id': id,
  'category': {
    'id': categoryId,
    'name': categoryName,
    'slug': categoryName.toLowerCase(),
  },
  'name': name,
  'slug': name.toLowerCase().replaceAll(' ', '-'),
  'sku': 'SKU-000$id',
  'description': 'Deskripsi $name',
  'price': price,
  'stock': stock,
  'weight': '1200.00',
  'image': null,
  'image_url': null,
  'is_active': true,
};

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

  test('Formatters memformat rupiah, berat, dan tanggal-jam dengan benar', () {
    expect(Formatters.rupiah(7500000), 'Rp 7.500.000');
    expect(Formatters.rupiah(150000), 'Rp 150.000');
    expect(Formatters.weight(500), '500 g');
    expect(Formatters.weight(1450), '1,45 kg');
    expect(Formatters.weight(2000), '2 kg');
    expect(
      Formatters.dateTime(DateTime(2026, 12, 9, 18, 5)),
      '9 Desember 2026, 18:05',
    );
  });

  test(
    'Product.fromJson mem-parse price & weight bertipe String maupun num',
    () {
      final fromString = Product.fromJson(
        _productJson(
          id: 1,
          name: 'Laptop',
          categoryId: 1,
          categoryName: 'Elektronik',
          price: '7500000.00',
        ),
      );
      expect(fromString.price, 7500000);
      expect(fromString.weight, 1200);
      expect(fromString.isAvailable, isTrue);

      final fromNum = Product.fromJson({
        ..._productJson(
          id: 2,
          name: 'Kemeja',
          categoryId: 2,
          categoryName: 'Fashion',
        ),
        'price': 175000,
        'weight': 300,
        'stock': 0,
      });
      expect(fromNum.price, 175000);
      expect(fromNum.weight, 300);
      expect(fromNum.isAvailable, isFalse);
    },
  );

  testWidgets(
    'katalog memuat kategori, produk, filter, cari, pagination, dan detail',
    (tester) async {
      final server = _FakeServer((request) {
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
              'data': _categories,
              'pagination': {
                'current_page': 1,
                'per_page': 10,
                'total': 2,
                'last_page': 1,
              },
            },
          );
        }
        if (request.path == '/products') {
          final page = request.queryParameters['page'] ?? 1;
          if (page == 2) {
            return (
              200,
              {
                'success': true,
                'data': [
                  _productJson(
                    id: 3,
                    name: 'Monitor 24 Inch',
                    categoryId: 1,
                    categoryName: 'Elektronik',
                    price: '1800000.00',
                  ),
                ],
                'pagination': {
                  'current_page': 2,
                  'per_page': 1,
                  'total': 2,
                  'last_page': 2,
                },
              },
            );
          }
          return (
            200,
            {
              'success': true,
              'data': [
                _productJson(
                  id: 1,
                  name: 'Laptop Asus',
                  categoryId: 1,
                  categoryName: 'Elektronik',
                  price: '7500000.00',
                ),
              ],
              'pagination': {
                'current_page': 1,
                'per_page': 1,
                'total': 2,
                'last_page': 2,
              },
            },
          );
        }
        if (request.path == '/products/category/2') {
          return (
            200,
            {
              'success': true,
              'data': [
                _productJson(
                  id: 2,
                  name: 'Kemeja Casual',
                  categoryId: 2,
                  categoryName: 'Fashion',
                  price: '175000.00',
                ),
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
        if (request.path == '/products/search') {
          return (
            200,
            {
              'success': true,
              'data': [
                _productJson(
                  id: 4,
                  name: 'Charger GaN 65W',
                  categoryId: 1,
                  categoryName: 'Elektronik',
                  price: '250000.00',
                ),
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
        if (request.path == '/products/4') {
          return (
            200,
            {
              'success': true,
              'data': _productJson(
                id: 4,
                name: 'Charger GaN 65W',
                categoryId: 1,
                categoryName: 'Elektronik',
                price: '250000.00',
              ),
            },
          );
        }
        return (404, {'success': false, 'message': 'Not found'});
      });

      await tester.pumpWidget(
        MyApp(
          tokenStorage: _FakeTokenStorage('14|abc'),
          dio: Dio()..httpClientAdapter = server,
        ),
      );
      await tester.pumpAndSettle();

      // Kategori dan halaman 1 produk tampil.
      expect(find.text('Elektronik'), findsWidgets);
      expect(find.text('Fashion'), findsOneWidget);
      expect(find.text('Laptop Asus'), findsOneWidget);
      expect(find.text('Rp 7.500.000'), findsOneWidget);

      // Muat halaman berikutnya.
      final loadMoreButton = find.widgetWithText(
        OutlinedButton,
        'Muat Lebih Banyak',
      );
      await tester.ensureVisible(loadMoreButton);
      await tester.tap(loadMoreButton);
      await tester.pumpAndSettle();
      expect(find.text('Monitor 24 Inch'), findsOneWidget);

      // Filter kategori Fashion.
      await tester.tap(find.widgetWithText(ChoiceChip, 'Fashion'));
      await tester.pumpAndSettle();
      expect(find.text('Kemeja Casual'), findsOneWidget);
      expect(find.text('Laptop Asus'), findsNothing);

      // Pencarian produk.
      await tester.enterText(
        find.byKey(const Key('catalog_search')),
        'charger',
      );
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(find.text('Charger GaN 65W'), findsOneWidget);

      // Buka detail produk (modal bottom sheet).
      await tester.tap(find.text('Charger GaN 65W'));
      await tester.pumpAndSettle();
      expect(find.text('Detail Produk'), findsOneWidget);
      expect(find.text('Elektronik · SKU SKU-0004'), findsOneWidget);
      expect(find.text('10 unit'), findsOneWidget);
      expect(find.text('1,2 kg'), findsOneWidget);
      expect(find.text('Tambah ke Keranjang'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Deskripsi Charger GaN 65W'),
        100,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Deskripsi Charger GaN 65W'), findsOneWidget);
    },
  );

  testWidgets('scroll ke produk ke-7 otomatis memuat halaman berikutnya', (
    tester,
  ) async {
    final server = _FakeServer((request) {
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
            'data': _categories,
            'pagination': {
              'current_page': 1,
              'per_page': 10,
              'total': 2,
              'last_page': 1,
            },
          },
        );
      }
      if (request.path == '/products') {
        final page = request.queryParameters['page'] ?? 1;
        if (page == 2) {
          return (
            200,
            {
              'success': true,
              'data': [
                _productJson(
                  id: 11,
                  name: 'Produk Halaman 2',
                  categoryId: 1,
                  categoryName: 'Elektronik',
                ),
              ],
              'pagination': {
                'current_page': 2,
                'per_page': 10,
                'total': 11,
                'last_page': 2,
              },
            },
          );
        }
        return (
          200,
          {
            'success': true,
            'data': [
              for (var i = 1; i <= 10; i++)
                _productJson(
                  id: i,
                  name: 'Produk $i',
                  categoryId: 1,
                  categoryName: 'Elektronik',
                ),
            ],
            'pagination': {
              'current_page': 1,
              'per_page': 10,
              'total': 11,
              'last_page': 2,
            },
          },
        );
      }
      return (404, {'success': false, 'message': 'Not found'});
    });

    await tester.pumpWidget(
      MyApp(
        tokenStorage: _FakeTokenStorage('14|abc'),
        dio: Dio()..httpClientAdapter = server,
      ),
    );
    await tester.pumpAndSettle();

    final verticalScrollable = find.byType(Scrollable).last;
    await tester.scrollUntilVisible(
      find.text('Produk 7'),
      150,
      scrollable: verticalScrollable,
    );
    await tester.pumpAndSettle();

    final productPages = server.requests
        .where((r) => r.path == '/products')
        .map((r) => r.queryParameters['page'])
        .toList();
    expect(productPages, containsAllInOrder([1, 2]));

    await tester.scrollUntilVisible(
      find.text('Produk Halaman 2'),
      150,
      scrollable: verticalScrollable,
    );
    expect(find.text('Produk Halaman 2'), findsOneWidget);
  });

  testWidgets('filter harga memvalidasi input dan ter-reset saat pencarian dihapus', (
    tester,
  ) async {
    final server = _FakeServer((request) {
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
            'data': _categories,
            'pagination': {
              'current_page': 1,
              'per_page': 10,
              'total': 2,
              'last_page': 1,
            },
          },
        );
      }
      if (request.path == '/products' || request.path == '/products/search') {
        return (
          200,
          {
            'success': true,
            'data': [
              _productJson(
                id: 4,
                name: 'Charger GaN 65W',
                categoryId: 1,
                categoryName: 'Elektronik',
                price: '250000.00',
              ),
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
      return (404, {'success': false, 'message': 'Not found'});
    });

    await tester.pumpWidget(
      MyApp(
        tokenStorage: _FakeTokenStorage('14|abc'),
        dio: Dio()..httpClientAdapter = server,
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('catalog_search')), 'charger');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Filter harga'));
    await tester.pumpAndSettle();

    // Harga negatif ditolak.
    await tester.enterText(find.byKey(const Key('price_filter_min')), '-100');
    await tester.tap(find.widgetWithText(FilledButton, 'Terapkan'));
    await tester.pumpAndSettle();
    expect(find.text('Harga minimum tidak valid.'), findsOneWidget);

    // Harga maksimum lebih kecil dari minimum ditolak.
    await tester.enterText(find.byKey(const Key('price_filter_min')), '500000');
    await tester.enterText(find.byKey(const Key('price_filter_max')), '100000');
    await tester.tap(find.widgetWithText(FilledButton, 'Terapkan'));
    await tester.pumpAndSettle();
    expect(
      find.text('Harga maksimum tidak boleh kurang dari minimum.'),
      findsOneWidget,
    );

    // Input valid diterapkan.
    await tester.enterText(find.byKey(const Key('price_filter_min')), '100000');
    await tester.enterText(find.byKey(const Key('price_filter_max')), '500000');
    await tester.tap(find.widgetWithText(FilledButton, 'Terapkan'));
    await tester.pumpAndSettle();

    final badgeBeforeClear = tester.widget<Badge>(find.byType(Badge).first);
    expect(badgeBeforeClear.isLabelVisible, isTrue);

    // Hapus pencarian harus ikut mereset filter harga.
    await tester.tap(find.byTooltip('Hapus pencarian'));
    await tester.pumpAndSettle();

    final badgeAfterClear = tester.widget<Badge>(find.byType(Badge).first);
    expect(badgeAfterClear.isLabelVisible, isFalse);

    // Cari ulang tanpa buka dialog: tidak boleh membawa filter harga lama.
    await tester.enterText(find.byKey(const Key('catalog_search')), 'laptop');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    final lastSearch = server.requests.lastWhere(
      (r) => r.path == '/products/search',
    );
    expect(lastSearch.queryParameters.containsKey('min_price'), isFalse);
    expect(lastSearch.queryParameters.containsKey('max_price'), isFalse);
  });

  testWidgets(
    'filter & urutkan harga berfungsi langsung tanpa kata kunci pencarian',
    (tester) async {
      final server = _FakeServer((request) {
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
              'data': _categories,
              'pagination': {
                'current_page': 1,
                'per_page': 10,
                'total': 2,
                'last_page': 1,
              },
            },
          );
        }
        if (request.path == '/products') {
          final page = request.queryParameters['page'] ?? 1;
          if (page == 2) {
            return (
              200,
              {
                'success': true,
                'data': [
                  _productJson(
                    id: 3,
                    name: 'Kabel USB',
                    categoryId: 1,
                    categoryName: 'Elektronik',
                    price: '50000.00',
                  ),
                ],
                'pagination': {
                  'current_page': 2,
                  'per_page': 2,
                  'total': 3,
                  'last_page': 2,
                },
              },
            );
          }
          return (
            200,
            {
              'success': true,
              'data': [
                _productJson(
                  id: 1,
                  name: 'Laptop',
                  categoryId: 1,
                  categoryName: 'Elektronik',
                  price: '7500000.00',
                ),
                _productJson(
                  id: 2,
                  name: 'Mouse',
                  categoryId: 1,
                  categoryName: 'Elektronik',
                  price: '250000.00',
                ),
              ],
              'pagination': {
                'current_page': 1,
                'per_page': 2,
                'total': 3,
                'last_page': 2,
              },
            },
          );
        }
        return (404, {'success': false, 'message': 'Not found'});
      });

      await tester.pumpWidget(
        MyApp(
          tokenStorage: _FakeTokenStorage('14|abc'),
          dio: Dio()..httpClientAdapter = server,
        ),
      );
      await tester.pumpAndSettle();

      // 1. Buka dialog filter harga tanpa mengetik kata kunci.
      await tester.tap(find.byTooltip('Filter harga'));
      await tester.pumpAndSettle();
      expect(find.text('Filter & Urutkan Harga'), findsOneWidget);

      // 2. Pilih 'Termurah' lalu 'Terapkan' -> semua halaman diambil & diurutkan.
      await tester.tap(find.byKey(const Key('price_sort_asc')));
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Terapkan'));
      await tester.pumpAndSettle();

      expect(
        server.requests.where((r) => r.path == '/products/search'),
        isEmpty,
      );
      expect(find.text('Kabel USB'), findsOneWidget);
      expect(find.text('Mouse'), findsOneWidget);
      expect(find.text('Laptop'), findsOneWidget);

      bool appearsBefore(String firstLabel, String secondLabel) {
        final cardA = find.ancestor(
          of: find.text(firstLabel),
          matching: find.byType(InkWell),
        );
        final cardB = find.ancestor(
          of: find.text(secondLabel),
          matching: find.byType(InkWell),
        );
        final posA = tester.getTopLeft(cardA);
        final posB = tester.getTopLeft(cardB);
        return posA.dy < posB.dy || (posA.dy == posB.dy && posA.dx < posB.dx);
      }

      expect(appearsBefore('Kabel USB', 'Mouse'), isTrue);
      expect(appearsBefore('Mouse', 'Laptop'), isTrue);

      // 3. Filter rentang harga + urutkan 'Termahal' tanpa kata kunci.
      await tester.tap(find.byTooltip('Filter harga'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('price_sort_desc')));
      await tester.pump();
      await tester.enterText(
        find.byKey(const Key('price_filter_min')),
        '100000',
      );
      await tester.enterText(
        find.byKey(const Key('price_filter_max')),
        '1000000',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Terapkan'));
      await tester.pumpAndSettle();

      expect(find.text('Mouse'), findsOneWidget);
      expect(find.text('Kabel USB'), findsNothing);
      expect(find.text('Laptop'), findsNothing);

      // 4. Reset filter harga mengembalikan semua produk.
      await tester.tap(find.byTooltip('Filter harga'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Reset'));
      await tester.pumpAndSettle();

      expect(find.text('Laptop'), findsOneWidget);
      expect(find.text('Mouse'), findsOneWidget);
    },
  );

  testWidgets(
    'pencarian katalog hanya menyaring berdasarkan nama produk dan mengabaikan deskripsi atau SKU',
    (tester) async {
      final productA = {
        ..._productJson(
          id: 10,
          name: 'Meja Kerja Minimalis',
          categoryId: 1,
          categoryName: 'Elektronik',
          price: '950000.00',
        ),
        'sku': 'SKU-GAMING-01',
        'description': 'Cocok untuk setup gaming',
      };
      final productB = {
        ..._productJson(
          id: 11,
          name: 'Headset Gaming RGB',
          categoryId: 1,
          categoryName: 'Elektronik',
          price: '350000.00',
        ),
        'sku': 'SKU-0099',
        'description': 'Suara jernih',
      };

      final server = _FakeServer((request) {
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
              'data': _categories,
              'pagination': {
                'current_page': 1,
                'per_page': 10,
                'total': 2,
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
              'data': [productA, productB],
              'pagination': {
                'current_page': 1,
                'per_page': 10,
                'total': 2,
                'last_page': 1,
              },
            },
          );
        }
        if (request.path == '/products/search') {
          final kw = request.queryParameters['keyword'];
          final data = kw == 'SKU-0099' ? [productB] : [productA, productB];
          return (
            200,
            {
              'success': true,
              'data': data,
              'pagination': {
                'current_page': 1,
                'per_page': 10,
                'total': data.length,
                'last_page': 1,
              },
            },
          );
        }
        return (404, {'success': false, 'message': 'Not found'});
      });

      await tester.pumpWidget(
        MyApp(
          tokenStorage: _FakeTokenStorage('14|abc'),
          dio: Dio()..httpClientAdapter = server,
        ),
      );
      await tester.pumpAndSettle();

      // Cari 'gaming': hanya Headset Gaming RGB yang cocok di nama produk.
      await tester.enterText(
        find.byKey(const Key('catalog_search')),
        'gaming',
      );
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();

      expect(find.text('Headset Gaming RGB'), findsOneWidget);
      expect(find.text('Meja Kerja Minimalis'), findsNothing);

      // Cari berdasarkan SKU 'SKU-0099': harus diabaikan karena tidak cocok nama.
      await tester.enterText(
        find.byKey(const Key('catalog_search')),
        'SKU-0099',
      );
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();

      expect(find.text('Produk tidak ditemukan.'), findsOneWidget);
      expect(find.text('Headset Gaming RGB'), findsNothing);
    },
  );
}
