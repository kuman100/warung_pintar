import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

import '../models/product_model.dart';
import '../models/transaction_model.dart';
import '../services/product_service.dart';
import '../services/transaction_service.dart';
import '../services/printer_service.dart';
import '../theme/app_theme.dart';
import 'scanner_screen.dart';

class CashierScreen extends StatefulWidget {
  const CashierScreen({super.key});

  @override
  State<CashierScreen> createState() => _CashierScreenState();
}

class _CashierScreenState extends State<CashierScreen> {
  final ProductService _productService = ProductService();
  final TransactionService _transactionService = TransactionService();
  final PrinterService _printerService = PrinterService();

  List<ProductModel> _allProducts = [];
  List<ProductModel> _displayProducts = []; // Produk yang tampil di layar
  List<CartItemModel> _cart = [];

  String _searchQuery = "";
  String _selectedCategory = "Semua"; // Filter Kategori
  final TextEditingController _searchController = TextEditingController();
  bool _isLoading = false;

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

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  void _loadProducts() {
    _productService.getProductsStream().listen((snapshot) {
      if (mounted) {
        setState(() {
          _allProducts = snapshot.docs
              .map((doc) => ProductModel.fromSnapshot(doc))
              .toList();
          _applyFilters(); // Jalankan filter saat data masuk
        });
      }
    });
  }

  // LOGIKA FILTER GABUNGAN (CARI + KATEGORI)
  void _applyFilters() {
    setState(() {
      _displayProducts = _allProducts.where((p) {
        bool matchSearch =
            p.name.toLowerCase().contains(_searchQuery) ||
            p.barcodeId.contains(_searchQuery);
        bool matchCategory =
            _selectedCategory == "Semua" || p.category == _selectedCategory;
        return matchSearch && matchCategory;
      }).toList();
    });
  }

