// Tiruan penyimpanan token dan server untuk tes, sehingga tes tidak butuh
// internet dan tidak membuat data di server.
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:project_mola/core/storage/token_storage.dart';

class FakeTokenStorage implements TokenStorage {
  FakeTokenStorage([this.token]);

  String? token;

  @override
  Future<String?> read() async => token;

  @override
  Future<void> save(String value) async => token = value;

  @override
  Future<void> clear() async => token = null;
}

typedef FakeReply = (int status, Map<String, dynamic> body);

class FakeServer implements HttpClientAdapter {
  FakeServer(this.handle);

  /// Mengembalikan null untuk meniru tidak ada koneksi.
  final FakeReply? Function(RequestOptions request) handle;

  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    // Dibaca sampai habis seperti server asli, supaya file upload ditutup.
    await requestStream?.drain<void>();
    final reply = handle(options);
    if (reply == null) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'offline',
      );
    }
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
