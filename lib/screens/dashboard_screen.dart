import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

// Imports
import '../models/product_model.dart';
import '../services/product_service.dart';
import '../theme/app_theme.dart';
import 'add_product_screen.dart';
import 'edit_product_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final ProductService _productService = ProductService();

  // State Filter
  String _searchQuery = "";
  String _selectedCategory = "Semua"; // Default tampilkan semua

  // Daftar Kategori (Tambahkan 'Semua' di awal)
  final List<String> _categories = [
    'Semua',
    'Sembako',
    'Minuman',
    'Makanan Ringan',
    'Es',
    'Sabun & Cuci',
    'Obat',
    'Lainnya',
  ];

  String formatRupiah(double number) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(number);
  }

  String formatDate(DateTime date) {
    return DateFormat('dd MMM yyyy').format(date);
  }

  Map<String, dynamic> _getExpiryStatus(ProductModel product) {
    if (product.batches.isEmpty)
      return {
        'color': Colors.grey,
        'text': 'Tanpa Data',
        'icon': Icons.help_outline,
      };
    var activeBatches = product.batches.where((b) => b.stock > 0).toList();
    if (activeBatches.isEmpty)
      return {
        'color': Colors.grey,
        'text': 'Stok Habis',
        'icon': Icons.remove_circle_outline,
      };
    activeBatches.sort((a, b) => a.expiredDate.compareTo(b.expiredDate));
    DateTime nearestExp = activeBatches.first.expiredDate;
    int daysDiff = nearestExp.difference(DateTime.now()).inDays;

    if (daysDiff < 0)
      return {
        'color': AppTheme.error,
        'text': 'SUDAH EXPIRED!',
        'icon': Icons.dangerous,
      };
    if (daysDiff < 90)
      return {
        'color': Colors.orange,
        'text': 'Exp: ${formatDate(nearestExp)}',
        'icon': Icons.warning_amber,
      };
    return {
      'color': AppTheme.success,
      'text': 'Exp: ${formatDate(nearestExp)}',
      'icon': Icons.check_circle,
    };
  }

  void _showRestockDialog(ProductModel product) {
    final qtyController = TextEditingController();
    final priceController = TextEditingController(
      text: product.buyPrice.toStringAsFixed(0),
    );
    DateTime selectedDate = DateTime.now().add(const Duration(days: 365));
    bool loading = false;
    double inputStok = 0;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.success.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.add_shopping_cart,
                      color: AppTheme.success,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    "Restok Barang",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      "Produk: ${product.name}",
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 20),
                    TextField(
                      controller: qtyController,
                      keyboardType: TextInputType.number,
                      autofocus: true,
                      onChanged: (val) => setDialogState(
                        () => inputStok = double.tryParse(val) ?? 0,
                      ),
                      decoration: InputDecoration(
                        labelText: "Jumlah Masuk",
                        suffixText: product.unit,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            "Total Stok:",
                            style: TextStyle(color: Colors.grey),
                          ),
                          Text(
                            "${product.stock} + ${inputStok.toInt()} = ${product.stock + inputStok}",
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    TextField(
                      controller: priceController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: "Harga Modal Baru",
                        prefixText: "Rp ",
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 15),
                    InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: selectedDate,
                          firstDate: DateTime.now(),
                          lastDate: DateTime(2100),
                          builder: (context, child) => Theme(
                            data: ThemeData.light().copyWith(
                              colorScheme: const ColorScheme.light(
                                primary: AppTheme.primary,
                              ),
                            ),
                            child: child!,
                          ),
                        );
                        if (picked != null)
                          setDialogState(() => selectedDate = picked);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 15,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(formatDate(selectedDate)),
                            const Icon(
                              Icons.calendar_month,
                              color: AppTheme.primary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Batal"),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.success,
                  ),
                  onPressed: loading
                      ? null
                      : () async {
                          if (qtyController.text.isEmpty) return;
                          setDialogState(() => loading = true);
                          try {
                            await _productService.restockProduct(
                              product.id ?? "",
                              product.stock.toDouble(),
                              double.parse(qtyController.text),
                              double.parse(priceController.text),
                              selectedDate,
                              product.batches,
                            );
                            if (!mounted) return;
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text("Stok Berhasil Ditambahkan!"),
                                backgroundColor: AppTheme.success,
                              ),
                            );
                          } catch (e) {
                            setDialogState(() => loading = false);
                          }
                        },
                  child: loading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(color: Colors.white),
                        )
                      : const Text(
                          "TAMBAH STOK",
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text(
          "Manajemen Stok",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppTheme.textPrimary,
        elevation: 0,
      ),
      body: Column(
        children: [
          // 1. SEARCH BAR
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
            child: TextField(
              onChanged: (val) =>
                  setState(() => _searchQuery = val.toLowerCase()),
              decoration: InputDecoration(
                hintText: "Cari nama barang...",
                prefixIcon: const Icon(Icons.search, color: AppTheme.primary),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
              ),
            ),
          ),

          // 2. FILTER KATEGORI (HORIZONTAL SCROLL)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
            child: Row(
              children: _categories.map((cat) {
                bool isSelected = _selectedCategory == cat;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(cat),
                    selected: isSelected,
                    selectedColor: AppTheme.primary,
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : Colors.black87,
                    ),
                    backgroundColor: Colors.white,
                    onSelected: (selected) {
                      setState(() => _selectedCategory = cat);
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 10),

          // 3. LIST DATA
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _productService.getProductsStream(),
              builder: (context, snapshot) {
                if (!snapshot.hasData)
                  return const Center(child: CircularProgressIndicator());

                // FILTER GABUNGAN: SEARCH + KATEGORI
                var docs = snapshot.data!.docs.where((doc) {
                  var data = doc.data() as Map<String, dynamic>;
                  String name = (data['name'] ?? '').toString().toLowerCase();
                  String category = (data['category'] ?? 'Lainnya').toString();

                  bool matchSearch = name.contains(_searchQuery);
                  bool matchCategory =
                      _selectedCategory == "Semua" ||
                      category == _selectedCategory;

                  return matchSearch && matchCategory;
                }).toList();

                if (docs.isEmpty)
                  return const Center(child: Text("Barang tidak ditemukan."));

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    ProductModel product = ProductModel.fromSnapshot(
                      docs[index],
                    );
                    var expStatus = _getExpiryStatus(product);
                    bool isLowStock = product.stock <= 5;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      elevation: 0,
                      color: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color:
                              (isLowStock ||
                                  expStatus['color'] == AppTheme.error)
                              ? AppTheme.error.withValues(alpha: 0.5)
                              : Colors.transparent,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 45,
                                  height: 45,
                                  decoration: BoxDecoration(
                                    color: expStatus['color'].withValues(
                                      alpha: 0.1,
                                    ),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    isLowStock
                                        ? Icons.priority_high
                                        : Icons.inventory_2,
                                    color: expStatus['color'],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        product.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      Text(
                                        "Stok: ${product.stock} ${product.unit}  •  ${product.category}",
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey.shade600,
                                        ),
                                      ), // Tampilkan kategori
                                      const SizedBox(height: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: expStatus['color'].withValues(
                                            alpha: 0.1,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            4,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              expStatus['icon'],
                                              size: 10,
                                              color: expStatus['color'],
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              expStatus['text'],
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                                color: expStatus['color'],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 20),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            EditProductScreen(product: product),
                                      ),
                                    ),
                                    icon: const Icon(Icons.edit_note, size: 16),
                                    label: const Text("Koreksi"),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.grey.shade700,
                                      side: BorderSide(
                                        color: Colors.grey.shade300,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: () =>
                                        _showRestockDialog(product),
                                    icon: const Icon(Icons.add_box, size: 16),
                                    label: const Text("RESTOK"),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppTheme.success,
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AddProductScreen()),
        ),
        backgroundColor: AppTheme.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text("Barang Baru", style: TextStyle(color: Colors.white)),
      ),
    );
  }
}
