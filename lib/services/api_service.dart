import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/laporan.dart';
import '../models/sensor.dart';
import '../models/upload_file.dart';
import '../models/user.dart';
import 'local_db.dart';


class ApiException implements Exception {
  final String message;
  final int statusCode; // 0 = tidak bisa terhubung / timeout

  ApiException(this.message, this.statusCode);

  @override
  String toString() => message;
}

class ApiService {
  static const Duration _timeout = Duration(seconds: 10);

  final http.Client client;
  final LocalDb db;

  ApiService({http.Client? client, LocalDb? db})
      : client = client ?? http.Client(),
        db = db ?? LocalDb.instance;

  Future<String?> getToken() => db.getToken();
  Future<void> removeToken() => db.clearSession();

  Uri _url(String path) => Uri.parse('${ApiConfig.baseUrl}$path');

  Future<Map<String, String>> _headers({bool withToken = true}) async {
    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };
    if (withToken) {
      final token = await getToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }
    return headers;
  }

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    try {
      return await request().timeout(_timeout);
    } on TimeoutException {
      throw ApiException('Gagal terhubung ke server (timeout 10 detik)', 0);
    } on SocketException {
      throw ApiException('Gagal terhubung ke server', 0);
    } catch (e) {
      throw ApiException('Gagal terhubung ke server: $e', 0);
    }
  }

  dynamic _handleResponse(http.Response res) {
    Map<String, dynamic>? body;
    try {
      final decoded = jsonDecode(res.body);
      if (decoded is Map<String, dynamic>) {
        body = decoded;
      }
    } catch (_) {}

    final serverMsg = body?['message']?.toString();

    switch (res.statusCode) {
      case 200:
      case 201:
        return jsonDecode(res.body);
      case 401:
        throw ApiException(
          serverMsg ?? 'Login gagal atau sesi habis',
          401,
        );
      case 403:
        throw ApiException(
          serverMsg ?? 'Anda tidak berhak melakukan aksi ini',
          403,
        );
      case 404:
        throw ApiException(
          serverMsg ?? 'Data tidak ditemukan',
          404,
        );
      case 409:
        throw ApiException(
          serverMsg ?? 'Email sudah terdaftar',
          409,
        );
      case 422:
        final errors = body?['errors'];
        String msg = serverMsg ?? 'Validasi gagal';
        if (errors is Map && errors.isNotEmpty) {
          final firstError = errors.values.first;
          if (firstError is List && firstError.isNotEmpty) {
            msg = firstError.first.toString();
          }
        }
        throw ApiException(msg, 422);
      default:
        throw ApiException(
          serverMsg ?? 'Terjadi kesalahan server (${res.statusCode})',
          res.statusCode,
        );
    }
  }


  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    final res = await _send(
      () async => client.post(
        _url('/register'),
        headers: await _headers(withToken: false),
        body: jsonEncode({
          'name': name,
          'email': email,
          'password': password,
          'password_confirmation': passwordConfirmation,
        }),
      ),
    );
    final data = _handleResponse(res) as Map<String, dynamic>;
    final token = data['token']?.toString() ?? '';
    final user = User.fromJson(data['user'] as Map<String, dynamic>);
    if (token.isNotEmpty) {
      await db.saveSession(token, user);
    }
    return {'token': token, 'user': user};
  }

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final res = await _send(
      () async => client.post(
        _url('/login'),
        headers: await _headers(withToken: false),
        body: jsonEncode({'email': email, 'password': password}),
      ),
    );
    final data = _handleResponse(res) as Map<String, dynamic>;
    final token = data['token']?.toString() ?? '';
    final user = User.fromJson(data['user'] as Map<String, dynamic>);
    if (token.isNotEmpty) {
      await db.saveSession(token, user);
    }
    return {'token': token, 'user': user};
  }

  Future<User> me() async {
    final res = await _send(
      () async => client.get(
        _url('/me'),
        headers: await _headers(),
      ),
    );
    final data = _handleResponse(res) as Map<String, dynamic>;
    final userMap =
        (data['user'] ?? data['data'] ?? data) as Map<String, dynamic>;
    return User.fromJson(userMap);
  }

  Future<void> logout() async {
    try {
      await _send(
        () async => client.post(
          _url('/logout'),
          headers: await _headers(),
        ),
      );
    } finally {
      await db.clearSession();
    }
  }


  Future<List<Sensor>> getSensors() async {
    final res = await _send(
      () async => client.get(
        _url('/sensor'),
        headers: await _headers(),
      ),
    );
    final decoded = _handleResponse(res);
    final List<dynamic> list =
        decoded is List ? decoded : (decoded['data'] as List<dynamic>? ?? []);
    return list
        .map((e) => Sensor.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Sensor> getSensorDetail(int id) async {
    final res = await _send(
      () async => client.get(
        _url('/sensor/$id'),
        headers: await _headers(),
      ),
    );
    final decoded = _handleResponse(res) as Map<String, dynamic>;
    final item = (decoded['data'] ?? decoded) as Map<String, dynamic>;
    return Sensor.fromJson(item);
  }

  Future<Sensor> createSensor({
    required String namaSensor,
    required String jenisSensor,
    required String lokasiLahan,
    String? deskripsi,
    int? ambangBatas,
  }) async {
    final res = await _send(
      () async => client.post(
        _url('/sensor'),
        headers: await _headers(),
        body: jsonEncode({
          'nama_sensor': namaSensor,
          'jenis_sensor': jenisSensor,
          'lokasi_lahan': lokasiLahan,
          if (deskripsi != null) 'deskripsi': deskripsi,
          if (ambangBatas != null) 'ambang_batas': ambangBatas,
        }),
      ),
    );
    final decoded = _handleResponse(res) as Map<String, dynamic>;
    final item = (decoded['data'] ?? decoded) as Map<String, dynamic>;
    return Sensor.fromJson(item);
  }

  Future<Sensor> updateSensor(
    int id, {
    required String namaSensor,
    required String jenisSensor,
    required String lokasiLahan,
    String? deskripsi,
    int? ambangBatas,
  }) async {
    final res = await _send(
      () async => client.patch(
        _url('/sensor/$id'),
        headers: await _headers(),
        body: jsonEncode({
          'nama_sensor': namaSensor,
          'jenis_sensor': jenisSensor,
          'lokasi_lahan': lokasiLahan,
          if (deskripsi != null) 'deskripsi': deskripsi,
          if (ambangBatas != null) 'ambang_batas': ambangBatas,
        }),
      ),
    );
    final decoded = _handleResponse(res) as Map<String, dynamic>;
    final item = (decoded['data'] ?? decoded) as Map<String, dynamic>;
    return Sensor.fromJson(item);
  }

  Future<void> deleteSensor(int id) async {
    final res = await _send(
      () async => client.delete(
        _url('/sensor/$id'),
        headers: await _headers(),
      ),
    );
    _handleResponse(res);
  }


  Future<List<Laporan>> getLaporan() async {
    final res = await _send(
      () async => client.get(
        _url('/laporan'),
        headers: await _headers(),
      ),
    );
    final decoded = _handleResponse(res);
    final List<dynamic> list =
        decoded is List ? decoded : (decoded['data'] as List<dynamic>? ?? []);
    return list
        .map((e) => Laporan.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Laporan> getLaporanDetail(int id) async {
    final res = await _send(
      () async => client.get(
        _url('/laporan/$id'),
        headers: await _headers(),
      ),
    );
    final decoded = _handleResponse(res) as Map<String, dynamic>;
    final item = (decoded['data'] ?? decoded) as Map<String, dynamic>;
    return Laporan.fromJson(item);
  }

  Future<Laporan> createLaporan({
    required int sensorId,
    required String deskripsiLaporan,
    UploadFile? file,
  }) async {
    final token = await getToken();
    final request = http.MultipartRequest('POST', _url('/laporan'));
    request.headers['Accept'] = 'application/json';
    if (token != null && token.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    request.fields['sensor_id'] = sensorId.toString();
    request.fields['deskripsi_laporan'] = deskripsiLaporan;
    if (file != null) {
      request.files.add(
        http.MultipartFile.fromBytes(
          'file_bukti',
          file.bytes,
          filename: file.name,
        ),
      );
    }

    final res = await _send(() async {
      final streamed = await client.send(request);
      return http.Response.fromStream(streamed);
    });
    final decoded = _handleResponse(res) as Map<String, dynamic>;
    final item = (decoded['data'] ?? decoded) as Map<String, dynamic>;
    return Laporan.fromJson(item);
  }

  Future<Laporan> updateLaporan(
    int id, {
    required int sensorId,
    required String deskripsiLaporan,
    UploadFile? file,
  }) async {
    final token = await getToken();
    final request = http.MultipartRequest('POST', _url('/laporan/$id'));
    request.headers['Accept'] = 'application/json';
    if (token != null && token.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    request.fields['_method'] = 'PATCH';
    request.fields['sensor_id'] = sensorId.toString();
    request.fields['deskripsi_laporan'] = deskripsiLaporan;
    if (file != null) {
      request.files.add(
        http.MultipartFile.fromBytes(
          'file_bukti',
          file.bytes,
          filename: file.name,
        ),
      );
    }

    final res = await _send(() async {
      final streamed = await client.send(request);
      return http.Response.fromStream(streamed);
    });
    final decoded = _handleResponse(res) as Map<String, dynamic>;
    final item = (decoded['data'] ?? decoded) as Map<String, dynamic>;
    return Laporan.fromJson(item);
  }

  Future<void> deleteLaporan(int id) async {
    final res = await _send(
      () async => client.delete(
        _url('/laporan/$id'),
        headers: await _headers(),
      ),
    );
    _handleResponse(res);
  }

  String laporanFileUrl(int id) => '${ApiConfig.baseUrl}/laporan/$id/file';
}
