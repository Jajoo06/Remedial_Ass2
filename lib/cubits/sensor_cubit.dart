import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/sensor.dart';
import '../services/api_service.dart';
import '../services/local_db.dart';
import 'sensor_state.dart';

class SensorCubit extends Cubit<SensorState> {
  final ApiService api;
  final LocalDb db;

  SensorCubit({ApiService? api, LocalDb? db})
      : api = api ?? ApiService(),
        db = db ?? LocalDb.instance,
        super(SensorInitial());

  Future<void> fetchSensors() async {
    final cached = await db.getSensor();
    final lastSync = await db.getLastSync();
    emit(SensorLoading(cached: cached, lastSync: lastSync));
    try {
      final sensors = await api.getSensors();
      final now = DateTime.now();
      await db.saveSensor(sensors);
      await db.saveLastSync(now);
      emit(SensorLoaded(sensors, lastSync: now));
    } on ApiException catch (e) {
      emit(SensorError(
        e.message,
        statusCode: e.statusCode,
        cached: cached,
        lastSync: lastSync,
      ));
    } catch (e) {
      emit(SensorError(
        'Gagal terhubung ke server',
        cached: cached,
        lastSync: lastSync,
      ));
    }
  }

  Future<bool> createSensor({
    required String namaSensor,
    required String jenisSensor,
    required String lokasiLahan,
    String? deskripsi,
    int? ambangBatas,
  }) async {
    try {
      await api.createSensor(
        namaSensor: namaSensor,
        jenisSensor: jenisSensor,
        lokasiLahan: lokasiLahan,
        deskripsi: deskripsi,
        ambangBatas: ambangBatas,
      );
      await fetchSensors();
      return true;
    } on ApiException catch (e) {
      final cached = await db.getSensor();
      emit(SensorError(e.message, statusCode: e.statusCode, cached: cached));
      return false;
    }
  }

  Future<bool> updateSensor(
    int id, {
    required String namaSensor,
    required String jenisSensor,
    required String lokasiLahan,
    String? deskripsi,
    int? ambangBatas,
  }) async {
    try {
      final updated = await api.updateSensor(
        id,
        namaSensor: namaSensor,
        jenisSensor: jenisSensor,
        lokasiLahan: lokasiLahan,
        deskripsi: deskripsi,
        ambangBatas: ambangBatas,
      );
      await db.updateSensor(updated);
      await fetchSensors();
      return true;
    } on ApiException catch (e) {
      final cached = await db.getSensor();
      emit(SensorError(e.message, statusCode: e.statusCode, cached: cached));
      return false;
    }
  }

  Future<bool> deleteSensor(int id) async {
    try {
      await api.deleteSensor(id);
      await db.deleteSensor(id);
      await fetchSensors();
      return true;
    } on ApiException catch (e) {
      final cached = await db.getSensor();
      emit(SensorError(e.message, statusCode: e.statusCode, cached: cached));
      return false;
    }
  }
}
