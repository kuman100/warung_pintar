import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // <--- Wajib untuk Mode Offline
import 'package:intl/date_symbol_data_local.dart';
import 'firebase_options.dart';

// Import Screen & Theme
import 'screens/main_screen.dart';
import 'screens/login_screen.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Inisialisasi Firebase
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // 2. --- MENGAKTIFKAN MODE OFFLINE FIREBASE (ANTI MACET) ---
  // Menyimpan database ke memori lokal HP (Cache).
  // Saat internet mati, kasir tetap bisa jualan. Saat internet nyala, otomatis upload ke server.
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );

  // 3. Inisialisasi Format Tanggal Indonesia
  await initializeDateFormatting('id_ID', null);

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Home Cashier', // Nama aplikasi sudah disesuaikan
      // --- MENERAPKAN TEMA GLOBAL ---
      theme: ThemeData(
        useMaterial3: true,
        // Menggunakan warna dari AppTheme yang kita buat
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppTheme.primary,
          primary: AppTheme.primary,
          secondary: AppTheme.secondary,
          error: AppTheme.error,
          surface: AppTheme.surface,
        ),
        scaffoldBackgroundColor: AppTheme.background, // Background global
        // Gaya AppBar Global (Putih Bersih)
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: AppTheme.textPrimary, // Warna teks/ikon hitam
          elevation: 0,
          centerTitle: false,
        ),

        // Gaya Tombol Global (Agar tidak perlu setting style berulang-ulang)
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          ),
        ),
      ),

      // --- LOGIKA LOGIN (STREAM AUTH) ---
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          // 1. Sedang memuat status login
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          // 2. Jika User sudah login -> Masuk ke MainScreen (Menu Utama)
          if (snapshot.hasData) {
            return const MainScreen();
          }

          // 3. Jika belum login -> Masuk ke LoginScreen
          return const LoginScreen();
        },
      ),
    );
  }
}
