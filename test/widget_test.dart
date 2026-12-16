// Tes alur autentikasi dan katalog tamu. Server dan penyimpanan diganti
// tiruan, jadi tidak butuh internet dan tidak membuat data di server.
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:project_mola/app.dart';
import 'package:project_mola/core/config/app_config.dart';
import 'package:project_mola/views/widgets/app_logo.dart';

import 'helpers/fakes.dart';

const user = {'id': 14, 'name': 'Budi Santoso', 'email': 'budi@example.com'};

const loginOk = (
  200,
  {
    'success': true,
    'data': {'user': user, 'token': '14|abc', 'token_type': 'Bearer'},
  },
);

const _categories = [
  {
    'id': 1,
    'name': 'Elektronik',
    'slug': 'elektronik',
    'description': 'Produk elektronik',
    'image': null,
    'is_active': true,
  },
];

const _product = {
  'id': 1,
  'category': {'id': 1, 'name': 'Elektronik', 'slug': 'elektronik'},
  'name': 'Laptop Asus',
  'slug': 'laptop-asus',
  'sku': 'SKU-0001',
  'description': 'Laptop kerja ringan.',
  'price': '7500000.00',
  'stock': 10,
  'weight': '1200.00',
  'image': null,
  'image_url': null,
  'is_active': true,
};

