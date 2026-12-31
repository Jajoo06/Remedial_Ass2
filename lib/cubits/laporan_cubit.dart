import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/laporan.dart';
import '../models/upload_file.dart';
import '../services/api_service.dart';
import '../services/local_db.dart';
import 'laporan_state.dart';

class LaporanCubit extends Cubit<LaporanState> {
  final ApiService api;
  final LocalDb db;

  LaporanCubit({ApiService? api, LocalDb? db})
      : api = api ?? ApiService(),
        db = db ?? LocalDb.instance,
        super(LaporanInitial());

  Future<void> fetchLaporan() async {
    final cached = await db.getLaporan();
    final lastSync = await db.getLastSync();
    emit(LaporanLoading(cached: cached, lastSync: lastSync));
    try {
      final list = await api.getLaporan();
      final now = DateTime.now();
      await db.saveLaporan(list);
      await db.saveLastSync(now);
      emit(LaporanLoaded(list, lastSync: now));
    } on ApiException catch (e) {
      emit(LaporanError(
        e.message,
        statusCode: e.statusCode,
        cached: cached,
        lastSync: lastSync,
      ));
    } catch (e) {
      emit(LaporanError(
        'Gagal terhubung ke server',
        cached: cached,
        lastSync: lastSync,
      ));
    }
  }

  Future<bool> createLaporan({
    required int sensorId,
    required String deskripsiLaporan,
    UploadFile? file,
  }) async {
    try {
      await api.createLaporan(
        sensorId: sensorId,
        deskripsiLaporan: deskripsiLaporan,
        file: file,
      );
      await fetchLaporan();
      return true;
    } on ApiException catch (e) {
      final cached = await db.getLaporan();
      final lastSync = await db.getLastSync();
      emit(LaporanError(
        e.message,
        statusCode: e.statusCode,
        cached: cached,
        lastSync: lastSync,
      ));
      return false;
    }
  }

  Future<bool> updateLaporan(
    int id, {
    required int sensorId,
    required String deskripsiLaporan,
    UploadFile? file,
  }) async {
    try {
      await api.updateLaporan(
        id,
        sensorId: sensorId,
        deskripsiLaporan: deskripsiLaporan,
        file: file,
      );
      await fetchLaporan();
      return true;
    } on ApiException catch (e) {
      final cached = await db.getLaporan();
      final lastSync = await db.getLastSync();
      emit(LaporanError(
        e.message,
        statusCode: e.statusCode,
        cached: cached,
        lastSync: lastSync,
      ));
      return false;
    }
  }

  Future<bool> deleteLaporan(int id) async {
    try {
      await api.deleteLaporan(id);
      await db.deleteLaporan(id);
      await fetchLaporan();
      return true;
    } on ApiException catch (e) {
      final cached = await db.getLaporan();
      final lastSync = await db.getLastSync();
      emit(LaporanError(
        e.message,
        statusCode: e.statusCode,
        cached: cached,
        lastSync: lastSync,
      ));
      return false;
    }
  }
}
