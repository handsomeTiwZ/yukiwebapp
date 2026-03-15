import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class PdfService {
  static Future<void> exportSalesPdf({
    required List data,
    required double total,
    required String dateRange,
  }) async {
    final pdf = pw.Document();
    // โหลด Font ภาษาไทย (Sarabun) เพื่อให้พิมพ์ไทยได้
    final font = await PdfGoogleFonts.sarabunRegular();
    final fontBold = await PdfGoogleFonts.sarabunBold();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          pw.Center(
            child: pw.Column(children: [
              pw.Text('รายงานสรุปยอดขาย',
                  style: pw.TextStyle(font: fontBold, fontSize: 22)),
              pw.Text('บริษัท ยูกิ เอ็นจิเนียริ่ง จำกัด',
                  style: pw.TextStyle(font: font, fontSize: 16)),
              pw.Text('ช่วงวันที่: $dateRange',
                  style: pw.TextStyle(font: font, fontSize: 12)),
              pw.SizedBox(height: 20),
            ]),
          ),
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(font: fontBold, color: PdfColors.white),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.blueGrey),
            cellStyle: pw.TextStyle(font: font),
            columnWidths: {
              0: const pw.FlexColumnWidth(1),
              1: const pw.FlexColumnWidth(3),
              2: const pw.FlexColumnWidth(2),
              3: const pw.FlexColumnWidth(2),
            },
            headers: ['ID', 'สถานที่', 'ประเภทงาน', 'ยอดเงิน'],
            data: [
              ...data.map((item) => [
                    item['id'].toString().substring(0, 5),
                    item['location'] ?? '-',
                    item['jobType'] ?? '-',
                    '${NumberFormat('#,###').format(double.tryParse(item['quotationPrice']?.toString() ?? '0'))} ฿',
                  ]),
              [
                '',
                '',
                'ยอดรวมสุทธิ',
                '${NumberFormat('#,###').format(total)} ฿'
              ],
            ],
          ),
        ],
      ),
    );

    await Printing.layoutPdf(onLayout: (format) async => pdf.save());
  }
}
