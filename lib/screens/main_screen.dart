import 'package:flutter/material.dart';

// Imports Theme & Screens
import '../theme/app_theme.dart';
import 'home_screen.dart';
import 'cashier_screen.dart';
import 'dashboard_screen.dart'; // Stok Barang
import 'history_screen.dart'; // Laporan

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;

  // Daftar Halaman (Urutan harus sesuai BottomNavigationBarItem)
  final List<Widget> _pages = [
    const HomeScreen(), // Index 0: Beranda
    const CashierScreen(), // Index 1: Kasir
    const DashboardScreen(), // Index 2: Stok Barang
    const HistoryScreen(), // Index 3: Laporan
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Menampilkan halaman sesuai index yang dipilih
      body: _pages[_selectedIndex],

      // Navigasi Bawah
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: _onItemTapped,
          type: BottomNavigationBarType
              .fixed, // Fixed agar label muncul semua (4 item)
          backgroundColor: Colors.white,
          selectedItemColor: AppTheme.primary, // Warna Biru saat aktif
          unselectedItemColor: Colors.grey, // Warna Abu saat tidak aktif
          showUnselectedLabels: true,
          selectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
          unselectedLabelStyle: const TextStyle(fontSize: 12),
          elevation: 0,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_filled),
              label: "Beranda",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.point_of_sale),
              label: "Kasir",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.inventory_2),
              label: "Stok",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.analytics),
              label: "Laporan",
            ),
          ],
        ),
      ),
    );
  }
}
