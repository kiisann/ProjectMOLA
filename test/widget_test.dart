// Tes alur autentikasi. Server dan penyimpanan diganti tiruan, jadi tidak
// butuh internet dan tidak membuat data di server.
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
    final server = FakeServer((_) => loginOk);
    await pumpApp(tester, server, FakeTokenStorage());

    await tapButton(tester, 'Masuk');

    expect(find.text('Email wajib diisi.'), findsOneWidget);
    expect(find.text('Password wajib diisi.'), findsOneWidget);
    expect(server.requests, isEmpty);
  });

  testWidgets('login lalu logout', (tester) async {
    final storage = FakeTokenStorage();
    final server = FakeServer(
      (request) => request.path == '/login'
          ? loginOk
          : (200, {'success': true, 'message': 'Logout berhasil.'}),
    );
    await pumpApp(tester, server, storage);

    await fill(tester, 'login_email', ' budi@example.com ');
    await fill(tester, 'login_password', 'password123');
    await tapButton(tester, 'Masuk');

    expect(find.text('Katalog Produk'), findsOneWidget);
    expect(storage.token, '14|abc');
    expect(server.requests.where((r) => r.path == '/login').single.data, {
      'email': 'budi@example.com',
      'password': 'password123',
    });

    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(nameOnProfile(tester), 'Budi Santoso');

    await tester.tap(find.byTooltip('Logout'));
    await tester.pumpAndSettle();

    expect(find.text('Masuk ke akunmu'), findsOneWidget);
    expect(storage.token, isNull);
    expect(server.requests.last.headers['Authorization'], 'Bearer 14|abc');
  });

  testWidgets('error server tampil, lalu bisa dicoba lagi', (tester) async {
    var attempts = 0;
    final server = FakeServer((_) {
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
    });
    await pumpApp(tester, server, FakeTokenStorage());

    await fill(tester, 'login_email', 'budi@example.com');
    await fill(tester, 'login_password', 'salah');
    await tapButton(tester, 'Masuk');
    expect(find.text('Email atau password tidak sesuai.'), findsOneWidget);

    // Hanya password yang diperbaiki; error pada email harus ikut hilang.
    await fill(tester, 'login_password', 'password123');
    expect(find.text('Email atau password tidak sesuai.'), findsNothing);
    await tapButton(tester, 'Masuk');

    expect(find.text('Katalog Produk'), findsOneWidget);
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(nameOnProfile(tester), 'Budi Santoso');
  });

  testWidgets('register kembali ke login dengan email terisi', (tester) async {
    final server = FakeServer((_) => (201, {'success': true}));
    await pumpApp(tester, server, FakeTokenStorage());

    await tester.tap(find.text('Belum punya akun? Daftar'));
    await tester.pumpAndSettle();
    await fill(tester, 'register_name', 'Budi Santoso');
    await fill(tester, 'register_email', 'budi@example.com');
    await fill(tester, 'register_password', 'password123');
    await fill(tester, 'register_password_confirmation', 'password123');
    await tapButton(tester, 'Daftar');

    expect(find.text('Registrasi berhasil. Silakan login.'), findsOneWidget);
    expect(find.text('budi@example.com'), findsOneWidget);
    expect(server.requests.single.data, {
      'name': 'Budi Santoso',
      'email': 'budi@example.com',
      'password': 'password123',
      'password_confirmation': 'password123',
    });
  });

  testWidgets('token tersimpan langsung masuk', (tester) async {
    final server = FakeServer(
      (_) => (
        200,
        {
          'success': true,
          'data': {'user': user},
        },
      ),
    );
    await pumpApp(tester, server, FakeTokenStorage('14|abc'));

    expect(find.text('Katalog Produk'), findsOneWidget);
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(nameOnProfile(tester), 'Budi Santoso');
  });

  testWidgets('token ditolak kembali ke login', (tester) async {
    final storage = FakeTokenStorage('lama');
    final server = FakeServer((_) => (401, {'message': 'Unauthenticated.'}));
    await pumpApp(tester, server, storage);

    expect(find.text('Masuk ke akunmu'), findsOneWidget);
    expect(storage.token, isNull);
  });

  testWidgets('tanpa internet token disimpan dan bisa diulang', (tester) async {
    var online = false;
    final storage = FakeTokenStorage('14|abc');
    final server = FakeServer(
      (_) => online
          ? (
              200,
              {
                'success': true,
                'data': {'user': user},
              },
            )
          : null,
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

  testWidgets('splash menampilkan versi lalu pindah ke login', (tester) async {
    final server = FakeServer((_) => loginOk);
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
    expect(find.text('Masuk ke akunmu'), findsNothing);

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
    expect(find.text('Masuk ke akunmu'), findsOneWidget);
    // Tanpa token, sesi tidak perlu diperiksa ke server.
    expect(server.requests, isEmpty);
  });

  testWidgets('versi terlalu lama diminta update tanpa cek sesi', (
    tester,
  ) async {
    final server = FakeServer(
      (_) => (
        200,
        {
          'success': true,
          'data': {'user': user},
        },
      ),
    );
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

  testWidgets('versi yang memenuhi batas minimum boleh lanjut', (tester) async {
    await pumpApp(
      tester,
      FakeServer((_) => loginOk),
      FakeTokenStorage(),
      minAppVersion: '1.0.0',
    );

    expect(find.text('Masuk ke akunmu'), findsOneWidget);
  });

  testWidgets('tanpa internet bisa keluar ke halaman login', (tester) async {
    final storage = FakeTokenStorage('14|abc');
    await pumpApp(tester, FakeServer((_) => null), storage);

    expect(find.text('Coba lagi'), findsOneWidget);
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();

    expect(find.text('Masuk ke akunmu'), findsOneWidget);
    expect(storage.token, isNull);
  });
}
