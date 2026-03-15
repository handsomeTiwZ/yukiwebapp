import 'package:flutter/services.dart';
import 'package:excel/excel.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class ExportHelper {
  static void copyToClipboard(
      List<String> headers, List<List<String>> dataRows) {
    String content = headers.join("\t") + "\n";
    for (var row in dataRows) {
      content += row.join("\t") + "\n";
    }
    Clipboard.setData(ClipboardData(text: content));
  }

  static void exportToExcel(
      List<String> headers, List<List<String>> dataRows, String fileName) {
    var excel = Excel.createExcel();
    Sheet sheetObject = excel['Sheet1'];

    // แก้ไขบรรทัด appendRow ให้ใช้ TextCellValue
    sheetObject.appendRow(headers.map((e) => TextCellValue(e)).toList());

    for (var row in dataRows) {
      sheetObject.appendRow(row.map((e) => TextCellValue(e)).toList());
    }

    excel.save(fileName: "$fileName.xlsx");
  }

  static Future<void> exportToPdf(
      String title, List<String> headers, List<List<String>> dataRows) async {
    final pdf = pw.Document();
    final font = await PdfGoogleFonts.sarabunRegular();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) => [
          pw.Header(
              level: 0,
              child: pw.Text(title,
                  style: pw.TextStyle(font: font, fontSize: 22))),
          pw.SizedBox(height: 10),
          pw.TableHelper.fromTextArray(
            headers: headers,
            data: dataRows,
            headerStyle:
                pw.TextStyle(font: font, fontWeight: pw.FontWeight.bold),
            cellStyle: pw.TextStyle(font: font),
          ),
        ],
      ),
    );
    await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => pdf.save());
  }
}
