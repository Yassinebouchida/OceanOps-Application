import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'pdf_viewer_screen.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class OrderDetailScreen extends StatefulWidget {
  final String orderId;
  final bool isAdmin;

  const OrderDetailScreen({
    super.key,
    required this.orderId,
    required this.isAdmin,
  });

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  final TextEditingController _msg = TextEditingController();
  late final DocumentReference orderRef;

  final statuses = ['PENDING', 'IN_PROGRESS', 'DELIVERED', 'CANCELLED'];

  @override
  void initState() {
    super.initState();
    orderRef = FirebaseFirestore.instance.collection('orders').doc(widget.orderId);
  }

  Future<void> _sendMessage() async {
    if (_msg.text.trim().isEmpty) return;
    final uid = FirebaseAuth.instance.currentUser!.uid;
    await orderRef.collection('messages').add({
      'senderId': uid,
      'body': _msg.text.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    _msg.clear();
  }

  Future<void> _updateStatus(String newStatus) async {
    await orderRef.update({
      'status': newStatus,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  void _openFile(String url) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => PdfViewerScreen(url: url)),
    );
  }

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

  Widget _statusBadge(String status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _statusColor(status).withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _statusColor(status), width: 1),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: _statusColor(status),
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }

  /// 🔹 Export order to PDF (Professional Layout)
  Future<void> _exportToPdf(Map<String, dynamic> orderData, List items) async {
    final pdf = pw.Document();
    final now = DateTime.now();

    pdf.addPage(
      pw.MultiPage(
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) => [
          pw.Header(
            level: 0,
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  "OceanOps - Rapport de Commande",
                  style: pw.TextStyle(
                    fontSize: 20,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.blue800,
                  ),
                ),
                pw.Text(
                  "${now.day.toString().padLeft(2, '0')}/"
                      "${now.month.toString().padLeft(2, '0')}/"
                      "${now.year}",
                  style: pw.TextStyle(
                    fontSize: 12,
                    color: PdfColors.grey700,
                  ),
                ),
              ],
            ),
          ),

          pw.Text("Informations générales",
              style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          pw.Divider(),
          pw.SizedBox(height: 8),
          pw.Text("Code commande : ${orderData['orderCode']}"),
          pw.Text("Navire : ${orderData['vessel'] ?? '-'}"),
          pw.Text("Port : ${orderData['port'] ?? '-'}"),
          pw.Text("Statut : ${orderData['status'] ?? 'PENDING'}"),
          pw.SizedBox(height: 16),

          pw.Text("Articles demandés",
              style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          pw.Divider(),
          pw.SizedBox(height: 8),
          if (items.isEmpty)
            pw.Text("Aucun article fourni.", style: pw.TextStyle(color: PdfColors.grey600))
          else
            pw.Table.fromTextArray(
              headers: ["Nom", "Quantité", "Unité"],
              data: items
                  .map((it) => [
                it['name'] ?? '-',
                it['quantity']?.toString() ?? '0',
                it['unit'] ?? ''
              ])
                  .toList(),
              headerStyle: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold, color: PdfColors.white),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.blue800),
              cellStyle: const pw.TextStyle(fontSize: 11),
              cellAlignments: {
                0: pw.Alignment.centerLeft,
                1: pw.Alignment.center,
                2: pw.Alignment.center,
              },
              cellHeight: 25,
            ),
          pw.SizedBox(height: 16),

          pw.Text("Notes",
              style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          pw.Divider(),
          pw.SizedBox(height: 8),
          pw.Text(orderData['notes'] ?? "Aucune note."),
        ],
        footer: (pw.Context context) => pw.Container(
          alignment: pw.Alignment.centerRight,
          margin: const pw.EdgeInsets.only(top: 16),
          child: pw.Text(
            "OceanOps • Généré automatiquement - Page ${context.pageNumber}/${context.pagesCount}",
            style: pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
          ),
        ),
      ),
    );

    await Printing.layoutPdf(onLayout: (format) async => pdf.save());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Order Details"),
        backgroundColor: const Color(0xFF003366),
        actions: [
          if (widget.isAdmin)
            PopupMenuButton<String>(
              onSelected: _updateStatus,
              itemBuilder: (_) =>
                  statuses.map((s) => PopupMenuItem(value: s, child: Text(s))).toList(),
              icon: const Icon(Icons.edit, color: Colors.white),
            ),
        ],
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: orderRef.snapshots(),
        builder: (_, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final d = snap.data!.data() as Map<String, dynamic>? ?? {};
          final fileUrl = d['fileUrl'] as String?;
          final items = (d['items'] as List?) ?? [];
          final status = d['status'] ?? 'PENDING';

          return Column(
            children: [
              // 🔹 Header
              Card(
                margin: const EdgeInsets.all(12),
                elevation: 4,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        d['orderCode'] ?? widget.orderId.substring(0, 6).toUpperCase(),
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                      ),
                      const SizedBox(height: 8),
                      Text('${d['vessel'] ?? '-'} • ${d['port'] ?? '-'}',
                          style: TextStyle(color: Colors.grey[700])),
                      if ((d['notes'] ?? '').toString().isNotEmpty)
                        Text("Notes: ${d['notes']}"),
                      const SizedBox(height: 8),
                      _statusBadge(status),
                    ],
                  ),
                ),
              ),

              // 🔹 Items + Attachments (fixé avec Column + Expanded)
              Expanded(
                child: Card(
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Column(
                      children: [
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: Padding(
                            padding: EdgeInsets.all(8.0),
                            child: Text("Articles demandés",
                                style: TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.bold)),
                          ),
                        ),
                        Expanded(
                          child: ListView(
                            shrinkWrap: true,
                            children: [
                              if (items.isEmpty)
                                const Padding(
                                  padding: EdgeInsets.all(8.0),
                                  child: Text("Aucun article fourni."),
                                )
                              else
                                ...items.map((it) => ListTile(
                                  leading: const Icon(Icons.shopping_cart,
                                      color: Color(0xFF003366)),
                                  title: Text(it['name'] ?? '-'),
                                  subtitle: Text(
                                      "${it['quantity'] ?? 0} ${it['unit'] ?? ''}"),
                                )),
                            ],
                          ),
                        ),
                        const Divider(),
                        if (fileUrl != null && fileUrl.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: FilledButton.icon(
                              onPressed: () => _openFile(fileUrl),
                              icon: const Icon(Icons.attach_file,
                                  color: Color(0xFF003366)),
                              label: const Text("Ouvrir fichier attaché"),
                            ),
                          ),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: FilledButton.icon(
                            onPressed: () => _exportToPdf(d, items),
                            icon: const Icon(Icons.picture_as_pdf,
                                color: Color(0xFF003366)),
                            label: const Text("Exporter en PDF"),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // 🔹 Messages
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream:
                  orderRef.collection('messages').orderBy('createdAt').snapshots(),
                  builder: (_, snap) {
                    if (!snap.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final uid = FirebaseAuth.instance.currentUser!.uid;
                    final docs = snap.data!.docs;
                    return ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: docs.length,
                      itemBuilder: (_, i) {
                        final m = docs[i].data() as Map<String, dynamic>;
                        final mine = m['senderId'] == uid;
                        return Align(
                          alignment:
                          mine ? Alignment.centerRight : Alignment.centerLeft,
                          child: Container(
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: mine
                                  ? const Color(0xFF003366).withOpacity(0.1)
                                  : Colors.grey.shade200,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(m['body'] ?? ''),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),

              // 🔹 Input
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _msg,
                          decoration: const InputDecoration(
                            hintText: 'Votre message…',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.all(Radius.circular(12)),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        onPressed: _sendMessage,
                        icon: const Icon(Icons.send, color: Color(0xFF003366)),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
