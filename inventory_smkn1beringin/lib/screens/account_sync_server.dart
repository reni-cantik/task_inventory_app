import 'dart:convert';
import 'dart:io';

// ======================================================
// PENGATURAN SERVER
// ======================================================

const int serverPort = 4545;

// File penyimpanan akun di folder utama project.
final File accountFile = File('accounts.json');

// ======================================================
// MENGATUR CORS
// ======================================================

void setCorsHeaders(HttpResponse response) {
  response.headers.set('Access-Control-Allow-Origin', '*');

  response.headers.set(
    'Access-Control-Allow-Methods',
    'GET, POST, PUT, OPTIONS',
  );

  response.headers.set('Access-Control-Allow-Headers', 'Content-Type');
}

// ======================================================
// MENGIRIM RESPONS JSON
// ======================================================

Future<void> sendJson(HttpRequest request, int statusCode, dynamic data) async {
  final response = request.response;

  response.statusCode = statusCode;
  response.headers.contentType = ContentType.json;

  setCorsHeaders(response);

  response.write(jsonEncode(data));
  await response.close();
}

// ======================================================
// MEMBACA DATA JSON
// ======================================================

Future<Map<String, dynamic>> readJsonBody(HttpRequest request) async {
  final body = await utf8.decoder.bind(request).join();

  if (body.trim().isEmpty) {
    throw const FormatException('Data tidak boleh kosong.');
  }

  final decoded = jsonDecode(body);

  if (decoded is! Map) {
    throw const FormatException('Format JSON tidak valid.');
  }

  return Map<String, dynamic>.from(decoded);
}

// ======================================================
// MEMUAT AKUN
// ======================================================

Future<List<Map<String, dynamic>>> loadAccounts() async {
  if (!await accountFile.exists()) {
    await accountFile.writeAsString('[]');
    return [];
  }

  final content = await accountFile.readAsString();

  if (content.trim().isEmpty) {
    return [];
  }

  final decoded = jsonDecode(content);

  if (decoded is! List) {
    throw const FormatException(
      'Format accounts.json harus berupa daftar akun.',
    );
  }

  return decoded
      .whereType<Map>()
      .map((item) => Map<String, dynamic>.from(item))
      .toList();
}

// ======================================================
// MENYIMPAN AKUN
// ======================================================

Future<void> saveAccounts(List<Map<String, dynamic>> accounts) async {
  final encoder = JsonEncoder.withIndent('  ');

  await accountFile.writeAsString(encoder.convert(accounts));
}

// ======================================================
// SERVER UTAMA
// ======================================================

Future<void> main() async {
  try {
    final accounts = await loadAccounts();

    final server = await HttpServer.bind(InternetAddress.anyIPv4, serverPort);

    print('================================');
    print('ACCOUNT SYNC SERVER BERHASIL');
    print('Server berjalan di port $serverPort');
    print('================================');

    print('Jumlah akun: ${accounts.length}');
    print('Penyimpanan: ${accountFile.absolute.path}');

    await for (final request in server) {
      try {
        final path = request.uri.path;
        final method = request.method;

        setCorsHeaders(request.response);

        // ==========================================
        // CORS OPTIONS
        // ==========================================

        if (method == 'OPTIONS') {
          request.response.statusCode = 204;
          await request.response.close();
          continue;
        }

        // ==========================================
        // TES KONEKSI SERVER
        // GET /health
        // ==========================================

        if (method == 'GET' && path == '/health') {
          await sendJson(request, 200, {
            'status': 'success',
            'message': 'Server aktif.',
          });

          continue;
        }

        // ==========================================
        // MENGAMBIL SEMUA AKUN
        // GET /accounts
        // ==========================================

        if (method == 'GET' && path == '/accounts') {
          await sendJson(request, 200, accounts);

          continue;
        }

        // ==========================================
        // REGISTRASI AKUN BARU
        // POST /accounts
        // ==========================================

        if (method == 'POST' && path == '/accounts') {
          final data = await readJsonBody(request);

          final username = data['username']?.toString().trim() ?? '';

          final password = data['password']?.toString() ?? '';

          final role = data['role']?.toString().trim() ?? '';

          if (username.isEmpty ||
              password.isEmpty ||
              !['Admin', 'User'].contains(role)) {
            await sendJson(request, 400, {
              'status': 'error',
              'message': 'Data akun tidak valid.',
            });

            continue;
          }

          final exists = accounts.any(
            (account) =>
                account['username'].toString().toLowerCase() ==
                username.toLowerCase(),
          );

          if (exists) {
            await sendJson(request, 409, {
              'status': 'error',
              'message': 'Username sudah digunakan.',
            });

            continue;
          }

          final newAccount = {
            'username': username,
            'password': password,
            'role': role,
            'approvalStatus': 'Menunggu',
          };

          accounts.add(newAccount);

          await saveAccounts(accounts);

          print('Akun baru terdaftar: $username');

          await sendJson(request, 200, {
            'status': 'success',
            'message': 'Registrasi berhasil.',
            'account': newAccount,
          });

          continue;
        }

        // ==========================================
        // PERSETUJUAN AKUN ADMIN
        // PUT /accounts
        // ==========================================

        if (method == 'PUT' && path == '/accounts') {
          final data = await readJsonBody(request);

          final username = data['username']?.toString().trim() ?? '';

          final approvalStatus =
              data['approvalStatus']?.toString().trim() ?? '';

          if (username.isEmpty ||
              !['Menunggu', 'Disetujui', 'Ditolak'].contains(approvalStatus)) {
            await sendJson(request, 400, {
              'status': 'error',
              'message': 'Data persetujuan tidak valid.',
            });

            continue;
          }

          final index = accounts.indexWhere(
            (account) =>
                account['username'].toString().toLowerCase() ==
                username.toLowerCase(),
          );

          if (index == -1) {
            await sendJson(request, 404, {
              'status': 'error',
              'message': 'Akun tidak ditemukan.',
            });

            continue;
          }

          accounts[index]['approvalStatus'] = approvalStatus;

          await saveAccounts(accounts);

          print(
            'Status akun $username diubah menjadi '
            '$approvalStatus',
          );

          await sendJson(request, 200, {
            'status': 'success',
            'message': 'Persetujuan akun berhasil diperbarui.',
          });

          continue;
        }

        // ==========================================
        // ALAMAT TIDAK DITEMUKAN
        // ==========================================

        await sendJson(request, 404, {
          'status': 'error',
          'message': 'Endpoint tidak ditemukan.',
        });
      } catch (e) {
        print('Kesalahan permintaan: $e');

        await sendJson(request, 500, {
          'status': 'error',
          'message': 'Terjadi kesalahan pada server.',
        });
      }
    }
  } catch (e) {
    print('SERVER GAGAL DIJALANKAN: $e');
  }
}
