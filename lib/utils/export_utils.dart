// ignore_for_file: depend_on_referenced_packages

import 'dart:io';
import 'package:csv/csv.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:permission_handler/permission_handler.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import '../models/transaction_model.dart';

class ExportUtils {
  static List<TransactionModel> filterTransactionsByDateRange(
    List<TransactionModel> txns,
    DateTime? startDate,
    DateTime? endDate,
  ) {
    if (startDate == null && endDate == null) return txns;

    return txns.where((txn) {
      if (startDate != null && txn.date.isBefore(startDate)) return false;
      if (endDate != null &&
          txn.date.isAfter(endDate.add(const Duration(days: 1)))) {
        return false;
      }
      return true;
    }).toList();
  }

  static String _generateFileName(
    DateTime? startDate,
    DateTime? endDate,
    String extension,
  ) {
    final now = DateTime.now();
    final dateStr =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';

    if (startDate != null && endDate != null) {
      final startStr = '${startDate.day}${startDate.month}${startDate.year}';
      final endStr = '${endDate.day}${endDate.month}${endDate.year}';
      return 'budget_buddy_${startStr}_to_${endStr}_$dateStr.$extension';
    } else if (startDate != null) {
      final startStr = '${startDate.day}${startDate.month}${startDate.year}';
      return 'budget_buddy_from_${startStr}_$dateStr.$extension';
    } else if (endDate != null) {
      final endStr = '${endDate.day}${endDate.month}${endDate.year}';
      return 'budget_buddy_until_${endStr}_$dateStr.$extension';
    } else {
      return 'budget_buddy_all_$dateStr.$extension';
    }
  }

  static Future<File> exportCsv(
    List<TransactionModel> txns, {
    DateTime? startDate,
    DateTime? endDate,
    String? customFileName,
  }) async {
    final filteredTxns = filterTransactionsByDateRange(
      txns,
      startDate,
      endDate,
    );

    final rows = <List<dynamic>>[
      ['ID', 'Title', 'Amount', 'Category', 'Date', 'Note'],
    ];
    for (final t in filteredTxns) {
      rows.add([
        t.id,
        t.title,
        t.amount,
        t.category,
        t.date.toIso8601String().substring(0, 10),
        t.note ?? '',
      ]);
    }
    final csv = const ListToCsvConverter().convert(rows);
    final dir = await getTemporaryDirectory();

    final fileName =
        customFileName ?? _generateFileName(startDate, endDate, 'csv');
    final file = File('${dir.path}/$fileName');
    return file.writeAsString(csv);
  }

  static Future<File> exportPdf(
    List<TransactionModel> txns, {
    DateTime? startDate,
    DateTime? endDate,
    String? customFileName,
  }) async {
    final filteredTxns = filterTransactionsByDateRange(
      txns,
      startDate,
      endDate,
    );

    final totalIncome = filteredTxns
        .where((t) => t.amount > 0)
        .fold(0.0, (sum, t) => sum + t.amount);
    final totalExpense = filteredTxns
        .where((t) => t.amount < 0)
        .fold(0.0, (sum, t) => sum + (-t.amount));
    final netAmount = totalIncome - totalExpense;

    String dateRangeTitle = 'All Transactions';
    if (startDate != null && endDate != null) {
      dateRangeTitle =
          'Transactions from ${startDate.day}/${startDate.month}/${startDate.year} to ${endDate.day}/${endDate.month}/${endDate.year}';
    } else if (startDate != null) {
      dateRangeTitle =
          'Transactions from ${startDate.day}/${startDate.month}/${startDate.year}';
    } else if (endDate != null) {
      dateRangeTitle =
          'Transactions until ${endDate.day}/${endDate.month}/${endDate.year}';
    }

    final pdf = pw.Document();
    pdf.addPage(
      pw.MultiPage(
        build: (context) => [
          pw.Text(
            'Budget Buddy Export',
            style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          pw.Text(
            dateRangeTitle,
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.normal),
          ),
          pw.SizedBox(height: 16),
          pw.Text(
            'Summary',
            style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          pw.Text('Total Income: ₹${totalIncome.toStringAsFixed(2)}'),
          pw.Text('Total Expenses: ₹${totalExpense.toStringAsFixed(2)}'),
          pw.Text(
            'Net Amount: ₹${netAmount.toStringAsFixed(2)}',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 16),
          pw.Text(
            'Transaction Details',
            style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          if (filteredTxns.isEmpty)
            pw.Text('No transactions found for the selected date range.')
          else
            pw.TableHelper.fromTextArray(
              headers: const ['Title', 'Amount', 'Category', 'Date', 'Note'],
              data: filteredTxns
                  .map(
                    (t) => [
                      t.title,
                      '₹${t.amount.toStringAsFixed(2)}',
                      t.category,
                      '${t.date.day}/${t.date.month}/${t.date.year}',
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

    final fileName =
        customFileName ?? _generateFileName(startDate, endDate, 'pdf');
    final file = File('${dir.path}/$fileName');
    return file.writeAsBytes(bytes);
  }

  static Future<void> shareFile(File file) async {
    await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path)], subject: 'Budget Buddy Export'),
    );
  }

  static Future<void> printPdf(File file) async {
    final bytes = await file.readAsBytes();
    await Printing.layoutPdf(onLayout: (_) async => bytes);
  }

  static Future<String> downloadFile(File file) async {
    try {
      // Request storage permission for Android
      if (Platform.isAndroid) {
        final permission = await Permission.storage.request();
        if (!permission.isGranted) {
          // Try with manage external storage permission for Android 11+
          final managePermission = await Permission.manageExternalStorage
              .request();
          if (!managePermission.isGranted) {
            throw Exception('Storage permission denied');
          }
        }
      }

      // Get the Downloads directory
      Directory? downloadsDir;

      if (Platform.isAndroid) {
        // For Android, use Downloads directory
        downloadsDir = Directory('/storage/emulated/0/Download');

        // Check if the standard Downloads directory exists
        if (!await downloadsDir.exists()) {
          // Fallback to app's external directory
          downloadsDir = await getExternalStorageDirectory();
          if (downloadsDir != null) {
            downloadsDir = Directory('${downloadsDir.path}/Download');
            if (!await downloadsDir.exists()) {
              await downloadsDir.create(recursive: true);
            }
          }
        }
      } else {
        // For other platforms, use app documents directory
        downloadsDir = await getApplicationDocumentsDirectory();
      }

      if (downloadsDir == null) {
        throw Exception('Could not access downloads directory');
      }

      // Create destination file path
      final fileName = file.path.split('/').last;
      final destinationPath = '${downloadsDir.path}/$fileName';

      // Copy the file to Downloads directory
      await file.copy(destinationPath);

      return destinationPath;
    } catch (e) {
      // If download fails, fallback to sharing
      await shareFile(file);
      throw Exception('Download failed: $e');
    }
  }
}
