import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/theme.dart';
import 'screens/auth/login_screen.dart';
import 'screens/vendor_onboarding/vendor_login_page.dart';
import 'screens/vendor_onboarding/vendor_intro_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await Supabase.initialize(
    url: 'https://lwijsmfxjibarnqeefnp.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Imx3aWpzbWZ4amliYXJucWVlZm5wIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzIxODA2NzksImV4cCI6MjA4Nzc1NjY3OX0.134fVKQ9RgbXE-cT8YyFB8M26w8lejvGqfee-yshp98',
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Studio Rental App',
      theme: kIsWeb 
          ? ThemeData(
              useMaterial3: true,
              colorSchemeSeed: const Color(0xFF673AB7),
              brightness: Brightness.light,
            )
          : AppTheme.darkTheme,
      home: kIsWeb ? const VendorLoginPage() : const LoginScreen(),
    );
  }
}
