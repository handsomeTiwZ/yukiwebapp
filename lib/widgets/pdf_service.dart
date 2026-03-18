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

    final primaryColor = PdfColor.fromHex('#1A3B5D');

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape, // ใช้แนวนอนเพื่อให้พอดีกับคอลัมน์ที่เพิ่มขึ้น
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          // Header
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('บริษัท ยูกิ เอ็นจิเนียริ่ง จำกัด',
                      style: pw.TextStyle(font: fontBold, fontSize: 24, color: primaryColor)),
                  pw.SizedBox(height: 4),
                  pw.Text('รายงานสรุปยอดขาย',
                      style: pw.TextStyle(font: fontBold, fontSize: 16)),
                  pw.SizedBox(height: 4),
                  pw.Text('ช่วงวันที่: $dateRange',
                      style: pw.TextStyle(font: font, fontSize: 12, color: PdfColors.grey700)),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text('พิมพ์เมื่อ: ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}',
                      style: pw.TextStyle(font: font, fontSize: 10, color: PdfColors.grey600)),
                  pw.Text('รวมทั้งหมด: ${data.length} รายการ',
                      style: pw.TextStyle(font: font, fontSize: 10, color: PdfColors.grey600)),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 24),

          // Table
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(font: fontBold, color: PdfColors.white, fontSize: 11),
            headerDecoration: pw.BoxDecoration(color: primaryColor),
            cellStyle: pw.TextStyle(font: font, fontSize: 10),
            cellHeight: 25,
            cellAlignments: {
              0: pw.Alignment.center, // #
              1: pw.Alignment.centerLeft, // ID
              2: pw.Alignment.center, // วันที่สร้าง/เสร็จ
              3: pw.Alignment.centerLeft, // สถานที่
              4: pw.Alignment.centerLeft, // ประเภทงาน
              5: pw.Alignment.centerRight, // จำนวนเงิน
            },
            columnWidths: {
              0: const pw.FlexColumnWidth(0.5), // #
              1: const pw.FlexColumnWidth(1.5), // ID
              2: const pw.FlexColumnWidth(1.5), // Date
              3: const pw.FlexColumnWidth(2.5), // Location
              4: const pw.FlexColumnWidth(2.0), // Job Type
              5: const pw.FlexColumnWidth(1.5), // Amount
            },
            headers: ['#', 'เลขที่งาน', 'วันที่เสร็จงาน', 'สถานที่', 'ประเภทงาน', 'จำนวนเงิน'],
            data: [
              ...data.asMap().entries.map((entry) {
                final index = entry.key + 1;
                final item = entry.value;
                final dateStr = DateFormat('dd/MM/yyyy').format(item['date'] ?? item['dateTime'] ?? DateTime.now());
                
                return [
                  index.toString(),
                  (item['id']?.toString().length ?? 0) > 8 ? item['id'].substring(0, 8) : item['id'].toString(),
                  dateStr,
                  item['location'] ?? '-',
                  item['jobType'] ?? '-',
                  '${NumberFormat('#,##0').format(double.tryParse(item['quotationPrice']?.toString() ?? '0') ?? 0)} ฿',
                ];
              }),
              // Summary Row
              [
                '',
                '',
                '',
                '',
                'ยอดรวมสุทธิ',
                '${NumberFormat('#,##0').format(total)} ฿'
              ],
            ],
            // สีสลับแถว
            rowDecoration: pw.BoxDecoration(
              border: pw.Border(
                bottom: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
              ),
            ),
          ),
        ],
      ),
    );

    await Printing.layoutPdf(onLayout: (format) async => pdf.save());
  }
}
