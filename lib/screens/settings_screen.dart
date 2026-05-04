import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:blue_thermal_printer/blue_thermal_printer.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // --- STATE UNTUK PROFIL TOKO ---
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  bool _isSavingProfile = false;

  // --- STATE UNTUK PRINTER BLUETOOTH ---
  BlueThermalPrinter bluetooth = BlueThermalPrinter.instance;
  List<BluetoothDevice> _devices = [];
  BluetoothDevice? _selectedDevice;
  bool _connected = false;
  bool _isConnecting = false;

  @override
  void initState() {
    super.initState();
    _loadShopProfile();
    _initBluetooth();
  }

  // 1. LOAD PROFIL TOKO DARI MEMORI HP
  Future<void> _loadShopProfile() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _nameController.text = prefs.getString('shop_name') ?? '';
      _addressController.text = prefs.getString('shop_address') ?? '';
    });
  }

  // 2. SIMPAN PROFIL TOKO KE MEMORI HP
  Future<void> _saveShopProfile() async {
    setState(() => _isSavingProfile = true);
    // Tutup keyboard
    FocusScope.of(context).unfocus();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('shop_name', _nameController.text.trim());
    await prefs.setString('shop_address', _addressController.text.trim());

    setState(() => _isSavingProfile = false);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Profil Toko Berhasil Disimpan!"),
          backgroundColor: AppTheme.success,
        ),
      );
    }
  }

  // 3. INISIALISASI BLUETOOTH
  Future<void> _initBluetooth() async {
    bool? isConnected = await bluetooth.isConnected;
    List<BluetoothDevice> devices = [];
    try {
      devices = await bluetooth.getBondedDevices();
    } on PlatformException {
      debugPrint("Gagal mendapatkan perangkat bluetooth.");
    }

    bluetooth.onStateChanged().listen((state) {
      switch (state) {
        case BlueThermalPrinter.CONNECTED:
          setState(() {
            _connected = true;
            _isConnecting = false;
          });
          break;
        case BlueThermalPrinter.DISCONNECTED:
          setState(() {
            _connected = false;
            _isConnecting = false;
          });
          break;
        default:
          break;
      }
    });

    if (!mounted) return;
    setState(() {
      _devices = devices;
      _connected = isConnected ?? false;
    });
  }

  // 4. KONEKSI KE PRINTER
  void _connectPrinter() {
    if (_selectedDevice == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Pilih perangkat printer dulu!"),
          backgroundColor: AppTheme.error,
        ),
      );
      return;
    }

    setState(() => _isConnecting = true);

    bluetooth.isConnected.then((isConnected) {
      if (isConnected == false) {
        bluetooth.connect(_selectedDevice!).catchError((error) {
          setState(() => _isConnecting = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Gagal menyambung ke Printer"),
              backgroundColor: AppTheme.error,
            ),
          );
        });
      } else {
        setState(() => _isConnecting = false);
      }
    });
  }

  // 5. PUTUSKAN KONEKSI
  void _disconnectPrinter() {
    bluetooth.disconnect();
    setState(() => _connected = false);
  }

  // 6. TEST PRINT
  Future<void> _testPrint() async {
    if ((await bluetooth.isConnected) == true) {
      bluetooth.printCustom("--- TEST PRINT ---", 1, 1);
      bluetooth.printCustom("Printer Berhasil Terhubung!", 0, 1);
      bluetooth.printCustom("Home Cashier Siap Digunakan", 0, 1);
      bluetooth.printNewLine();
      bluetooth.printNewLine();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Printer belum tersambung!"),
          backgroundColor: AppTheme.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text(
          "Pengaturan",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppTheme.textPrimary,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ==========================================
            // BAGIAN 1: PROFIL TOKO (NAMA & ALAMAT)
            // ==========================================
            const Text(
              "Profil Toko",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: AppTheme.primary,
              ),
            ),
            const SizedBox(height: 10),
            Card(
              elevation: 0,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: Colors.grey.shade200),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    TextField(
                      controller: _nameController,
                      decoration: InputDecoration(
                        labelText: "Nama Toko (Akan cetak di Struk)",
                        prefixIcon: const Icon(
                          Icons.store,
                          color: AppTheme.primary,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 15),
                    TextField(
                      controller: _addressController,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: "Alamat / Slogan Toko",
                        prefixIcon: const Icon(
                          Icons.location_on,
                          color: AppTheme.primary,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 45,
                      child: ElevatedButton.icon(
                        onPressed: _isSavingProfile ? null : _saveShopProfile,
                        icon: const Icon(Icons.save, color: Colors.white),
                        label: _isSavingProfile
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text(
                                "SIMPAN PROFIL",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 30),

            // ==========================================
            // BAGIAN 2: KONEKSI PRINTER BLUETOOTH
            // ==========================================
            const Text(
              "Pengaturan Printer Thermal",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: AppTheme.primary,
              ),
            ),
            const SizedBox(height: 10),
            Card(
              elevation: 0,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: Colors.grey.shade200),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Status Koneksi
                    Row(
                      children: [
                        Icon(
                          _connected
                              ? Icons.bluetooth_connected
                              : Icons.bluetooth_disabled,
                          color: _connected ? AppTheme.success : Colors.red,
                          size: 30,
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "Status Printer",
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey,
                              ),
                            ),
                            Text(
                              _connected ? "TERHUBUNG" : "TIDAK TERHUBUNG",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: _connected
                                    ? AppTheme.success
                                    : Colors.red,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const Divider(height: 30),

                    // Dropdown Pilih Device
                    if (_devices.isEmpty)
                      const Text(
                        "Tidak ada perangkat Bluetooth yang pernah di-pairing. Lakukan pairing lewat pengaturan HP terlebih dahulu.",
                        style: TextStyle(color: Colors.grey, fontSize: 12),
                      )
                    else
                      DropdownButtonFormField<BluetoothDevice>(
                        decoration: InputDecoration(
                          labelText: "Pilih Perangkat Printer",
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                        ),
                        items: _devices
                            .map(
                              (device) => DropdownMenuItem(
                                value: device,
                                child: Text(device.name ?? "Unknown Device"),
                              ),
                            )
                            .toList(),
                        onChanged: _connected
                            ? null
                            : (device) =>
                                  setState(() => _selectedDevice = device),
                        value: _selectedDevice,
                      ),

                    const SizedBox(height: 20),

                    // Tombol Connect / Disconnect
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _isConnecting
                                ? null
                                : (_connected
                                      ? _disconnectPrinter
                                      : _connectPrinter),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _connected
                                  ? Colors.red
                                  : AppTheme.success,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: _isConnecting
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(
                                    _connected
                                        ? "PUTUSKAN KONEKSI"
                                        : "SAMBUNGKAN",
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                        ),
                        if (_connected) ...[
                          const SizedBox(width: 10),
                          // Tombol Test Print (Hanya muncul kalau connect)
                          ElevatedButton(
                            onPressed: _testPrint,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue.shade100,
                              foregroundColor: AppTheme.primary,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: const Icon(Icons.print),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 15),
                    const Text(
                      "*Catatan: Pastikan Anda sudah melakukan 'Pairing' printer thermal di pengaturan Bluetooth HP Anda sebelum mencarinya di sini.",
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
