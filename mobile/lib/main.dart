import 'package:material_ui/material_ui.dart';
import 'screens/landing.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Urban Harvest Community',
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF059669),
      ),
      debugShowCheckedModeBanner: false,
      home: const Landing(),
    );
  }
}
