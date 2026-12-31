import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubits/auth_cubit.dart';
import '../cubits/connectivity_cubit.dart';
import '../cubits/laporan_cubit.dart';
import '../cubits/laporan_state.dart';
import '../models/laporan.dart';
import '../utils/helpers.dart';
import '../widgets/connection_banner.dart';
import 'laporan_form_page.dart';

class LaporanListPage extends StatefulWidget {
  const LaporanListPage({super.key});

  @override
  State<LaporanListPage> createState() => _LaporanListPageState();
}

class _LaporanListPageState extends State<LaporanListPage> {
  bool _ensureOnline() {
    final isOnline = context.read<ConnectivityCubit>().state;
    if (!isOnline) {
      showMessage('Perubahan hanya dapat dilakukan saat online', isError: true);
      return false;
    }
    return true;
  }

  Future<void> _openCreateForm() async {
    if (!_ensureOnline()) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const LaporanFormPage()),
    );
  }

  Future<void> _openEditForm(Laporan item) async {
    if (!_ensureOnline()) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => LaporanFormPage(laporan: item)),
    );
  }

  Future<void> _confirmDelete(Laporan item) async {
    if (!_ensureOnline()) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Laporan'),
        content: const Text('Yakin ingin menghapus laporan ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final cubit = context.read<LaporanCubit>();
    final ok = await cubit.deleteLaporan(item.id);
    if (!mounted) return;

    if (ok) {
      showMessage('Laporan berhasil dihapus');
    } else {
      final state = cubit.state;
      if (state is LaporanError) {
        showMessage(state.message, isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthCubit>().state.user;
    final isAdmin = user?.role == 'admin';

    return Scaffold(
      floatingActionButton: !isAdmin
          ? FloatingActionButton.extended(
              onPressed: _openCreateForm,
              icon: const Icon(Icons.add),
              label: const Text('Kirim Laporan'),
            )
          : null,
      body: Column(
        children: [
          const ConnectionBanner(),
          Expanded(
            child: BlocConsumer<LaporanCubit, LaporanState>(
              listener: (context, state) {
                if (state is LaporanError && state.statusCode == 401) {
                  context.read<AuthCubit>().logout();
                } else if (state is LaporanError && state.statusCode == 403) {
                  showMessage(state.message, isError: true);
                }
              },
              builder: (context, state) {
                List<Laporan> items = [];
                if (state is LaporanLoaded) items = state.laporan;
                if (state is LaporanLoading) items = state.cached;
                if (state is LaporanError) items = state.cached;

                if (state is LaporanLoading && items.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (state is LaporanError && items.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.cloud_off, size: 48),
                          const SizedBox(height: 12),
                          Text(
                            state.message,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: () =>
                                context.read<LaporanCubit>().fetchLaporan(),
                            child: const Text('Coba Lagi'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                if (items.isEmpty) {
                  return RefreshIndicator(
                    onRefresh: () =>
                        context.read<LaporanCubit>().fetchLaporan(),
                    child: ListView(
                      children: const [
                        SizedBox(height: 120),
                        Center(child: Text('Belum ada data laporan')),
                      ],
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () => context.read<LaporanCubit>().fetchLaporan(),
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = items[index];
                      final isOwner = user != null && item.userId == user.id;
                      final hasFile =
                          item.fileUrl != null && item.fileUrl!.isNotEmpty;
                      final createdAt = DateTime.tryParse(item.createdAt);

                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.sensors, size: 20),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      item.sensor?.namaSensor ??
                                          'Sensor #${item.sensorId}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (isAdmin && item.user != null) ...[
                                const SizedBox(height: 4),
                                Text(
                                  'Petani: ${item.user!.name}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                              if (item.sensor?.lokasiLahan.isNotEmpty ==
                                  true) ...[
                                const SizedBox(height: 2),
                                Text(
                                  'Lokasi: ${item.sensor!.lokasiLahan}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                              const SizedBox(height: 8),
                              Text(item.deskripsiLaporan),
                              const SizedBox(height: 6),
                              Text(
                                createdAt != null
                                    ? formatTanggal(createdAt)
                                    : item.createdAt,
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(color: Colors.grey),
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  if (hasFile)
                                    OutlinedButton.icon(
                                      onPressed: () => openUrl(item.fileUrl!),
                                      icon: const Icon(
                                        Icons.open_in_new,
                                        size: 16,
                                      ),
                                      label: const Text('Lihat Bukti'),
                                    ),
                                  if (isOwner)
                                    OutlinedButton.icon(
                                      onPressed: () => _openEditForm(item),
                                      icon: const Icon(Icons.edit, size: 16),
                                      label: const Text('Ubah'),
                                    ),
                                  if (isOwner || isAdmin)
                                    OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: Colors.red,
                                      ),
                                      onPressed: () => _confirmDelete(item),
                                      icon: const Icon(Icons.delete, size: 16),
                                      label: const Text('Hapus'),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
