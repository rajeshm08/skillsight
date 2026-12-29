import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../domain/resume_builder.dart';

class ResumePdfService {
  Future<Uint8List> buildPdf({
    required Iterable<ResumeSection> sections,
    String? summary,
  }) async {
    final latinFont = pw.Font.ttf(
      await rootBundle.load('assets/fonts/NotoSans.ttf'),
    );
    final tamilFont = pw.Font.ttf(
      await rootBundle.load('assets/fonts/NotoSansTamil.ttf'),
    );
    final document = pw.Document(
      theme: pw.ThemeData.withFont(
        base: latinFont,
        bold: latinFont,
        fontFallback: <pw.Font>[tamilFont],
      ),
    );
    final visibleSections = sections
        .where((section) => section.items.isNotEmpty)
        .toList();
    final cleanSummary = summary?.trim() ?? '';

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(42, 40, 42, 40),
        build: (context) => <pw.Widget>[
          pw.Text(
            'Resume',
            style: pw.TextStyle(
              fontSize: 22,
              fontWeight: pw.FontWeight.bold,
              color: PdfColor.fromHex('#0F3D3A'),
            ),
          ),
          if (cleanSummary.isNotEmpty) ...<pw.Widget>[
            pw.SizedBox(height: 10),
            pw.Text(cleanSummary),
          ],
          pw.SizedBox(height: 18),
          for (final section in visibleSections) ...<pw.Widget>[
            pw.Text(
              section.title,
              style: pw.TextStyle(
                fontSize: 14,
                fontWeight: pw.FontWeight.bold,
                color: PdfColor.fromHex('#0F3D3A'),
              ),
            ),
            pw.SizedBox(height: 6),
            for (final item in section.items) _itemWidget(item),
            pw.SizedBox(height: 12),
          ],
        ],
      ),
    );
    return document.save();
  }

  Future<bool> download({
    required Iterable<ResumeSection> sections,
    String? summary,
  }) async {
    final bytes = await buildPdf(sections: sections, summary: summary);
    return Printing.sharePdf(bytes: bytes, filename: 'skillsight-resume.pdf');
  }

  pw.Widget _itemWidget(ResumeItem item) {
    final qrData = item.qrData;
    if (qrData != null) {
      return pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 10),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: <pw.Widget>[
            pw.BarcodeWidget(
              barcode: pw.Barcode.qrCode(),
              data: qrData,
              width: 76,
              height: 76,
              drawText: false,
            ),
            pw.SizedBox(width: 12),
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: <pw.Widget>[
                  pw.Text(item.title),
                  for (final detail in item.details) pw.Text(detail),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 8),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: <pw.Widget>[
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: <pw.Widget>[
              pw.Expanded(child: pw.Text(item.title)),
              if (item.badge != null)
                pw.Text(item.badge!, style: const pw.TextStyle(fontSize: 9)),
            ],
          ),
          for (final detail in item.details)
            pw.Padding(
              padding: const pw.EdgeInsets.only(left: 8, top: 2),
              child: pw.Text(detail, style: const pw.TextStyle(fontSize: 9)),
            ),
        ],
      ),
    );
  }
}
