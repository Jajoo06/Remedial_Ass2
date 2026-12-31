import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubits/auth_cubit.dart';
import '../cubits/sensor_cubit.dart';
import '../models/sensor.dart';
import 'sensor_form_page.dart';

class SensorDetailPage extends StatelessWidget {
  final Sensor sensor;

  const SensorDetailPage({super.key, required this.sensor});

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Sensor'),
        content: Text('Yakin ingin menghapus sensor "${sensor.namaSensor}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      final ok = await context.read<SensorCubit>().deleteSensor(sensor.id);
      if (ok && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sensor berhasil dihapus')),
        );
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthCubit>().state.user;
    final isAdmin = user?.role == 'admin';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Sensor'),
        actions: isAdmin
            ? [
                IconButton(
                  icon: const Icon(Icons.edit),
                  tooltip: 'Ubah',
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => SensorFormPage(sensor: sensor),
                      ),
                    );
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.delete),
                  tooltip: 'Hapus',
                  onPressed: () => _confirmDelete(context),
                ),
              ]
            : null,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _InfoRow(label: 'Nama Sensor', value: sensor.namaSensor),
          _InfoRow(label: 'Jenis Sensor', value: sensor.jenisSensor),
          _InfoRow(label: 'Lokasi Lahan', value: sensor.lokasiLahan),
          _InfoRow(
            label: 'Ambang Batas',
            value: sensor.ambangBatas?.toString() ?? '-',
          ),
          _InfoRow(
            label: 'Deskripsi',
            value: sensor.deskripsi?.isNotEmpty == true
                ? sensor.deskripsi!
                : '-',
          ),
          _InfoRow(label: 'Dibuat Pada', value: sensor.createdAt),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: Colors.grey,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const Divider(),
        ],
      ),
    );
  }
}
