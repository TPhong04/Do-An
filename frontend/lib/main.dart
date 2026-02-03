// ignore_for_file: unused_import

import 'package:flutter/material.dart';
import 'pages/login_screen.dart';
import 'pages/home_screen.dart';
import 'services/auth_service.dart';
import 'services/api_service.dart';
import 'services/realtime_service.dart';
import 'widgets/app_notification.dart';
import 'services/theme_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await ApiService.init();
  await RealtimeService.init();
  await ThemeService.init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeService.themeMode,
      builder: (_, mode, __) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Cửa hàng Đồng hồ',
          navigatorKey: AppNotificationService.navigatorKey,
          theme: ThemeData(
            brightness: Brightness.light,
            primaryColor: Colors.blue,
            scaffoldBackgroundColor: Colors.white,
            appBarTheme: const AppBarTheme(
              backgroundColor: Colors.white,
              elevation: 1,
              iconTheme: IconThemeData(color: Colors.blue),
              titleTextStyle: TextStyle(
                color: Colors.blue,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            colorScheme: ColorScheme.fromSwatch().copyWith(
              secondary: Colors.blue,
              primary: Colors.blue,
            ),
            cardColor: Colors.white,
            dividerColor: const Color(0xFFE0E0E0),
            iconTheme: const IconThemeData(color: Colors.blue),
          ),
          darkTheme: ThemeData(
            brightness: Brightness.light,
            scaffoldBackgroundColor: Colors.white,
            primaryColor: Colors.blue,
            appBarTheme: const AppBarTheme(
              backgroundColor: Colors.white,
              elevation: 1,
              iconTheme: IconThemeData(color: Colors.blue),
              titleTextStyle: TextStyle(
                color: Colors.blue,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            colorScheme: ColorScheme.fromSwatch().copyWith(
              secondary: Colors.blue,
              primary: Colors.blue,
              surface: Colors.white,
            ),
            cardColor: Colors.white,
            dividerColor: const Color(0xFFE0E0E0),
            iconTheme: const IconThemeData(color: Colors.blue),
          ),
          themeMode: mode,
          home: const HomeScreen(),
        );
      },
    );
  }
}
