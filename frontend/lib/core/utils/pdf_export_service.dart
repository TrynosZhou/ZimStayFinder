import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:zimstay_finder/domain/models/listing_model.dart';

class PdfExportService {
  PdfExportService._();

  static Future<void> exportListings(
    List<ListingModel> listings, {
    String currency = 'USD',
    double zwgRate = 13.5,
  }) async {
    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Text(
              'ZimStay Finder — Property Listings',
              style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.SizedBox(height: 12),
          pw.Text('Generated: ${DateTime.now()}'),
          pw.SizedBox(height: 20),
          ...listings.map((l) {
            final price = currency == 'ZWG' ? l.price * zwgRate : l.price;
            final symbol = currency == 'ZWG' ? 'ZWG ' : r'$';
            return pw.Container(
              margin: const pw.EdgeInsets.only(bottom: 16),
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey300),
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(l.title,
                      style: pw.TextStyle(
                          fontSize: 16, fontWeight: pw.FontWeight.bold)),
                  pw.SizedBox(height: 4),
                  pw.Text('${l.town}, ${l.country}'),
                  pw.Text(
                      '$symbol${price.toStringAsFixed(2)}/month • ${l.bedrooms} bed ${l.propertyTypeLabel}'),
                  pw.SizedBox(height: 6),
                  pw.Text(l.description, maxLines: 4),
                ],
              ),
            );
          }),
        ],
      ),
    );
    await Printing.layoutPdf(onLayout: (format) async => doc.save());
  }
}
