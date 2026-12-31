import '../models/laporan.dart';

sealed class LaporanState {}

class LaporanInitial extends LaporanState {}

class LaporanLoading extends LaporanState {
  final List<Laporan> cached;
  final DateTime? lastSync;
  LaporanLoading({this.cached = const [], this.lastSync});
}

class LaporanLoaded extends LaporanState {
  final List<Laporan> laporan;
  final bool isOffline;
  final DateTime? lastSync;
  LaporanLoaded(this.laporan, {this.isOffline = false, this.lastSync});
}

class LaporanError extends LaporanState {
  final String message;
  final int statusCode; // 0 = gagal terhubung ke server / timeout
  final List<Laporan> cached;
  final DateTime? lastSync;
  LaporanError(
    this.message, {
    this.statusCode = 0,
    this.cached = const [],
    this.lastSync,
  });
}
