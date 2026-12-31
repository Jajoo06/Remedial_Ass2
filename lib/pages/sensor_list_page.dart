import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubits/auth_cubit.dart';
import '../cubits/sensor_cubit.dart';
import '../cubits/sensor_state.dart';
import '../cubits/theme_cubit.dart';
import '../models/sensor.dart';
import '../widgets/connection_banner.dart';
import 'sensor_detail_page.dart';
import 'sensor_form_page.dart';

class SensorListPage extends StatefulWidget {
  final bool showAppBar;

  const SensorListPage({super.key, this.showAppBar = true});

  @override
  State<SensorListPage> createState() => _SensorListPageState();
}

class _SensorListPageState extends State<SensorListPage> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    context.read<SensorCubit>().fetchSensors();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Sensor> _filter(List<Sensor> list) {
    if (_query.isEmpty) return list;
    final q = _query.toLowerCase();
    return list.where((s) {
      return s.namaSensor.toLowerCase().contains(q) ||
          s.jenisSensor.toLowerCase().contains(q) ||
          s.lokasiLahan.toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthCubit>().state.user;
    final isAdmin = user?.role == 'admin';

    return Scaffold(
      appBar: widget.showAppBar
          ? AppBar(
              title: const Text('Daftar Sensor'),
              actions: [
                BlocBuilder<ThemeCubit, ThemeMode>(
                  builder: (context, themeMode) {
                    final isDark = themeMode == ThemeMode.dark;
                    return IconButton(
                      icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode),
                      tooltip: isDark ? 'Mode Terang' : 'Mode Gelap',
                      onPressed: () =>
                          context.read<ThemeCubit>().toggleTheme(),
                    );
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.logout),
                  tooltip: 'Logout',
                  onPressed: () => context.read<AuthCubit>().logout(),
                ),
              ],
            )
          : null,
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SensorFormPage()),
                );
              },
              icon: const Icon(Icons.add),
              label: const Text('Tambah Sensor'),
            )
          : null,
      body: Column(
        children: [
          const ConnectionBanner(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Cari nama sensor, jenis, atau lokasi...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                isDense: true,
              ),
              onChanged: (val) => setState(() => _query = val.trim()),
            ),
          ),
          Expanded(
            child: BlocConsumer<SensorCubit, SensorState>(
              listener: (context, state) {
                if (state is SensorError && state.statusCode == 403) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(state.message)),
                  );
                }
              },
              builder: (context, state) {
                List<Sensor> items = [];
                if (state is SensorLoaded) {
                  items = state.sensors;
                } else if (state is SensorLoading) {
                  items = state.cached;
                } else if (state is SensorError) {
                  items = state.cached;
                }

                if (state is SensorLoading && items.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (state is SensorError && items.isEmpty) {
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
                                context.read<SensorCubit>().fetchSensors(),
                            child: const Text('Coba Lagi'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final filtered = _filter(items);
                if (filtered.isEmpty) {
                  return RefreshIndicator(
                    onRefresh: () =>
                        context.read<SensorCubit>().fetchSensors(),
                    child: ListView(
                      children: const [
                        SizedBox(height: 120),
                        Center(child: Text('Belum ada data sensor')),
                      ],
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () => context.read<SensorCubit>().fetchSensors(),
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final sensor = filtered[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          title: Text(
                            sensor.namaSensor,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 4),
                              Text('Jenis: ${sensor.jenisSensor}'),
                              Text('Lokasi: ${sensor.lokasiLahan}'),
                              Text(
                                'Ambang Batas: ${sensor.ambangBatas?.toString() ?? '-'}',
                              ),
                            ],
                          ),
                          isThreeLine: true,
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    SensorDetailPage(sensor: sensor),
                              ),
                            );
                          },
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
