import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../core/utils/format.dart';
import '../../data/repositories/repositories.dart';

String attestationPayload(BookingView v) =>
    'MOBILO|booking:${v.booking.id}|plate:${v.vehicle.plate}|client:${v.client.id}|${fmtDate(v.booking.startDate)}-${fmtDate(v.booking.endDate)}';

/// Attestation numérique de location (PDF + QR), générée hors-ligne.
Future<void> printAttestation(BookingView v) async {
  final doc = pw.Document();
  final code = sha256Hex(attestationPayload(v)).substring(0, 16).toUpperCase();
  pw.Widget row(String a, String b) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 4),
        child: pw.Row(children: [
          pw.SizedBox(width: 150, child: pw.Text(a, style: const pw.TextStyle(color: PdfColors.grey700))),
          pw.Expanded(child: pw.Text(b, style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
        ]),
      );
  doc.addPage(pw.Page(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(40),
    build: (ctx) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
      pw.Text('VROOM', style: pw.TextStyle(fontSize: 26, fontWeight: pw.FontWeight.bold)),
      pw.SizedBox(height: 4),
      pw.Text('Attestation numerique de location de vehicule', style: const pw.TextStyle(fontSize: 14)),
      pw.Divider(),
      pw.SizedBox(height: 10),
      row('Reservation', '#${v.booking.id}'),
      row('Locataire', v.client.fullName),
      row('Telephone', v.client.phone),
      row('Vehicule', '${v.vehicle.brand} ${v.vehicle.model} (${v.vehicle.year})'),
      row('Immatriculation', v.vehicle.plate),
      row('Periode', '${fmtDate(v.booking.startDate)} au ${fmtDate(v.booking.endDate)}'),
      row('Statut', statusLabel(v.booking.status)),
      row('Chauffeur', v.booking.withDriver ? 'Oui (Chauffeur+)' : 'Non (self-drive)'),
      pw.SizedBox(height: 24),
      pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.BarcodeWidget(barcode: pw.Barcode.qrCode(), data: attestationPayload(v), width: 120, height: 120),
        pw.SizedBox(width: 20),
        pw.Expanded(
          child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Text('Code de verification : $code', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 6),
            pw.Text('A presenter lors des controles routiers avec la CNI, le permis de conduire, la carte grise et l\'assurance du vehicule.'),
          ]),
        ),
      ]),
      pw.Spacer(),
      pw.Text('Document genere par le prototype academique Vroom - aucune valeur juridique.',
          style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600)),
    ]),
  ));
  await Printing.layoutPdf(onLayout: (_) async => doc.save(), name: 'attestation-vroom-${v.booking.id}.pdf');
}
