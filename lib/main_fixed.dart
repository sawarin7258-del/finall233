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

  @override
  Widget build(BuildContext context) {
    // Initialize Firebase asynchronously without blocking 
    final Future<void> _fbInit = Firebase.initializeApp()
        .then((_) => Future.value())
        .catchError((_) => Future.value())
        .timeout(const Duration(seconds: 3), onTimeout: () => Future.value());

    return FutureBuilder<void>(
      future: _fbInit,
      builder: (context, snapshot) {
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

        if (snapshot.hasError) {
          debugPrint('Firebase init error: ${snapshot.error}');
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
          ),
          home: const HomeScreen(),
          routes: {
            '/report': (_) => const ReportIncidentScreen(),
            '/edit': (_) => const EditStationScreen(),
            '/list': (_) => const IncidentListScreen(),
            '/search': (_) => const SearchFilterScreen(),
          },
        );
      },
    );
  }
}
