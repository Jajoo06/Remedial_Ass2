import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubits/auth_cubit.dart';
import '../cubits/laporan_cubit.dart';
import '../cubits/laporan_state.dart';
import '../cubits/sensor_cubit.dart';
import '../cubits/sensor_state.dart';
import '../cubits/theme_cubit.dart';
import '../models/laporan.dart';
import '../utils/helpers.dart';
import '../widgets/connection_banner.dart';
import 'laporan_list_page.dart';
import 'sensor_list_page.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    context.read<SensorCubit>().fetchSensors();
    context.read<LaporanCubit>().fetchLaporan();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthCubit>().state.user;
    final isAdmin = user?.role == 'admin';

    final pages = [
      _DashboardTab(
        isAdmin: isAdmin,
        userId: user?.id ?? 0,
        userName: user?.name ?? 'Pengguna',
      ),
      const SensorListPage(showAppBar: false),
      const LaporanListPage(),
      const _ProfilTab(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'AgriSense – Monitoring Sensor Pertanian Kabupaten Bandung',
          style: TextStyle(fontSize: 15),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          BlocBuilder<ThemeCubit, ThemeMode>(
            builder: (context, themeMode) {
              final isDark = themeMode == ThemeMode.dark;
              return IconButton(
                icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode),
                tooltip: isDark ? 'Mode Terang' : 'Mode Gelap',
                onPressed: () => context.read<ThemeCubit>().toggleTheme(),
              );
            },
          ),
        ],
      ),
      body: pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        type: BottomNavigationBarType.fixed,
        onTap: (index) => setState(() => _currentIndex = index),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.sensors),
            label: 'Sensor',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.assignment),
            label: 'Laporan',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}

class _DashboardTab extends StatelessWidget {
  final bool isAdmin;
  final int userId;
  final String userName;

  const _DashboardTab({
    required this.isAdmin,
    required this.userId,
    required this.userName,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const ConnectionBanner(),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async {
              await Future.wait([
                context.read<SensorCubit>().fetchSensors(),
                context.read<LaporanCubit>().fetchLaporan(),
              ]);
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  margin: const EdgeInsets.only(bottom: 16),
                  child: ListTile(
                    leading: const CircleAvatar(
                      child: Icon(Icons.agriculture),
                    ),
                    title: Text(
                      'Halo, $userName',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(isAdmin ? 'Administrator' : 'Petani'),
                  ),
                ),
                if (isAdmin) ...[
                  Row(
                    children: [
                      Expanded(
                        child: BlocBuilder<SensorCubit, SensorState>(
                          builder: (context, state) {
                            int count = 0;
                            if (state is SensorLoaded) {
                              count = state.sensors.length;
                            } else if (state is SensorLoading) {
                              count = state.cached.length;
                            } else if (state is SensorError) {
                              count = state.cached.length;
                            }
                            return Card(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(Icons.sensors, size: 28),
                                    const SizedBox(height: 8),
                                    Text(
                                      '$count',
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineMedium
                                          ?.copyWith(
                                              fontWeight: FontWeight.bold),
                                    ),
                                    const Text('Sensor'),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: BlocBuilder<LaporanCubit, LaporanState>(
                          builder: (context, state) {
                            int count = 0;
                            if (state is LaporanLoaded) {
                              count = state.laporan.length;
                            } else if (state is LaporanLoading) {
                              count = state.cached.length;
                            } else if (state is LaporanError) {
                              count = state.cached.length;
                            }
                            return Card(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(Icons.assignment, size: 28),
                                    const SizedBox(height: 8),
                                    Text(
                                      '$count',
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineMedium
                                          ?.copyWith(
                                              fontWeight: FontWeight.bold),
                                    ),
                                    const Text('Laporan'),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Laporan Terbaru',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 8),
                  BlocBuilder<LaporanCubit, LaporanState>(
                    builder: (context, state) {
                      List<Laporan> list = [];
                      if (state is LaporanLoaded) list = state.laporan;
                      if (state is LaporanLoading) list = state.cached;
                      if (state is LaporanError) list = state.cached;

                      if (list.isEmpty) {
                        return const Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Center(child: Text('Belum ada laporan masuk')),
                        );
                      }

                      return Column(
                        children: list.take(5).map((item) {
                          final createdAt = DateTime.tryParse(item.createdAt);
                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: ListTile(
                              title: Text(
                                item.sensor?.namaSensor ??
                                    'Sensor #${item.sensorId}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (item.user != null)
                                    Text('Petani: ${item.user!.name}'),
                                  if (item.sensor?.lokasiLahan.isNotEmpty ==
                                      true)
                                    Text(item.sensor!.lokasiLahan),
                                  Text(item.deskripsiLaporan),
                                  Text(
                                    createdAt != null
                                        ? formatTanggal(createdAt)
                                        : item.createdAt,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      );
                    },
                  ),
                ] else ...[
                  Text(
                    'Laporan Saya',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 8),
                  BlocBuilder<LaporanCubit, LaporanState>(
                    builder: (context, state) {
                      List<Laporan> list = [];
                      if (state is LaporanLoaded) list = state.laporan;
                      if (state is LaporanLoading) list = state.cached;
                      if (state is LaporanError) list = state.cached;

                      final mine =
                          list.where((l) => l.userId == userId).toList();
                      if (mine.isEmpty) {
                        return const Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Center(
                            child: Text('Belum ada laporan milik Anda'),
                          ),
                        );
                      }

                      return Column(
                        children: mine.map((item) {
                          final createdAt = DateTime.tryParse(item.createdAt);
                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: ListTile(
                              title: Text(
                                item.sensor?.namaSensor ??
                                    'Sensor #${item.sensorId}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (item.sensor?.lokasiLahan.isNotEmpty ==
                                      true)
                                    Text(item.sensor!.lokasiLahan),
                                  Text(item.deskripsiLaporan),
                                  Text(
                                    createdAt != null
                                        ? formatTanggal(createdAt)
                                        : item.createdAt,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                              trailing: item.fileUrl != null &&
                                      item.fileUrl!.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.open_in_new),
                                      tooltip: 'Lihat Bukti',
                                      onPressed: () => openUrl(item.fileUrl!),
                                    )
                                  : null,
                            ),
                          );
                        }).toList(),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ProfilTab extends StatelessWidget {
  const _ProfilTab();

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthCubit>().state.user;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ListTile(
          leading: const Icon(Icons.person),
          title: Text(user?.name ?? '-'),
          subtitle: Text('${user?.email ?? '-'} (${user?.role ?? '-'})'),
        ),
        const Divider(),
        BlocBuilder<ThemeCubit, ThemeMode>(
          builder: (context, themeMode) {
            final isDark = themeMode == ThemeMode.dark;
            return SwitchListTile(
              title: const Text('Mode Gelap'),
              value: isDark,
              onChanged: (_) => context.read<ThemeCubit>().toggleTheme(),
            );
          },
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: () => context.read<AuthCubit>().logout(),
          icon: const Icon(Icons.logout),
          label: const Text('Logout'),
        ),
      ],
    );
  }
}
