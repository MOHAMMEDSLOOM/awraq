import 'package:flutter/material.dart';
import 'data/awraq_database.dart';
import 'screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AwraqDatabase.instance.database;
  runApp(const AwraqApp());
}

class AwraqApp extends StatefulWidget {
  const AwraqApp({super.key});
  @override
  State<AwraqApp> createState() => _AwraqAppState();
}

class _AwraqAppState extends State<AwraqApp> {
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'أوراق', debugShowCheckedModeBanner: false,
    theme: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0B6B4F)), scaffoldBackgroundColor: const Color(0xFFF6F8F6), fontFamily: 'Roboto'),
    darkTheme: ThemeData(useMaterial3: true, brightness: Brightness.dark, colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0B6B4F), brightness: Brightness.dark)),
    home: const Directionality(textDirection: TextDirection.rtl, child: HomeScreen()),
  );
}
