// Tes fitur profil: tampil, edit, hapus foto, dan validasi unggah foto.
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:project_mola/app.dart';
import 'package:project_mola/core/config/api_config.dart';
import 'package:project_mola/core/network/api_client.dart';
import 'package:project_mola/core/utils/image_format.dart';
import 'package:project_mola/models/profile.dart';
import 'package:project_mola/repositories/auth_repository.dart';
import 'package:project_mola/repositories/profile_repository.dart';
import 'package:project_mola/services/auth_service.dart';
import 'package:project_mola/services/profile_service.dart';
import 'package:project_mola/viewmodels/profile_view_model.dart';
import 'package:project_mola/views/profile/profile_view.dart';
import 'package:provider/provider.dart';

import 'helpers/fakes.dart';

/// Byte awal file JPEG.
const _jpeg = [0xFF, 0xD8, 0xFF, 0xE0];

/// Server tiruan yang menyimpan profil, seperti `GET/PUT /profile`.
class ProfileServer {
  final Map<String, Object?> user = {
    'id': 14,
    'name': 'Budi Santoso',
    'email': 'budi@example.com',
    'phone': '081234567890',
    'role': 'customer',
  };

  final Map<String, Object?> profile = {
    'full_name': 'Budi Santoso',
    'gender': 'male',
    'birth_date': '1998-05-20',
    'avatar': 'avatars/budi.jpg',
    'address': 'Jl. Sudirman No. 10',
    'city': 'Bandar Lampung',
    'province': 'Lampung',
    'postal_code': '35111',
  };

  /// Diisi untuk meniru error validasi pada `PUT /profile`.
  Map<String, List<String>>? updateErrors;

  late final FakeServer fake = FakeServer(_handle);

  Map<String, Object?> get _profileBody => {
    'success': true,
    'message': 'Profil berhasil diambil.',
    'data': {'user': user, 'profile': profile},
  };

  FakeReply? _handle(RequestOptions request) {
    switch ((request.method, request.path)) {
      case ('GET', '/profile'):
        return (200, _profileBody);
      case ('PUT', '/profile'):
        if (updateErrors case final errors?) {
          return (
            422,
            {'message': errors.values.first.first, 'errors': errors},
          );
        }
        final data = request.data as Map<String, dynamic>;
        for (final entry in data.entries) {
          if (entry.key == 'name' || entry.key == 'phone') {
            user[entry.key] = entry.value;
          } else {
            profile[entry.key] = entry.value;
          }
        }
        // Respons tanpa data, supaya repository mengambil ulang profil.
        return (200, {'success': true, 'message': 'Profil diperbarui.'});
      case ('DELETE', '/profile/avatar'):
        profile['avatar'] = null;
        return (200, {'success': true, 'message': 'Foto dihapus.'});
      case ('POST', '/profile/avatar'):
        profile['avatar'] = 'avatars/baru.jpg';
        return (200, _profileBody);
    }
    return (200, {'success': true, 'data': <Object>[]});
  }
}

