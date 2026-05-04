import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/product_model.dart';
import '../theme/app_theme.dart';

class CartItem extends StatelessWidget {
  final ProductModel item;
  final double quantity;
  final VoidCallback onTap;

  const CartItem({
    super.key,
    required this.item,
    required this.quantity,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final formatCurrency = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );

    // Format Quantity (hilangkan .0 jika bulat)
    String qtyStr = quantity % 1 == 0
        ? quantity.toInt().toString()
        : quantity.toString();

    return Dismissible(
      key: Key(item.barcodeId),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: AppTheme.error,
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) => onTap(), // Hapus jika digeser (opsional)
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        padding: const EdgeInsets.all(12),
        decoration: AppTheme.cardDecoration.copyWith(
          border: Border.all(color: AppTheme.primary.withOpacity(0.1)),
        ),
        child: InkWell(
          onTap: onTap,
          child: Row(
            children: [
              // Jumlah x
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.primary,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  "${qtyStr}x",
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Nama & Harga Satuan
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      "@ ${formatCurrency.format(item.sellPrice)}",
                      style: AppTheme.bodyStyle.copyWith(fontSize: 12),
                    ),
                  ],
                ),
              ),
              // Subtotal
              Text(
                formatCurrency.format(item.sellPrice * quantity),
                style: AppTheme.priceStyle,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
