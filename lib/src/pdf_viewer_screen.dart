import 'dart:io';
import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

class PdfViewerScreen extends StatelessWidget {
  final String url;

  const PdfViewerScreen({super.key, required this.url});

  Future<void> _downloadFile(BuildContext context) async {
    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        // 📂 Utiliser un dossier autorisé
        Directory dir;
        if (Platform.isAndroid) {
          dir = (await getExternalStorageDirectory())!;
        } else {
          dir = await getApplicationDocumentsDirectory();
        }

        // 🔹 Nom unique
        final timestamp = DateTime.now().millisecondsSinceEpoch;
        final fileName = "commande_$timestamp.pdf";

        final file = File("${dir.path}/$fileName");
        await file.writeAsBytes(response.bodyBytes);

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("📥 Enregistré : ${file.path}")),
          );
        }
      } else {
        throw Exception("Erreur HTTP ${response.statusCode}");
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("❌ Téléchargement échoué : $e")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Aperçu du fichier"),
        actions: [
          IconButton(
            icon: const Icon(Icons.download),
            tooltip: "Télécharger",
            onPressed: () => _downloadFile(context),
          ),
        ],
      ),
      body: SfPdfViewer.network(url),
    );
  }
}
