import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'order.dart';

class OrderService {
  static final _firestore = FirebaseFirestore.instance;

  /// Crée une nouvelle commande avec auto-incrément d’index
  static Future<void> createOrder({
    required String vessel,
    required String port,
    required String notes,
    required List<OrderItem> items,
  }) async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final countersRef = _firestore.collection('meta').doc('counters');
    final ordersRef = _firestore.collection('orders').doc();

    await _firestore.runTransaction((tx) async {
      final counterSnap = await tx.get(countersRef);
      final currentIndex = (counterSnap.data()?['ordersNextIndex'] ?? 1) as int;

      // Incrémente le compteur
      tx.update(countersRef, {'ordersNextIndex': currentIndex + 1});

      // Crée la commande
      tx.set(ordersRef, {
        'orderIndex': currentIndex,
        'vessel': vessel,
        'port': port,
        'notes': notes,
        'status': 'PENDING',
        'createdBy': uid,
        'createdAt': FieldValue.serverTimestamp(),
        'items': items.map((e) => e.toMap()).toList(),
      });
    });
  }
}
