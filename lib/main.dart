import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'screens/home_screen.dart';
import 'screens/report_incident_screen.dart';
import 'screens/edit_station_screen.dart';
import 'screens/incident_list_screen.dart';
import 'screens/search_filter_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ElectionApp());
}

class ElectionApp extends StatelessWidget {
  const ElectionApp({Key? key}) : super(key: key);

  /// Safe error-handling builder for routes
  static Widget _safeBuilder(Widget Function() builder) {
    try {
      return builder();
    } catch (e) {
      debugPrint('Error building route: $e');
      return Scaffold(
        body: Center(
          child: Text('Error: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Try to init Firebase but don't block the app indefinitely.
    final Future<Object?> _initialization = Firebase.initializeApp()
        .then<Object?>((app) => app)
        .catchError((e) => e)
        .timeout(const Duration(seconds: 5), onTimeout: () => 'timeout');

    return FutureBuilder<Object?>(
      future: _initialization,
      builder: (context, snapshot) {
        // Show loading while Firebase initializes
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const MaterialApp(
            debugShowCheckedModeBanner: false,
            home: Scaffold(
              body: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 12),
                    Text('กำลังเริ่มต้นแอป...'),
                  ],
                ),
              ),
            ),
          );
        }

        // If init errored or timed out, continue in offline mode
        if (snapshot.hasError || snapshot.data == 'timeout') {
          debugPrint('Firebase init failed or timed out: ${snapshot.error ?? snapshot.data}');
        }

        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Election Watch',
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF1A3A6B),
            ),
            useMaterial3: true,
            fontFamily: 'Sarabun',
            inputDecorationTheme: const InputDecorationTheme(
              filled: true,
              fillColor: Color(0xFFF8F9FC),
            ),
          ),
          home: const HomeScreen(),
          routes: {
            '/report': (context) => _safeBuilder(() => const ReportIncidentScreen()),
            '/edit': (context) => _safeBuilder(() => const EditStationScreen()),
            '/list': (context) => _safeBuilder(() => const IncidentListScreen()),
            '/search': (context) => _safeBuilder(() => const SearchFilterScreen()),
          },
        );
      },
    );
  }
}