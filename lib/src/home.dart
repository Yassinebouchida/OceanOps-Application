import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'order_detail.dart';
import 'new_order.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  // 🔹 Couleurs par statut
  Color _statusColor(String status) {
    switch (status) {
      case 'PENDING':
        return Colors.orange;
      case 'IN_PROGRESS':
        return Colors.blue;
      case 'DELIVERED':
        return Colors.green;
      case 'CANCELLED':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  // 🔹 Icônes par statut
  IconData _statusIcon(String status) {
    switch (status) {
      case 'PENDING':
        return Icons.hourglass_empty;
      case 'IN_PROGRESS':
        return Icons.work;
      case 'DELIVERED':
        return Icons.check_circle;
      case 'CANCELLED':
        return Icons.cancel;
      default:
        return Icons.info;
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('users').doc(uid).snapshots(),
      builder: (context, userSnap) {
        if (userSnap.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('OceanOps')),
            body: Center(child: Text('Erreur profil: ${userSnap.error}')),
          );
        }
        if (!userSnap.hasData) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        final data = userSnap.data!.data();
        if (data == null) {
          return const Scaffold(body: Center(child: Text('Profil en cours de création…')));
        }

        final role = (data['role'] as String?) ?? 'CREW';

        final base = FirebaseFirestore.instance.collection('orders');
        final query = role == 'ADMIN'
            ? base.orderBy('createdAt', descending: true).limit(50)
            : base.where('createdBy', isEqualTo: uid).orderBy('createdAt', descending: true).limit(50);

        return Scaffold(
          appBar: AppBar(
            title: const Text('OceanOps'),
            actions: [
              IconButton(
                onPressed: () => FirebaseAuth.instance.signOut(),
                icon: const Icon(Icons.logout),
                tooltip: 'Se déconnecter',
              ),
            ],
          ),
          body: StreamBuilder<QuerySnapshot>(
            stream: query.snapshots(),
            builder: (_, snap) {
              if (snap.hasError) {
                return Center(child: Text('Erreur commandes: ${snap.error}'));
              }
              if (!snap.hasData) return const Center(child: CircularProgressIndicator());
              final docs = snap.data!.docs;
              if (docs.isEmpty) {
                return const Center(
                  child: Text(
                    'Aucune commande',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: docs.length,
                itemBuilder: (_, i) {
                  final d = docs[i].data() as Map<String, dynamic>;
                  final id = docs[i].id;
                  final code = d['orderCode'] ?? id.substring(0, 6).toUpperCase();
                  final status = d['status'] ?? 'PENDING';
                  final vessel = d['vessel'] ?? '-';
                  final port = d['port'] ?? '-';
                  final notes = d['notes'] ?? '';

                  return Card(
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 3,
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(16),
                      leading: CircleAvatar(
                        backgroundColor: _statusColor(status).withOpacity(0.15),
                        child: Icon(_statusIcon(status), color: _statusColor(status)),
                      ),
                      title: role == 'ADMIN'
                          ? Text(code, style: const TextStyle(fontWeight: FontWeight.bold))
                          : Text(vessel, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (role == 'ADMIN') Text('$vessel • $port'),
                          if (role == 'CREW') Text(port),
                          if (notes.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                'Notes: $notes',
                                style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                              ),
                            ),
                        ],
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            status,
                            style: TextStyle(fontWeight: FontWeight.bold, color: _statusColor(status)),
                          ),
                          const Icon(Icons.chevron_right, color: Colors.grey),
                        ],
                      ),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => OrderDetailScreen(
                            orderId: id,
                            isAdmin: role == 'ADMIN',
                          ),
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
          floatingActionButton: role == 'CREW'
              ? FloatingActionButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const NewOrderScreen()),
            ),
            child: const Icon(Icons.add),
          )
              : null,
        );
      },
    );
  }
}