  void _addToCart(ProductModel product) {
    setState(() {
      int index = _cart.indexWhere((item) => item.productId == product.id);
      if (index != -1) {
        if (_cart[index].qty < product.stock) {
          _cart[index].qty++;
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Stok tidak cukup!"),
              duration: Duration(milliseconds: 500),
            ),
          );
        }
      } else {
        if (product.stock > 0) {
          _cart.add(
            CartItemModel(
              productId: product.id!,
              productName: product.name,
              price: product.sellPrice,
              buyPrice: product.buyPrice,
              qty: 1,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Stok kosong!"),
              duration: Duration(milliseconds: 500),
            ),
          );
        }
      }
    });
  }

  Future<void> _scanBarcode() async {
    final code = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ScannerScreen()),
    );
    if (code != null) {
      try {
        ProductModel found = _allProducts.firstWhere(
          (p) => p.barcodeId == code,
        );
        _addToCart(found);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("${found.name} +1"),
            duration: const Duration(milliseconds: 500),
            backgroundColor: AppTheme.success,
          ),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Barang tidak ditemukan!"),
            backgroundColor: AppTheme.error,
          ),
        );
      }
    }
  }

  void _decreaseItem(int index) {
    setState(() {
      if (_cart[index].qty > 1)
        _cart[index].qty--;
      else
        _cart.removeAt(index);
    });
  }

  double get _totalPrice =>
      _cart.fold(0.0, (sum, item) => sum + (item.price * item.qty));

  void _processPayment() {
    if (_cart.isEmpty) return;
    final payController = TextEditingController();
    double total = _totalPrice;
    double kembalian = 0;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                20,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    "Total Pembayaran",
                    style: TextStyle(color: Colors.grey),
                  ),
                  Text(
                    NumberFormat.currency(
                      locale: 'id_ID',
                      symbol: 'Rp ',
                      decimalDigits: 0,
                    ).format(total),
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primary,
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: payController,
                    keyboardType: TextInputType.number,
                    autofocus: true,
                    decoration: InputDecoration(
                      labelText: "Uang Diterima",
                      prefixText: "Rp ",
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.money, color: AppTheme.success),
                        onPressed: () {
                          payController.text = total.toStringAsFixed(0);
                          setModalState(() => kembalian = 0);
                        },
                      ),
                    ),
                    onChanged: (val) {
                      double uang = double.tryParse(val) ?? 0;
                      setModalState(() => kembalian = uang - total);
                    },
                  ),
                  const SizedBox(height: 10),
                  if (kembalian >= 0)
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            "Kembalian:",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.green,
                            ),
                          ),
                          Text(
                            NumberFormat.currency(
                              locale: 'id_ID',
                              symbol: 'Rp ',
                              decimalDigits: 0,
                            ).format(kembalian),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                              color: Colors.green,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Text(
                      "Kurang: ${NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0).format(kembalian.abs())}",
                      style: const TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isLoading
                          ? null
                          : () async {
                              double uang =
                                  double.tryParse(payController.text) ?? 0;
                              if (uang < total) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text("Uang kurang!"),
                                    backgroundColor: AppTheme.error,
                                  ),
                                );
                                return;
                              }
                              setState(() => _isLoading = true);
                              Navigator.pop(ctx);
                              try {
                                TransactionModel trx = TransactionModel(
                                  id: '',
                                  items: _cart.map((e) => e.toMap()).toList(),
                                  totalPrice: total,
                                  totalProfit: _cart.fold(
                                    0.0,
                                    (sum, item) =>
                                        sum +
                                        ((item.price - item.buyPrice) *
                                            item.qty),
                                  ),
                                  timestamp: DateTime.now(),
                                );
                                await _transactionService.saveTransaction(trx);
                                for (var item in _cart) {
                                  try {
                                    var prod = _allProducts.firstWhere(
                                      (p) => p.id == item.productId,
                                    );
                                    await FirebaseFirestore.instance
                                        .collection('products')
                                        .doc(prod.id)
                                        .update({
                                          'stock': prod.stock - item.qty,
                                        });
                                  } catch (e) {
                                    debugPrint("Gagal update stok item");
                                  }
                                }
                                try {
                                  await _printerService.printReceipt(
                                    trx,
                                    uang,
                                    kembalian,
                                  );
                                } catch (e) {
                                  /* ignore */
                                }
                                setState(() {
                                  _cart.clear();
                                  _isLoading = false;
                                });
                                if (!mounted) return;
                                _showSuccessDialog(kembalian);
                              } catch (e) {
                                setState(() => _isLoading = false);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text("Gagal: $e"),
                                    backgroundColor: AppTheme.error,
                                  ),
                                );
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primary,
                      ),
                      child: const Text(
                        "BAYAR & CETAK",
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showSuccessDialog(double kembalian) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        icon: const Icon(Icons.check_circle, color: AppTheme.success, size: 50),
        title: const Text("Transaksi Sukses"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Kembalian"),
            Text(
              NumberFormat.currency(
                locale: 'id_ID',
                symbol: 'Rp ',
                decimalDigits: 0,
              ).format(kembalian),
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Tutup"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Column(
        children: [
          // 1. HEADER (SEARCH + SCAN)
          Container(
            padding: const EdgeInsets.fromLTRB(16, 40, 16, 10),
            color: Colors.white,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: (val) {
                      _searchQuery = val.toLowerCase();
                      _applyFilters();
                    },
                    decoration: InputDecoration(
                      hintText: "Cari nama / barcode...",
                      prefixIcon: const Icon(Icons.search, color: Colors.grey),
                      filled: true,
                      fillColor: Colors.grey.shade100,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close),
                              onPressed: () {
                                _searchController.clear();
                                _searchQuery = "";
                                _applyFilters();
                                FocusScope.of(context).unfocus();
                              },
                            )
                          : null,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton.filled(
                  onPressed: _scanBarcode,
                  icon: const Icon(Icons.qr_code_scanner),
                  style: IconButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 2. FILTER KATEGORI (BARU)
          Container(
            color: Colors.white,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
                      backgroundColor: Colors.grey.shade100,
                      onSelected: (selected) {
                        setState(() => _selectedCategory = cat);
                        _applyFilters();
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          // 3. LIST PRODUK (HASIL FILTER) ATAU KERANJANG
          Expanded(
            child: (_searchQuery.isNotEmpty || _selectedCategory != "Semua")
                ? Container(
                    color: Colors.white,
                    child: _displayProducts.isEmpty
                        ? const Center(child: Text("Barang tidak ditemukan"))
                        : ListView.separated(
                            itemCount: _displayProducts.length,
                            separatorBuilder: (_, __) =>
                                const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final product = _displayProducts[index];
                              return ListTile(
                                title: Text(
                                  product.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                subtitle: Text(
                                  "${product.category} • Stok: ${product.stock}",
                                ),
                                trailing: Text(
                                  NumberFormat.simpleCurrency(
                                    locale: 'id_ID',
                                    decimalDigits: 0,
                                  ).format(product.sellPrice),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.primary,
                                  ),
                                ),
                                onTap: () {
                                  _addToCart(product);
                                  // Opsional: Reset pencarian setelah klik
                                  // _searchController.clear(); _searchQuery=""; _selectedCategory="Semua"; _applyFilters(); FocusScope.of(context).unfocus();
                                },
                              );
                            },
                          ),
                  )
                : _cart.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.shopping_cart_outlined,
                          size: 80,
                          color: Colors.grey.shade300,
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          "Keranjang Kosong",
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _cart.length,
                    itemBuilder: (context, index) {
                      final item = _cart[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: Colors.grey.shade200),
                        ),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: AppTheme.primary.withValues(
                              alpha: 0.1,
                            ),
                            child: Text(
                              "${item.qty}x",
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                                color: AppTheme.primary,
                              ),
                            ),
                          ),
                          title: Text(
                            item.productName,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            NumberFormat.simpleCurrency(
                              locale: 'id_ID',
                              decimalDigits: 0,
                            ).format(item.price * item.qty),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(
                                  Icons.remove_circle_outline,
                                  color: Colors.red,
                                ),
                                onPressed: () => _decreaseItem(index),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.add_circle_outline,
                                  color: Colors.green,
                                ),
                                onPressed: () {
                                  try {
                                    var prod = _allProducts.firstWhere(
                                      (p) => p.id == item.productId,
                                    );
                                    _addToCart(prod);
                                  } catch (e) {}
                                },
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),

          // 4. FOOTER TOTAL
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -5),
                ),
              ],
            ),
            child: SafeArea(
              child: Row(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text("Total", style: TextStyle(color: Colors.grey)),
                      Text(
                        NumberFormat.currency(
                          locale: 'id_ID',
                          symbol: 'Rp ',
                          decimalDigits: 0,
                        ).format(_totalPrice),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primary,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  ElevatedButton(
                    onPressed: _cart.isEmpty ? null : _processPayment,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 30,
                        vertical: 12,
                      ),
                      backgroundColor: AppTheme.success,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      "BAYAR",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CartItemModel {
  final String productId;
  final String productName;
  final double price;
  final double buyPrice;
  int qty;
  CartItemModel({
    required this.productId,
    required this.productName,
    required this.price,
    required this.buyPrice,
    required this.qty,
  });
  Map<String, dynamic> toMap() {
    return {
      'product_id': productId,
      'name': productName,
      'price': price,
      'buy_price': buyPrice,
      'qty': qty,
      'subtotal': price * qty,
    };
  }
}
