import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubits/connectivity_cubit.dart';
import '../cubits/laporan_cubit.dart';
import '../cubits/laporan_state.dart';
import '../cubits/sensor_cubit.dart';
import '../cubits/sensor_state.dart';
import '../utils/helpers.dart';

class ConnectionBanner extends StatelessWidget {
  const ConnectionBanner({super.key});

  DateTime? _latestSync(BuildContext context) {
    DateTime? sensorSync;
    final sensorState = context.watch<SensorCubit>().state;
    if (sensorState is SensorLoaded) sensorSync = sensorState.lastSync;
    if (sensorState is SensorLoading) sensorSync = sensorState.lastSync;
    if (sensorState is SensorError) sensorSync = sensorState.lastSync;

    DateTime? laporanSync;
    final laporanState = context.watch<LaporanCubit>().state;
    if (laporanState is LaporanLoaded) laporanSync = laporanState.lastSync;
    if (laporanState is LaporanLoading) laporanSync = laporanState.lastSync;
    if (laporanState is LaporanError) laporanSync = laporanState.lastSync;

    if (sensorSync == null) return laporanSync;
    if (laporanSync == null) return sensorSync;
    return sensorSync.isAfter(laporanSync) ? sensorSync : laporanSync;
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ConnectivityCubit, bool>(
      builder: (context, isOnline) {
        final lastSync = _latestSync(context);
        final syncText = lastSync != null ? formatTanggal(lastSync) : '-';

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          color: isOnline
              ? Colors.green.withValues(alpha: 0.14)
              : Colors.orange.withValues(alpha: 0.22),
          child: Row(
            children: [
              Icon(
                isOnline ? Icons.wifi : Icons.wifi_off,
                size: 16,
                color: isOnline ? Colors.green[700] : Colors.orange[800],
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isOnline
                      ? 'Online • Sinkron: $syncText'
                      : 'Mode Offline – menampilkan data tersimpan',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              if (!isOnline)
                Text(
                  syncText,
                  style: const TextStyle(fontSize: 11),
                ),
            ],
          ),
        );
      },
    );
  }
}
