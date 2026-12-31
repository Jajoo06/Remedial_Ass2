import '../models/sensor.dart';

sealed class SensorState {}

class SensorInitial extends SensorState {}

class SensorLoading extends SensorState {
  final List<Sensor> cached;
  final DateTime? lastSync;
  SensorLoading({this.cached = const [], this.lastSync});
}

class SensorLoaded extends SensorState {
  final List<Sensor> sensors;
  final bool isOffline;
  final DateTime? lastSync;
  SensorLoaded(this.sensors, {this.isOffline = false, this.lastSync});
}

class SensorError extends SensorState {
  final String message;
  final int statusCode; // 0 = gagal terhubung ke server / timeout
  final List<Sensor> cached;
  final DateTime? lastSync;
  SensorError(
    this.message, {
    this.statusCode = 0,
    this.cached = const [],
    this.lastSync,
  });
}
