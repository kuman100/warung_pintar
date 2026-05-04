import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../models/product_model.dart';
import '../theme/app_theme.dart'; // Pastikan import tema ada

class ProductSearchSheet extends StatefulWidget {
  final Function(ProductModel) onSelect;
  const ProductSearchSheet({super.key, required this.onSelect});

  @override
  State<ProductSearchSheet> createState() => _ProductSearchSheetState();
}

class _ProductSearchSheetState extends State<ProductSearchSheet> {
  String _query = "";
  String _selectedCategory = 'Semua';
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
  Widget build(BuildContext context) {
    return Column(
      children: [
        // 1. SEARCH BAR MODERN
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          child: TextField(
            autofocus: true,
            onChanged: (val) => setState(() => _query = val.toLowerCase()),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search, color: AppTheme.primary),
              hintText: "Cari nama barang...",
              filled: true,
              fillColor: Colors.grey.shade100,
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

        // 2. KATEGORI (CHIPS)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: _categories.map((category) {
              bool isSelected = _selectedCategory == category;
              return Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: ChoiceChip(
                  label: Text(
                    category,
                    style: TextStyle(
                      color: isSelected ? Colors.white : AppTheme.textPrimary,
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                  selected: isSelected,
                  selectedColor: AppTheme.primary,
                  backgroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(
                      color: isSelected
                          ? Colors.transparent
                          : Colors.grey.shade300,
                    ),
                  ),
                  onSelected: (val) =>
                      setState(() => _selectedCategory = category),
                ),
              );
            }).toList(),
          ),
        ),

        const Divider(height: 20),

        // 3. HASIL PENCARIAN
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('products')
                .snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData)
                return const Center(child: CircularProgressIndicator());

              var docs = snapshot.data!.docs.where((doc) {
                var data = doc.data() as Map<String, dynamic>;
                var name = (data['name'] ?? '').toString().toLowerCase();
                var category = data['category'] ?? 'Umum';

                bool matchCategory =
                    _selectedCategory == 'Semua' ||
                    category == _selectedCategory;
                bool matchName = name.contains(_query);

                return matchCategory && matchName;
              }).toList();

              if (docs.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.search_off,
                        size: 60,
                        color: Colors.grey.shade300,
                      ),
                      const Text(
                        "Barang tidak ditemukan",
                        style: TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: docs.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  ProductModel p = ProductModel.fromSnapshot(docs[index]);
                  return Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      leading: CircleAvatar(
                        backgroundColor: AppTheme.primary.withOpacity(0.1),
                        child: Text(
                          p.name.isNotEmpty ? p.name[0] : '?',
                          style: const TextStyle(
                            color: AppTheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      title: Text(
                        p.name,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        "Stok: ${p.stock} ${p.unit} • ${p.category}",
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            NumberFormat.currency(
                              locale: 'id_ID',
                              symbol: 'Rp ',
                              decimalDigits: 0,
                            ).format(p.sellPrice),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primary,
                            ),
                          ),
                          const Icon(
                            Icons.add_circle,
                            color: AppTheme.success,
                            size: 20,
                          ),
                        ],
                      ),
                      onTap: () => widget.onSelect(p),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
