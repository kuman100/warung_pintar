import 'package:cloud_firestore/cloud_firestore.dart';

class TransactionModel {
  String? id;
  double totalPrice;
  double totalProfit; // <-- Field Baru: Keuntungan Bersih
  DateTime timestamp;
  List<Map<String, dynamic>> items;

  TransactionModel({
    this.id,
    required this.totalPrice,
    required this.totalProfit, // <-- Wajib ada
    required this.timestamp,
    required this.items,
  });

  Map<String, dynamic> toMap() {
    return {
      'total_price': totalPrice,
      'total_profit': totalProfit, // <-- Disimpan ke Firebase
      'timestamp': Timestamp.fromDate(timestamp),
      'items': items,
    };
  }
}