Future<void> openProfile(WidgetTester tester, ProfileServer server) async {
  await tester.pumpWidget(
    MyApp(
      tokenStorage: FakeTokenStorage('14|abc'),
      dio: Dio()..httpClientAdapter = server.fake,
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Profil'));
  await tester.pumpAndSettle();
}

/// Menggulir halaman yang sedang tampil sampai [finder] terlihat.
/// [delta] negatif untuk menggulir ke atas.
Future<void> scrollTo(
  WidgetTester tester,
  Finder finder, {
  double delta = 200,
}) async {
  await tester.scrollUntilVisible(
    finder,
    delta,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await scrollTo(tester, finder);
  await tester.tap(finder);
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

  test('path file server diubah menjadi URL storage', () {
    expect(
      ApiConfig.storageUrl('avatars/budi.jpg'),
      'https://mola.forloop.my.id/storage/avatars/budi.jpg',
    );
    expect(
      ApiConfig.storageUrl('https://cdn.test/a.jpg'),
      'https://cdn.test/a.jpg',
    );
  });

  test('Profile.fromJson menerima field kosong', () {
    final profile = Profile.fromJson({
      'full_name': '',
      'gender': 'female',
      'birth_date': '2000-01-31',
      'avatar': null,
    });
    expect(profile.fullName, isNull);
    expect(profile.gender, Gender.female);
    expect(profile.birthDate, DateTime(2000, 1, 31));
    expect(profile.hasAvatar, isFalse);
  });

  testWidgets('profil menampilkan data dari server', (tester) async {
    await openProfile(tester, ProfileServer());

    expect(find.text('081234567890'), findsOneWidget);
    expect(find.text('Laki-laki'), findsOneWidget);
    expect(find.text('20 Mei 1998'), findsOneWidget);
    final avatar = tester.widget<Image>(find.byType(Image)).image;
    expect(
      (avatar as NetworkImage).url,
      'https://mola.forloop.my.id/storage/avatars/budi.jpg',
    );
    await scrollTo(tester, find.text('Bandar Lampung'));
    expect(find.text('Bandar Lampung'), findsOneWidget);
  });

  testWidgets('edit profil tersimpan dan tampilan ikut berubah', (
    tester,
  ) async {
    final server = ProfileServer();
    await openProfile(tester, server);

    await tapVisible(tester, find.text('Edit Profil'));
    await tester.enterText(find.byKey(const Key('profile_name')), 'Budi Baru');
    await tester.enterText(find.byKey(const Key('profile_city')), ' Metro ');
    await tester.enterText(find.byKey(const Key('profile_address')), '');
    await tapVisible(tester, find.text('Simpan'));

    final update = server.fake.requests.singleWhere((r) => r.method == 'PUT');
    expect(update.data, {
      'name': 'Budi Baru',
      'phone': '081234567890',
      'full_name': 'Budi Santoso',
      'gender': 'male',
      'birth_date': '1998-05-20',
      'address': null,
      'city': 'Metro',
      'province': 'Lampung',
      'postal_code': '35111',
    });
    expect(find.text('Profil berhasil diperbarui.'), findsOneWidget);
    await scrollTo(
      tester,
      find.byKey(const Key('profile_header_name')),
      delta: -200,
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('profile_header_name'))).data,
      'Budi Baru',
    );
    await scrollTo(tester, find.text('Metro'));
    expect(find.text('Metro'), findsOneWidget);
  });

  testWidgets('error validasi server tampil di field', (tester) async {
    final server = ProfileServer()
      ..updateErrors = {
        'phone': ['Nomor telepon sudah digunakan.'],
      };
    await openProfile(tester, server);

    await tapVisible(tester, find.text('Edit Profil'));
    await tapVisible(tester, find.text('Simpan'));

    expect(find.text('Nomor telepon sudah digunakan.'), findsOneWidget);
    expect(find.text('Simpan'), findsOneWidget);
  });

  testWidgets('ikon edit di kartu profil langsung membuka halaman edit profil', (
    tester,
  ) async {
    await openProfile(tester, ProfileServer());

    await tester.tap(find.byTooltip('Edit profil'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('profile_name')), findsOneWidget);
    expect(find.text('Simpan'), findsOneWidget);
  });

  testWidgets('foto profil bisa dihapus', (tester) async {
    final server = ProfileServer();
    await openProfile(tester, server);

    await tester.tap(find.byTooltip('Ubah foto profil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus foto'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();

    expect(
      server.fake.requests.where(
        (r) => r.method == 'DELETE' && r.path == '/profile/avatar',
      ),
      hasLength(1),
    );
    expect(find.text('Foto profil berhasil dihapus.'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('avatar di katalog mengikuti foto profil dan membuka Profil', (
    tester,
  ) async {
    final server = ProfileServer();
    await tester.pumpWidget(
      MyApp(
        tokenStorage: FakeTokenStorage('14|abc'),
        dio: Dio()..httpClientAdapter = server.fake,
      ),
    );
    await tester.pumpAndSettle();

    Finder catalogAvatarImage() => find.descendant(
      of: find.byTooltip('Buka profil', skipOffstage: false),
      matching: find.byType(Image, skipOffstage: false),
    );
    final image = tester.widget<Image>(catalogAvatarImage()).image;
    expect(
      (image as NetworkImage).url,
      'https://mola.forloop.my.id/storage/avatars/budi.jpg',
    );

    // Avatar diketuk → pindah ke tab Profil.
    await tester.tap(find.byTooltip('Buka profil'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile_header_name')), findsOneWidget);

    // Foto dihapus di Profil → avatar katalog ikut menjadi inisial.
    await tester.tap(find.byTooltip('Ubah foto profil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus foto'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    expect(catalogAvatarImage(), findsNothing);
  });

  for (final (label, size, showsGreeting) in [
    ('HP tegak 360x640', const Size(360, 640), true),
    ('HP miring 640x360', const Size(640, 360), false),
  ]) {
    testWidgets('avatar katalog terlihat di $label', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MyApp(
          tokenStorage: FakeTokenStorage('14|abc'),
          dio: Dio()..httpClientAdapter = ProfileServer().fake,
        ),
      );
      await tester.pumpAndSettle();

      final avatar = tester.getRect(find.byTooltip('Buka profil'));
      expect((Offset.zero & size).contains(avatar.topLeft), isTrue);
      expect((Offset.zero & size).contains(avatar.bottomRight), isTrue);
      expect(
        find.text('Mau belanja apa hari ini?'),
        showsGreeting ? findsOneWidget : findsNothing,
      );
    });
  }

  group('unggah foto', () {
    late ProfileServer server;
    late ProfileViewModel viewModel;

    setUp(() {
      server = ProfileServer();
      final storage = FakeTokenStorage('14|abc');
      final api = ApiClient(
        tokenStorage: storage,
        dio: Dio()..httpClientAdapter = server.fake,
      );
      final auth = AuthRepository(
        service: AuthService(api),
        tokenStorage: storage,
      );
      viewModel = ProfileViewModel(
        repository: ProfileRepository(
          service: ProfileService(api),
          authRepository: auth,
        ),
        authRepository: auth,
      );
    });

    test('format dan ukuran dicek sebelum dikirim', () async {
      // GIF ditolak walaupun nama filenya tidak dipakai sama sekali.
      final gif = Uint8List.fromList('GIF89a'.codeUnits);
      expect(await viewModel.uploadAvatar(gif), isFalse);
      expect(viewModel.errorMessage, 'Format foto harus JPG, PNG, atau WEBP.');

      final bigJpeg = Uint8List(3 * 1024 * 1024)..setAll(0, _jpeg);
      expect(await viewModel.uploadAvatar(bigJpeg), isFalse);
      expect(viewModel.errorMessage, 'Ukuran foto maksimal 2 MB.');
      expect(server.fake.requests, isEmpty);
    });

    test('format dikenali dari isi file', () {
      expect(ImageFormat.detect(Uint8List.fromList(_jpeg)), ImageFormat.jpeg);
      expect(
        ImageFormat.detect(
          Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]),
        ),
        ImageFormat.png,
      );
      expect(
        ImageFormat.detect(
          Uint8List.fromList('RIFF\x00\x00\x00\x00WEBP'.codeUnits),
        ),
        ImageFormat.webp,
      );
      expect(ImageFormat.detect(Uint8List(0)), isNull);
    });

    test('foto dikirim sebagai form-data field avatar', () async {
      expect(await viewModel.uploadAvatar(Uint8List.fromList(_jpeg)), isTrue);

      final request = server.fake.requests.single;
      expect(request.path, '/profile/avatar');
      final part = (request.data as FormData).files.single;
      expect(part.key, 'avatar');
      expect(part.value.filename, 'avatar.jpg');
      expect(part.value.contentType.toString(), 'image/jpeg');
      expect(
        viewModel.profile.avatarUrl,
        'https://mola.forloop.my.id/storage/avatars/baru.jpg',
      );
    });
  });

  group('pratinjau foto profil', () {
    late Uint8List validPng;

    setUp(() {
      validPng = Uint8List.fromList(
        img.encodePng(img.Image(width: 4, height: 4)),
      );
    });

    Future<void> openProfileWithPicker(
      WidgetTester tester,
      ProfileServer server,
      AvatarPicker pickAvatar,
    ) async {
      final storage = FakeTokenStorage('14|abc');
      final api = ApiClient(
        tokenStorage: storage,
        dio: Dio()..httpClientAdapter = server.fake,
      );
      final auth = AuthRepository(
        service: AuthService(api),
        tokenStorage: storage,
      );
      await tester.runAsync(() => auth.restoreSession());
      final profileRepo = ProfileRepository(
        service: ProfileService(api),
        authRepository: auth,
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: auth),
            ChangeNotifierProvider.value(value: profileRepo),
          ],
          child: MaterialApp(home: ProfileView(pickAvatar: pickAvatar)),
        ),
      );
      await tester.pumpAndSettle();
    }

    Iterable<RequestOptions> avatarUploads(ProfileServer server) =>
        server.fake.requests.where(
          (r) => r.method == 'POST' && r.path == '/profile/avatar',
        );

    testWidgets('menampilkan pratinjau dulu dan Batal tidak mengunggah foto', (
      tester,
    ) async {
      final server = ProfileServer();
      await openProfileWithPicker(tester, server, (_) async => validPng);

      await tester.tap(find.byTooltip('Ubah foto profil'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pilih dari galeri'));
      await tester.pumpAndSettle();

      expect(find.text('Pratinjau Foto Profil'), findsOneWidget);
      expect(find.byKey(const Key('avatar_preview_image')), findsOneWidget);
      expect(avatarUploads(server), isEmpty);

      await tester.tap(find.widgetWithText(OutlinedButton, 'Batal'));
      await tester.pumpAndSettle();

      expect(find.text('Pratinjau Foto Profil'), findsNothing);
      expect(avatarUploads(server), isEmpty);
    });

    testWidgets('konfirmasi pratinjau mengunggah foto dan memperbarui profil', (
      tester,
    ) async {
      final server = ProfileServer();
      await openProfileWithPicker(tester, server, (_) async => validPng);

      await tester.tap(find.byTooltip('Ubah foto profil'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pilih dari galeri'));
      await tester.pumpAndSettle();

      expect(find.text('Pratinjau Foto Profil'), findsOneWidget);
      await tester.tap(find.text('Gunakan Foto'));
      await tester.pumpAndSettle();

      expect(avatarUploads(server), hasLength(1));
      expect(find.text('Foto profil berhasil diperbarui.'), findsOneWidget);
    });

    testWidgets('pilih foto lain membuka ulang pilihan tanpa mengunggah', (
      tester,
    ) async {
      final server = ProfileServer();
      var pickCount = 0;
      await openProfileWithPicker(tester, server, (_) async {
        pickCount++;
        return validPng;
      });

      await tester.tap(find.byTooltip('Ubah foto profil'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pilih dari galeri'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Pilih foto lain'));
      await tester.pumpAndSettle();

      expect(avatarUploads(server), isEmpty);
      expect(find.text('Pilih dari galeri'), findsOneWidget);

      await tester.tap(find.text('Pilih dari galeri'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gunakan Foto'));
      await tester.pumpAndSettle();

      expect(pickCount, 2);
      expect(avatarUploads(server), hasLength(1));
    });

    testWidgets('file tidak valid ditolak sebelum pratinjau tampil', (
      tester,
    ) async {
      final server = ProfileServer();
      final invalidGif = Uint8List.fromList('GIF89a'.codeUnits);
      await openProfileWithPicker(tester, server, (_) async => invalidGif);

      await tester.tap(find.byTooltip('Ubah foto profil'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pilih dari galeri'));
      await tester.pumpAndSettle();

      expect(find.text('Pratinjau Foto Profil'), findsNothing);
      expect(
        find.text('Format foto harus JPG, PNG, atau WEBP.'),
        findsOneWidget,
      );
      expect(avatarUploads(server), isEmpty);
    });
  });
}
