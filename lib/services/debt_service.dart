import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../models/debt_model.dart';

class DebtService {
  final CollectionReference _debtsCollection = FirebaseFirestore.instance
      .collection('debts');

  // Stream Data Hutang
  Stream<QuerySnapshot> getDebtsStream() {
    return _debtsCollection.orderBy('created_at', descending: true).snapshots();
  }

  // Tambah Hutang Baru
  Future<void> addDebt(String name, double amount, String note) async {
    try {
      DebtModel newDebt = DebtModel(
        id: '',
        customerName: name,
        amount: amount,
        description: note,
        isPaid: false,
        createdAt: DateTime.now(),
      );
      await _debtsCollection.add(newDebt.toMap());
    } catch (e) {
      throw Exception("Gagal menambah hutang: $e");
    }
  }

  // Bayar Cicilan / Lunas
  Future<void> payDebt(String docId, DebtModel debt, double payment) async {
    try {
      double newAmount = debt.amount - payment;
      bool isLunas = newAmount <= 0;
      String historyNote =
          "${debt.description} | Dibayar Rp ${NumberFormat('#,###', 'id_ID').format(payment)} tgl ${DateFormat('d/M').format(DateTime.now())}";

      await _debtsCollection.doc(docId).update({
        'amount': isLunas ? 0 : newAmount,
        'is_paid': isLunas,
        'description': historyNote,
      });
    } catch (e) {
      throw Exception("Gagal update pembayaran: $e");
    }
  }

  // Hapus Data
  Future<void> deleteDebt(String docId) async {
    try {
      await _debtsCollection.doc(docId).delete();
    } catch (e) {
      throw Exception("Gagal menghapus data: $e");
    }
  }
}
