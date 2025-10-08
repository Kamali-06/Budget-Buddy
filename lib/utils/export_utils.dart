import 'dart:io';
import 'package:csv/csv.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import '../models/transaction_model.dart';

class ExportUtils {
  static Future<File> exportCsv(List<TransactionModel> txns) async {
    final rows = <List<dynamic>>[
      ['id', 'title', 'amount', 'category', 'date', 'note'],
    ];
    for (final t in txns) {
      rows.add([
        t.id,
        t.title,
        t.amount,
        t.category,
        t.date.toIso8601String(),
        t.note ?? '',
      ]);
    }
    final csv = const ListToCsvConverter().convert(rows);
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/budget_buddy_export.csv');
    return file.writeAsString(csv);
  }

  static Future<File> exportPdf(List<TransactionModel> txns) async {
    final pdf = pw.Document();
    pdf.addPage(
      pw.MultiPage(
        build: (context) => [
          pw.Text(
            'Budget Buddy Export',
            style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 12),
          pw.TableHelper.fromTextArray(
            headers: const ['Title', 'Amount', 'Category', 'Date', 'Note'],
            data: txns
                .map(
                  (t) => [
                    t.title,
                    t.amount.toStringAsFixed(2),
                    t.category,
                    t.date.toIso8601String().substring(0, 10),
                    t.note ?? '',
                  ],
                )
                .toList(),
          ),
        ],
      ),
    );
    final bytes = await pdf.save();
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/budget_buddy_export.pdf');
    return file.writeAsBytes(bytes);
  }

  static Future<void> shareFile(File file) async {
    await SharePlus.instance.share(ShareParams(
      files: [XFile(file.path)],
      subject: 'Budget Buddy Export',
    ));
  }

  static Future<void> printPdf(File file) async {
    final bytes = await file.readAsBytes();
    await Printing.layoutPdf(onLayout: (_) async => bytes);
  }
}
