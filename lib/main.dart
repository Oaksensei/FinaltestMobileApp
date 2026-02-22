import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'constants/app_routes.dart';
import 'helpers/app_state.dart';
import 'screens/Report.dart';
import 'screens/EditStation.dart';
import 'screens/Home.dart';
import 'screens/List.dart';
import 'screens/Search.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
    Appstate.firebaseReady = true;
  } catch (_) {
    Appstate.firebaseReady = false;
  }
  runApp(const ElectionWatchApp());
}

class ElectionWatchApp extends StatelessWidget {
  const ElectionWatchApp({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.fromSeed(seedColor: Colors.indigo);
    return MaterialApp(
      title: 'Election Watch',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: colorScheme,
        scaffoldBackgroundColor: colorScheme.surface,
        cardTheme: CardThemeData(
          elevation: 2,
          margin: const EdgeInsets.symmetric(vertical: 6),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.25),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: colorScheme.primary, width: 1.4),
          ),
        ),
      ),
      initialRoute: Approutes.home,
      routes: {
        Approutes.home: (context) => const Homescreen(),
        Approutes.addIncident: (context) => const Addincidentreportscreen(),
        Approutes.editStation: (context) => const Addpollingstationscreen(),
        Approutes.incidentList: (context) => const Incidentlistscreen(),
        Approutes.searchFilter: (context) => const Searchfilterincidentscreen(),
      },
    );
  }
}
