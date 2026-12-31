import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'config/app_theme.dart';
import 'cubits/auth_cubit.dart';
import 'cubits/auth_state.dart';
import 'cubits/connectivity_cubit.dart';
import 'cubits/laporan_cubit.dart';
import 'cubits/sensor_cubit.dart';
import 'cubits/theme_cubit.dart';
import 'pages/dashboard_page.dart';
import 'pages/login_page.dart';
import 'services/api_service.dart';
import 'services/local_db.dart';
import 'utils/helpers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final db = LocalDb.instance;

  final savedTheme = await ThemeCubit.loadSavedTheme(db);

  runApp(MyApp(api: ApiService(db: db), db: db, initialTheme: savedTheme));
}

class MyApp extends StatelessWidget {
  final ApiService api;
  final LocalDb db;
  final ThemeMode initialTheme;

  const MyApp({
    super.key,
    required this.api,
    required this.db,
    required this.initialTheme,
  });

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => ThemeCubit(db, initialTheme)),
        BlocProvider(create: (_) => ConnectivityCubit()..startMonitoring()),
        BlocProvider(create: (_) => AuthCubit(api)..checkLogin()),
        BlocProvider(create: (_) => SensorCubit(api: api, db: db)),
        BlocProvider(create: (_) => LaporanCubit(api: api, db: db)),
      ],

      child: MultiBlocListener(
        listeners: [
          BlocListener<AuthCubit, AuthState>(
            listenWhen: (previous, current) => current.message != null,
            listener: (context, state) {
              showMessage(state.message!, isError: state.isError);
            },
          ),
          BlocListener<ConnectivityCubit, bool>(
            listenWhen: (previous, current) => previous != current,
            listener: (context, isOnline) {
              if (isOnline) {
                context.read<AuthCubit>().checkLogin();
                context.read<SensorCubit>().fetchSensors();
                context.read<LaporanCubit>().fetchLaporan();
              } else {
                showMessage(
                  'Anda sedang offline, menampilkan data tersimpan',
                  isError: true,
                );
              }
            },
          ),
        ],


        child: BlocBuilder<ThemeCubit, ThemeMode>(
          builder: (context, themeMode) {
            return MaterialApp(
              title: 'AgriSense Mobile',
              debugShowCheckedModeBanner: false,
              scaffoldMessengerKey: messengerKey,
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: themeMode,
              home: BlocBuilder<AuthCubit, AuthState>(
                builder: (context, authState) {
                  if (authState.isChecking) {
                    return const Scaffold(
                      body: Center(child: CircularProgressIndicator()),
                    );
                  }
                  if (authState.user != null) {
                    return const DashboardPage();
                  }
                  return const LoginPage();
                },
              ),
            );
          },
        ),
      ),
    );
  }
}