FakeReply catalogReply(RequestOptions request) {
  if (request.path == '/categories') {
    return (
      200,
      {
        'success': true,
        'data': _categories,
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
  if (request.path == '/profile') {
    return (
      200,
      {
        'success': true,
        'data': {'user': user},
      },
    );
  }
  if (request.method == 'GET' && request.path == '/cart') {
    return (
      200,
      {
        'success': true,
        'message': 'Keranjang berhasil diambil.',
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
    final body = request.data as Map<String, dynamic>;
    final quantity = (body['quantity'] as num?)?.toInt() ?? 1;
    final subtotal = 7500000 * quantity;
    return (
      200,
      {
        'success': true,
        'message': 'Produk berhasil ditambahkan ke keranjang.',
        'data': {
          'id': 7,
          'status': 'active',
          'total_items': quantity,
          'total_price': subtotal,
          'items': [
            {
              'id': 11,
              'product': {
                'id': 1,
                'name': 'Laptop Asus',
                'sku': 'SKU-0001',
                'image_url': null,
                'is_active': true,
              },
              'quantity': quantity,
              'price': '7500000.00',
              'subtotal': subtotal,
            },
          ],
        },
      },
    );
  }
  return (404, {'success': false, 'message': 'Not found'});
}

Future<void> pumpApp(
  WidgetTester tester,
  FakeServer server,
  FakeTokenStorage storage, {
  String? minAppVersion,
}) async {
  await tester.pumpWidget(
    MyApp(
      tokenStorage: storage,
      dio: Dio()..httpClientAdapter = server,
      minAppVersion: minAppVersion,
    ),
  );
  await tester.pumpAndSettle();
}

/// Nama yang tampil di kepala halaman profil.
String? nameOnProfile(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('profile_header_name'))).data;

Future<void> fill(WidgetTester tester, String key, String text) async {
  await tester.enterText(find.byKey(Key(key)), text);
  await tester.pump();
}

Future<void> tapButton(WidgetTester tester, String label) async {
  final button = find.widgetWithText(FilledButton, label);
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Future<void> openLoginFromProfile(WidgetTester tester) async {
  await tester.tap(find.text('Profil'));
  await tester.pumpAndSettle();
  await tapButton(tester, 'Masuk');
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

  testWidgets('input kosong ditolak tanpa mengirim request', (tester) async {
    final server = FakeServer((request) {
      if (request.path == '/login') return loginOk;
      return catalogReply(request);
    });
    await pumpApp(tester, server, FakeTokenStorage());
    await openLoginFromProfile(tester);
    final requestsBefore = server.requests.length;

    await tapButton(tester, 'Masuk');

    expect(find.text('Email wajib diisi.'), findsOneWidget);
    expect(find.text('Password wajib diisi.'), findsOneWidget);
    expect(server.requests.length, requestsBefore);
  });

  testWidgets('login dari profil lalu logout', (tester) async {
    final storage = FakeTokenStorage();
    final server = FakeServer((request) {
      if (request.path == '/login') return loginOk;
      if (request.path == '/logout') {
        return (200, {'success': true, 'message': 'Logout berhasil.'});
      }
      return catalogReply(request);
    });
    await pumpApp(tester, server, storage);
    await openLoginFromProfile(tester);

    await fill(tester, 'login_email', ' budi@example.com ');
    await fill(tester, 'login_password', 'password123');
    await tapButton(tester, 'Masuk');

    expect(nameOnProfile(tester), 'Budi Santoso');
    expect(storage.token, '14|abc');
    expect(server.requests.where((r) => r.path == '/login').single.data, {
      'email': 'budi@example.com',
      'password': 'password123',
    });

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

    // Batal logout tetap berada di halaman profil.
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('profile_header_name')),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(nameOnProfile(tester), 'Budi Santoso');
    expect(storage.token, '14|abc');

    // Konfirmasi logout mengeluarkan pengguna.
    await tester.scrollUntilVisible(
      logoutButton,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(logoutButton);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Keluar'));
    await tester.pumpAndSettle();

    expect(find.text('Belum masuk akun'), findsOneWidget);
    expect(storage.token, isNull);
    expect(server.requests.last.headers['Authorization'], 'Bearer 14|abc');
  });

  testWidgets('error server tampil, lalu bisa dicoba lagi', (tester) async {
    var attempts = 0;
    final server = FakeServer((request) {
      if (request.path == '/login') {
        if (++attempts > 1) return loginOk;
        return (
          422,
          {
            'message': 'Email atau password tidak sesuai.',
            'errors': {
              'email': ['Email atau password tidak sesuai.'],
            },
          },
        );
      }
      return catalogReply(request);
    });
    await pumpApp(tester, server, FakeTokenStorage());
    await openLoginFromProfile(tester);

    await fill(tester, 'login_email', 'budi@example.com');
    await fill(tester, 'login_password', 'salah');
    await tapButton(tester, 'Masuk');
    expect(find.text('Email atau password tidak sesuai.'), findsOneWidget);

    // Hanya password yang diperbaiki; error pada email harus ikut hilang.
    await fill(tester, 'login_password', 'password123');
    expect(find.text('Email atau password tidak sesuai.'), findsNothing);
    await tapButton(tester, 'Masuk');

    expect(nameOnProfile(tester), 'Budi Santoso');
  });

  testWidgets('register kembali ke login dengan email terisi', (tester) async {
    final server = FakeServer((request) {
      if (request.path == '/register') return (201, {'success': true});
      return catalogReply(request);
    });
    await pumpApp(tester, server, FakeTokenStorage());
    await openLoginFromProfile(tester);

    await tester.tap(find.text('Belum punya akun? Daftar'));
    await tester.pumpAndSettle();
    await fill(tester, 'register_name', 'Budi Santoso');
    await fill(tester, 'register_email', 'budi@example.com');
    await fill(tester, 'register_password', 'password123');
    await fill(tester, 'register_password_confirmation', 'password123');
    await tapButton(tester, 'Daftar');

    expect(find.text('Registrasi berhasil. Silakan login.'), findsOneWidget);
    expect(find.text('budi@example.com'), findsOneWidget);
    expect(server.requests.where((r) => r.path == '/register').single.data, {
      'name': 'Budi Santoso',
      'email': 'budi@example.com',
      'password': 'password123',
      'password_confirmation': 'password123',
    });
  });

  testWidgets('token tersimpan langsung masuk dalam keadaan login', (
    tester,
  ) async {
    final server = FakeServer(catalogReply);
    await pumpApp(tester, server, FakeTokenStorage('14|abc'));

    expect(find.text('Katalog Produk'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byTooltip('Buka profil'),
        matching: find.text('B'),
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(nameOnProfile(tester), 'Budi Santoso');
  });

  testWidgets('token ditolak tetap masuk katalog sebagai tamu', (tester) async {
    final storage = FakeTokenStorage('lama');
    final server = FakeServer((request) {
      if (request.path == '/profile') {
        return (401, {'message': 'Unauthenticated.'});
      }
      return catalogReply(request);
    });
    await pumpApp(tester, server, storage);

    expect(find.text('Katalog Produk'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byTooltip('Buka profil'),
        matching: find.byIcon(Icons.person_outline_rounded),
      ),
      findsOneWidget,
    );
    expect(storage.token, isNull);
  });

  testWidgets('tanpa internet token disimpan dan bisa diulang', (tester) async {
    var online = false;
    final storage = FakeTokenStorage('14|abc');
    final server = FakeServer(
      (request) => online ? catalogReply(request) : null,
    );
    await pumpApp(tester, server, storage);

    expect(find.text('Coba lagi'), findsOneWidget);
    expect(storage.token, '14|abc');

    online = true;
    await tapButton(tester, 'Coba lagi');

    expect(find.text('Katalog Produk'), findsOneWidget);
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(nameOnProfile(tester), 'Budi Santoso');
  });

  testWidgets('splash menampilkan versi lalu langsung pindah ke katalog', (
    tester,
  ) async {
    final server = FakeServer(catalogReply);
    await tester.pumpWidget(
      MyApp(
        tokenStorage: FakeTokenStorage(),
        dio: Dio()..httpClientAdapter = server,
      ),
    );
    await tester.pump();

    expect(find.text(AppConfig.appName), findsOneWidget);
    expect(find.text('Versi 1.0.0'), findsOneWidget);
    expect(find.textContaining('Memeriksa'), findsNothing);
    expect(find.text('Katalog Produk'), findsNothing);

    // Logo berada di tengah layar secara horizontal.
    final screenCenter = tester.getCenter(find.byType(Scaffold)).dx;
    expect(
      tester.getCenter(find.byType(AppLogo)).dx,
      moreOrLessEquals(screenCenter, epsilon: 1),
    );
    expect(
      tester.getCenter(find.text(AppConfig.appName)).dx,
      moreOrLessEquals(screenCenter, epsilon: 1),
    );

    await tester.pumpAndSettle();
    expect(find.text('Katalog Produk'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byTooltip('Buka profil'),
        matching: find.byIcon(Icons.person_outline_rounded),
      ),
      findsOneWidget,
    );
    // Tanpa token, sesi tidak perlu diperiksa ke server.
    expect(server.requests.where((r) => r.path == '/profile'), isEmpty);
  });

  testWidgets('versi terlalu lama diminta update tanpa cek sesi', (
    tester,
  ) async {
    final server = FakeServer(catalogReply);
    await pumpApp(
      tester,
      server,
      FakeTokenStorage('14|abc'),
      minAppVersion: '1.2.0',
    );

    expect(find.text('Pembaruan diperlukan'), findsOneWidget);
    expect(find.textContaining('1.2.0 atau yang lebih baru'), findsOneWidget);
    expect(find.text('Katalog Produk'), findsNothing);
    expect(server.requests, isEmpty);
  });

  testWidgets('versi yang memenuhi batas minimum boleh lanjut ke katalog', (
    tester,
  ) async {
    await pumpApp(
      tester,
      FakeServer(catalogReply),
      FakeTokenStorage(),
      minAppVersion: '1.0.0',
    );

    expect(find.text('Katalog Produk'), findsOneWidget);
  });

  testWidgets('tanpa internet bisa keluar dan lanjut sebagai tamu', (
    tester,
  ) async {
    var failProfile = true;
    final storage = FakeTokenStorage('14|abc');
    final server = FakeServer((request) {
      if (failProfile) return null;
      return catalogReply(request);
    });
    await pumpApp(tester, server, storage);

    expect(find.text('Coba lagi'), findsOneWidget);
    failProfile = false;
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();

    expect(find.text('Katalog Produk'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byTooltip('Buka profil'),
        matching: find.byIcon(Icons.person_outline_rounded),
      ),
      findsOneWidget,
    );
    expect(storage.token, isNull);
  });

  testWidgets(
    'tamu tambah ke keranjang diarahkan login lalu aksi dilanjutkan',
    (tester) async {
      final storage = FakeTokenStorage();
      final server = FakeServer((request) {
        if (request.path == '/login') return loginOk;
        return catalogReply(request);
      });
      await pumpApp(tester, server, storage);

      await tester.tap(find.text('Laptop Asus'));
      await tester.pumpAndSettle();
      expect(find.text('Detail Produk'), findsOneWidget);

      await tapButton(tester, 'Tambah ke Keranjang');

      expect(find.text('Masuk ke akunmu'), findsOneWidget);
      expect(
        find.text('Masuk dulu untuk menambahkan produk ke keranjang.'),
        findsOneWidget,
      );

      await fill(tester, 'login_email', 'budi@example.com');
      await fill(tester, 'login_password', 'password123');
      await tapButton(tester, 'Masuk');

      expect(find.text('Detail Produk'), findsNothing);
      expect(find.text('Produk ditambahkan ke keranjang.'), findsOneWidget);
      expect(
        server.requests
            .where((r) => r.method == 'POST' && r.path == '/cart/items')
            .single
            .data,
        {'product_id': 1, 'quantity': 1},
      );
      expect(
        find.descendant(
          of: find.byTooltip('Buka profil'),
          matching: find.text('B'),
        ),
        findsOneWidget,
      );
      expect(storage.token, '14|abc');
    },
  );

  testWidgets(
    'tamu batal login saat tambah ke keranjang kembali ke detail produk',
    (tester) async {
      final storage = FakeTokenStorage();
      final server = FakeServer(catalogReply);
      await pumpApp(tester, server, storage);

      await tester.tap(find.text('Laptop Asus'));
      await tester.pumpAndSettle();
      await tapButton(tester, 'Tambah ke Keranjang');

      expect(find.text('Masuk ke akunmu'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      expect(find.text('Detail Produk'), findsOneWidget);
      expect(find.text('Produk ditambahkan ke keranjang.'), findsNothing);
      expect(storage.token, isNull);
    },
  );

  testWidgets(
    'pengguna sudah login langsung tambah ke keranjang tanpa login',
    (tester) async {
      final server = FakeServer(catalogReply);
      await pumpApp(tester, server, FakeTokenStorage('14|abc'));

      await tester.tap(find.text('Laptop Asus'));
      await tester.pumpAndSettle();
      await tapButton(tester, 'Tambah ke Keranjang');

      expect(find.text('Masuk ke akunmu'), findsNothing);
      expect(find.text('Detail Produk'), findsNothing);
      expect(find.text('Produk ditambahkan ke keranjang.'), findsOneWidget);
      expect(
        server.requests
            .where((r) => r.method == 'POST' && r.path == '/cart/items')
            .single
            .data,
        {'product_id': 1, 'quantity': 1},
      );
    },
  );

  testWidgets(
    'tab keranjang menampilkan ajakan login untuk tamu lalu berubah setelah login',
    (tester) async {
      final server = FakeServer((request) {
        if (request.path == '/login') return loginOk;
        return catalogReply(request);
      });
      await pumpApp(tester, server, FakeTokenStorage());

      await tester.tap(find.text('Keranjang'));
      await tester.pumpAndSettle();
      expect(find.text('Masuk untuk lihat keranjang'), findsOneWidget);

      await tapButton(tester, 'Masuk');
      expect(
        find.text('Masuk dulu untuk melihat keranjang belanjamu.'),
        findsOneWidget,
      );

      await fill(tester, 'login_email', 'budi@example.com');
      await fill(tester, 'login_password', 'password123');
      await tapButton(tester, 'Masuk');

      expect(find.text('Keranjang masih kosong'), findsOneWidget);
    },
  );
}
