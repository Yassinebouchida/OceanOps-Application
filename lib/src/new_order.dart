import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';

class NewOrderScreen extends StatefulWidget {
  const NewOrderScreen({super.key});

  @override
  State<NewOrderScreen> createState() => _NewOrderScreenState();
}

class _NewOrderScreenState extends State<NewOrderScreen> {
  final _vessel = TextEditingController();
  final _port = TextEditingController();
  final _notes = TextEditingController();

  String? _fileUrl; // 🔗 URL du fichier uploadé
  List<Map<String, dynamic>> _items = [];

  void _addItem() {
    setState(() {
      _items.add({'name': '', 'quantity': 1, 'unit': ''});
    });
  }

  /// 🔹 Choisir un fichier et uploader
  Future<void> _pickAndUploadFile() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final result = await FilePicker.platform.pickFiles();
    if (result == null) return;

    final file = File(result.files.single.path!);
    final fileName =
        "${DateTime.now().millisecondsSinceEpoch}_${result.files.single.name}";

    final ref =
    FirebaseStorage.instance.ref().child('orders_files').child(fileName);

    try {
      final metadata = SettableMetadata(customMetadata: {'createdBy': uid});
      await ref.putFile(file, metadata);
      final url = await ref.getDownloadURL();

      setState(() {
        _fileUrl = url;
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Fichier uploadé avec succès ✅')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur upload: $e')),
      );
    }
  }

  /// 🔹 Générer un code de commande unique : ORD-YYYY-MM-###
  Future<String> _generateOrderCode() async {
    final now = DateTime.now();
    final year = now.year;
    final month = now.month.toString().padLeft(2, '0');

    // Chercher les commandes de ce mois
    final snap = await FirebaseFirestore.instance
        .collection('orders')
        .where('year', isEqualTo: year)
        .where('month', isEqualTo: month)
        .orderBy('sequence', descending: true)
        .limit(1)
        .get();

    int nextSeq = 1;
    if (snap.docs.isNotEmpty) {
      final lastSeq = (snap.docs.first['sequence'] ?? 0) as int;
      nextSeq = lastSeq + 1;
    }

    return "ORD-$year-$month-${nextSeq.toString().padLeft(3, '0')}";
  }

  /// 🔹 Sauvegarder la commande
  Future<void> _save() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final now = FieldValue.serverTimestamp();

    final counterRef =
    FirebaseFirestore.instance.collection('counters').doc('orders');

    try {
      // 🔹 Increment lastIndex safely with a transaction
      final newIndex = await FirebaseFirestore.instance.runTransaction((txn) async {
        final snap = await txn.get(counterRef);
        int lastIndex = 0;
        if (snap.exists) {
          lastIndex = snap['lastIndex'] ?? 0;
        }
        final nextIndex = lastIndex + 1;

        txn.update(counterRef, {'lastIndex': nextIndex});
        return nextIndex;
      });

      // 🔹 Format the code → e.g., ORD-2025-09-001
      final date = DateTime.now();
      final code =
          'ORD-${date.year}-${date.month.toString().padLeft(2, '0')}-${newIndex.toString().padLeft(3, '0')}';

      // 🔹 Create order doc
      final ref = FirebaseFirestore.instance.collection('orders').doc();
      final orderData = {
        'orderCode': code,
        'createdAt': now,
        'updatedAt': now,
        'createdBy': uid,
        'status': 'PENDING',
        'vessel': _vessel.text.trim(),
        'port': _port.text.trim(),
        'notes': _notes.text.trim(),
        'fileUrl': _fileUrl ?? "",
        'items': _items.where((e) => e['name'] != '').toList(),
        'assigneeId': null,
      };

      await ref.set(orderData);

      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Commande créée ✅ Code: $code')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur: $e')),
      );
    }
  }



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nouvelle commande')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _vessel,
            decoration: const InputDecoration(labelText: 'Navire'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _port,
            decoration: const InputDecoration(labelText: 'Port'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _notes,
            decoration: const InputDecoration(labelText: 'Notes'),
            maxLines: 3,
          ),
          const SizedBox(height: 20),

          // 🔹 Articles
          const Text("Articles demandés :",
              style: TextStyle(fontWeight: FontWeight.bold)),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _items.length,
            itemBuilder: (_, i) {
              return Row(
                children: [
                  Expanded(
                    child: TextField(
                      decoration:
                      const InputDecoration(labelText: "Nom"),
                      onChanged: (v) => _items[i]['name'] = v,
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 60,
                    child: TextField(
                      decoration:
                      const InputDecoration(labelText: "Qté"),
                      keyboardType: TextInputType.number,
                      onChanged: (v) => _items[i]['quantity'] =
                          int.tryParse(v) ?? 1,
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 80,
                    child: TextField(
                      decoration:
                      const InputDecoration(labelText: "Unité"),
                      onChanged: (v) => _items[i]['unit'] = v,
                    ),
                  ),
                ],
              );
            },
          ),
          TextButton.icon(
            onPressed: _addItem,
            icon: const Icon(Icons.add),
            label: const Text("Ajouter un article"),
          ),

          const SizedBox(height: 20),

          // 🔹 Bouton upload fichier
          FilledButton.icon(
            onPressed: _pickAndUploadFile,
            icon: const Icon(Icons.attach_file),
            label: const Text('Attacher un fichier'),
          ),
          if (_fileUrl != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Fichier attaché ✅',
                style: TextStyle(color: Colors.green.shade700),
              ),
            ),

          const SizedBox(height: 20),

          // 🔹 Créer
          FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.check),
            label: const Text('Créer'),
          ),
        ],
      ),
    );
  }
}
