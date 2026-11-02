import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/transaction.dart';
import '../utils/formatters.dart';

/// Turns the transactions into a CSV file and opens the phone's share sheet.
class ExportService {
  static String _two(int n) => n.toString().padLeft(2, '0');

  static String _cell(String value) {
    var s = value;
    // Stops spreadsheets from running text that starts like a formula.
    if (s.isNotEmpty && '=+-@'.contains(s[0])) s = "'$s";
    if (s.contains(',') ||
        s.contains('"') ||
        s.contains('\n') ||
        s.contains('\r')) {
      s = '"${s.replaceAll('"', '""')}"';
    }
    return s;
  }

  static String buildCsv(List<Transaction> items) {
    final c = Fmt.current;
    final lines = <String>['Date,Type,Category,Title,Amount,Currency'];
    for (final t in items) {
      final d = t.date;
      lines.add([
        '${d.year}-${_two(d.month)}-${_two(d.day)}',
        t.isExpense ? 'Expense' : 'Income',
        t.category.name,
        _cell(t.title),
        t.amount.toStringAsFixed(c.decimals),
        c.code,
      ].join(','));
    }
    return lines.join('\n');
  }

  static Future<void> shareCsv(List<Transaction> items) async {
    final now = DateTime.now();
    final name =
        'spendly_transactions_${now.year}-${_two(now.month)}-${_two(now.day)}.csv';
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$name');
    // The first three bytes help Excel read accents correctly.
    await file.writeAsBytes([0xEF, 0xBB, 0xBF, ...utf8.encode(buildCsv(items))]);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'text/csv')],
        subject: 'Spendly transactions',
        text: 'My Spendly transactions',
      ),
    );
  }
}
