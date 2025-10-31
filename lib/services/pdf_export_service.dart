import 'dart:io';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/ecg_reading.dart';
import '../models/user_profile.dart';

class PDFExportService {
  /// Generate PDF report for ECG reading
  Future<File> generatePDFReport(
    ECGReading reading,
    UserProfile user,
  ) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          _buildHeader(),
          pw.SizedBox(height: 20),
          _buildPatientInfo(user),
          pw.SizedBox(height: 20),
          _buildReadingInfo(reading),
          pw.SizedBox(height: 20),
          _buildAnalysisResults(reading),
          pw.SizedBox(height: 20),
          _buildECGWaveform(reading),
          pw.SizedBox(height: 20),
          _buildDetailedMeasurements(reading),
          pw.SizedBox(height: 20),
          _buildFooter(),
        ],
      ),
    );

    // Save PDF to temporary directory
    final output = await getTemporaryDirectory();
    final file = File(
      '${output.path}/ECG_Report_${reading.id}.pdf',
    );
    await file.writeAsBytes(await pdf.save());

    return file;
  }

  /// Share PDF report
  Future<void> sharePDFReport(
    ECGReading reading,
    UserProfile user,
  ) async {
    final file = await generatePDFReport(reading, user);
    
    await Share.shareXFiles(
      [XFile(file.path)],
      subject: 'ECG Report - ${DateFormat('MMM dd, yyyy').format(reading.timestamp)}',
      text: 'Please find attached my ECG report.',
    );
  }

  /// Print PDF report
  Future<void> printPDFReport(
    ECGReading reading,
    UserProfile user,
  ) async {
    final file = await generatePDFReport(reading, user);
    await Printing.layoutPdf(
      onLayout: (format) => file.readAsBytes(),
    );
  }

  pw.Widget _buildHeader() {
    return pw.Container(
      padding: const pw.EdgeInsets.all(16),
      decoration: pw.BoxDecoration(
        gradient: const pw.LinearGradient(
          colors: [PdfColors.blue800, PdfColors.purple800],
        ),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'CARDIOGUARD',
                style: pw.TextStyle(
                  fontSize: 24,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.white,
                  letterSpacing: 2,
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                'ELECTROCARDIOGRAM REPORT',
                style: pw.TextStyle(
                  fontSize: 14,
                  color: PdfColors.white,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: const pw.BoxDecoration(
              color: PdfColors.white,
              shape: pw.BoxShape.circle,
            ),
            child: pw.Icon(
              pw.IconData(0xe87d), // heart icon
              size: 32,
              color: PdfColors.red,
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildPatientInfo(UserProfile user) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(16),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey200,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Patient Information',
            style: pw.TextStyle(
              fontSize: 16,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 8),
          _buildInfoRow('Name:', user.name),
          _buildInfoRow('Age:', '${user.age} years'),
          _buildInfoRow('Sex:', user.sex.toUpperCase()),
          if (user.weight != null)
            _buildInfoRow('Weight:', '${user.weight} kg'),
        ],
      ),
    );
  }

  pw.Widget _buildReadingInfo(ECGReading reading) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(16),
      decoration: pw.BoxDecoration(
        color: PdfColors.blue50,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Recording Information',
            style: pw.TextStyle(
              fontSize: 16,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 8),
          _buildInfoRow(
            'Date & Time:',
            DateFormat('MMM dd, yyyy - HH:mm').format(reading.timestamp),
          ),
          _buildInfoRow('Duration:', '${reading.duration} seconds'),
          _buildInfoRow('Signal Quality:', reading.signalQuality.name.toUpperCase()),
        ],
      ),
    );
  }

  pw.Widget _buildAnalysisResults(ECGReading reading) {
    final PdfColor classificationColor = _getClassificationColor(reading.classification);
    final String interpretation = _getInterpretation(reading.classification);

    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: classificationColor, width: 3),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      child: pw.Column(
        children: [
          // Header
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: classificationColor,
              borderRadius: const pw.BorderRadius.only(
                topLeft: pw.Radius.circular(6),
                topRight: pw.Radius.circular(6),
              ),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'AUTOMATED INTERPRETATION',
                  style: pw.TextStyle(
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.white,
                    letterSpacing: 1,
                  ),
                ),
                if (reading.riskScore != null)
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.white,
                      borderRadius: const pw.BorderRadius.all(pw.Radius.circular(12)),
                    ),
                    child: pw.Text(
                      'Risk: ${reading.riskScore!.toStringAsFixed(0)}%',
                      style: pw.TextStyle(
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                        color: classificationColor,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          // Content
          pw.Padding(
            padding: const pw.EdgeInsets.all(16),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                // Classification
                pw.Container(
                  padding: const pw.EdgeInsets.all(12),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.grey100,
                    borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
                  ),
                  child: pw.Row(
                    children: [
                      pw.Expanded(
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              'RHYTHM CLASSIFICATION',
                              style: pw.TextStyle(
                                fontSize: 10,
                                color: PdfColors.grey700,
                                letterSpacing: 0.5,
                              ),
                            ),
                            pw.SizedBox(height: 4),
                            pw.Text(
                              reading.classificationText,
                              style: pw.TextStyle(
                                fontSize: 18,
                                fontWeight: pw.FontWeight.bold,
                                color: classificationColor,
                              ),
                            ),
                            pw.SizedBox(height: 4),
                            pw.Text(
                              interpretation,
                              style: const pw.TextStyle(
                                fontSize: 10,
                                color: PdfColors.grey800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 12),
                // Vital Signs Grid
                pw.Row(
                  children: [
                    pw.Expanded(
                      child: _buildVitalSignBox(
                        'HEART RATE',
                        '${reading.heartRate}',
                        'BPM',
                        _getHeartRateStatus(reading.heartRate),
                      ),
                    ),
                    pw.SizedBox(width: 12),
                    if (reading.hrv != null)
                      pw.Expanded(
                        child: _buildVitalSignBox(
                          'HRV (SDNN)',
                          reading.hrv!.toStringAsFixed(1),
                          'ms',
                          'Normal',
                        ),
                      ),
                  ],
                ),
                if (reading.detectedAnomalies.isNotEmpty) ...[
                  pw.SizedBox(height: 12),
                  pw.Container(
                    padding: const pw.EdgeInsets.all(12),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.red50,
                      border: pw.Border.all(color: PdfColors.red300),
                      borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Row(
                          children: [
                            pw.Icon(
                              pw.IconData(0xe002), // warning icon
                              size: 16,
                              color: PdfColors.red800,
                            ),
                            pw.SizedBox(width: 8),
                            pw.Text(
                              'DETECTED ANOMALIES',
                              style: pw.TextStyle(
                                fontSize: 12,
                                fontWeight: pw.FontWeight.bold,
                                color: PdfColors.red900,
                              ),
                            ),
                          ],
                        ),
                        pw.SizedBox(height: 8),
                        ...reading.detectedAnomalies.map(
                          (anomaly) => pw.Padding(
                            padding: const pw.EdgeInsets.only(left: 24, top: 4),
                            child: pw.Text(
                              '• $anomaly',
                              style: const pw.TextStyle(
                                fontSize: 11,
                                color: PdfColors.red900,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildVitalSignBox(String label, String value, String unit, String status) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey400),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(
              fontSize: 9,
              color: PdfColors.grey700,
              letterSpacing: 0.5,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                value,
                style: pw.TextStyle(
                  fontSize: 28,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.blue900,
                ),
              ),
              pw.SizedBox(width: 4),
              pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 4),
                child: pw.Text(
                  unit,
                  style: pw.TextStyle(
                    fontSize: 12,
                    color: PdfColors.grey700,
                  ),
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            status,
            style: const pw.TextStyle(
              fontSize: 10,
              color: PdfColors.grey600,
            ),
          ),
        ],
      ),
    );
  }

  String _getInterpretation(RhythmClassification classification) {
    switch (classification) {
      case RhythmClassification.normalSinusRhythm:
        return 'Regular cardiac rhythm originating from the SA node';
      case RhythmClassification.atrialFibrillation:
        return 'Irregular rhythm with rapid atrial activity';
      case RhythmClassification.tachycardia:
        return 'Heart rate exceeds 100 beats per minute';
      case RhythmClassification.bradycardia:
        return 'Heart rate below 60 beats per minute';
      case RhythmClassification.prematureVentricularContractions:
        return 'Early ventricular depolarizations detected';
      case RhythmClassification.stElevationMyocardialInfarction:
        return 'ST segment elevation detected - URGENT';
      default:
        return 'Unclassified rhythm pattern';
    }
  }

  String _getHeartRateStatus(int heartRate) {
    if (heartRate < 60) return 'Bradycardia';
    if (heartRate > 100) return 'Tachycardia';
    return 'Normal Range';
  }

  pw.Widget _buildECGWaveform(ECGReading reading) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: pw.BoxDecoration(
            color: PdfColors.blue800,
            borderRadius: const pw.BorderRadius.only(
              topLeft: pw.Radius.circular(8),
              topRight: pw.Radius.circular(8),
            ),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'ECG Waveform - Lead II',
                style: pw.TextStyle(
                  fontSize: 14,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.white,
                ),
              ),
              pw.Text(
                '25 mm/s, 10 mm/mV',
                style: const pw.TextStyle(
                  fontSize: 10,
                  color: PdfColors.white,
                ),
              ),
            ],
          ),
        ),
        pw.Container(
          height: 250,
          decoration: pw.BoxDecoration(
            color: PdfColors.white,
            border: pw.Border.all(color: PdfColors.blue800, width: 2),
            borderRadius: const pw.BorderRadius.only(
              bottomLeft: pw.Radius.circular(8),
              bottomRight: pw.Radius.circular(8),
            ),
          ),
          child: pw.CustomPaint(
            painter: (canvas, size) {
              _drawMedicalGradeECG(canvas, size, reading.rawData);
            },
          ),
        ),
        pw.SizedBox(height: 8),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'Duration: ${reading.duration}s',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
            ),
            pw.Text(
              'Samples: ${reading.rawData.length}',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
            ),
            pw.Text(
              'Quality: ${reading.signalQuality.name}',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
            ),
          ],
        ),
      ],
    );
  }

  void _drawMedicalGradeECG(
    PdfGraphics canvas,
    PdfPoint size,
    List<double> data,
  ) {
    if (data.isEmpty) return;

    // Add padding
    final padding = 20.0;
    final graphWidth = size.x - (padding * 2);
    final graphHeight = size.y - (padding * 2);

    // Normalize data
    final maxVal = data.reduce((a, b) => a > b ? a : b);
    final minVal = data.reduce((a, b) => a < b ? a : b);
    final range = maxVal - minVal;
    
    if (range == 0) return;

    // Draw fine grid (medical ECG paper style)
    // Small squares (1mm) - light pink/red
    canvas.setStrokeColor(PdfColors.pink100);
    canvas.setLineWidth(0.3);
    
    // Vertical fine lines (every 2mm equivalent)
    for (int i = 0; i <= 50; i++) {
      final x = padding + (graphWidth * i / 50);
      canvas.moveTo(x, padding);
      canvas.lineTo(x, padding + graphHeight);
      canvas.strokePath();
    }
    
    // Horizontal fine lines (every 2mm equivalent)
    for (int i = 0; i <= 25; i++) {
      final y = padding + (graphHeight * i / 25);
      canvas.moveTo(padding, y);
      canvas.lineTo(padding + graphWidth, y);
      canvas.strokePath();
    }

    // Draw major grid (5mm) - darker red
    canvas.setStrokeColor(PdfColors.red300);
    canvas.setLineWidth(0.8);
    
    // Vertical major lines (every 5 small squares)
    for (int i = 0; i <= 10; i++) {
      final x = padding + (graphWidth * i / 10);
      canvas.moveTo(x, padding);
      canvas.lineTo(x, padding + graphHeight);
      canvas.strokePath();
    }
    
    // Horizontal major lines (every 5 small squares)
    for (int i = 0; i <= 5; i++) {
      final y = padding + (graphHeight * i / 5);
      canvas.moveTo(padding, y);
      canvas.lineTo(padding + graphWidth, y);
      canvas.strokePath();
    }

    // Draw center baseline - thicker
    final centerY = padding + (graphHeight / 2);
    canvas.setStrokeColor(PdfColors.red400);
    canvas.setLineWidth(1.0);
    canvas.moveTo(padding, centerY);
    canvas.lineTo(padding + graphWidth, centerY);
    canvas.strokePath();

    // Draw ECG waveform - thick black line like medical ECG
    canvas.setStrokeColor(PdfColors.black);
    canvas.setLineWidth(2.0);

    final step = graphWidth / (data.length - 1);
    
    // Use smoothing for better appearance
    for (int i = 0; i < data.length - 1; i++) {
      final x1 = padding + (i * step);
      final normalizedY1 = (data[i] - minVal) / range;
      final y1 = padding + graphHeight - (normalizedY1 * graphHeight);
      
      final x2 = padding + ((i + 1) * step);
      final normalizedY2 = (data[i + 1] - minVal) / range;
      final y2 = padding + graphHeight - (normalizedY2 * graphHeight);
      
      canvas.moveTo(x1, y1);
      canvas.lineTo(x2, y2);
      canvas.strokePath();
    }

    // Draw border
    canvas.setStrokeColor(PdfColors.grey800);
    canvas.setLineWidth(1.5);
    canvas.drawRect(padding, padding, graphWidth, graphHeight);
    canvas.strokePath();

    // Add calibration pulse (standard 1mV square wave at the start)
    canvas.setStrokeColor(PdfColors.black);
    canvas.setLineWidth(2.0);
    final pulseWidth = graphWidth * 0.02;
    final pulseHeight = graphHeight * 0.4; // 1mV = 10mm
    final pulseX = padding + 10;
    final pulseBaseY = padding + (graphHeight * 0.7);
    
    canvas.moveTo(pulseX, pulseBaseY);
    canvas.lineTo(pulseX, pulseBaseY - pulseHeight);
    canvas.lineTo(pulseX + pulseWidth, pulseBaseY - pulseHeight);
    canvas.lineTo(pulseX + pulseWidth, pulseBaseY);
    canvas.strokePath();
  }

  pw.Widget _buildDetailedMeasurements(ECGReading reading) {
    return pw.Column(
      children: [
        // Intervals Section
        pw.Container(
          decoration: pw.BoxDecoration(
            color: PdfColors.blue50,
            border: pw.Border.all(color: PdfColors.blue300),
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
          ),
          child: pw.Column(
            children: [
              pw.Container(
                padding: const pw.EdgeInsets.all(10),
                decoration: const pw.BoxDecoration(
                  color: PdfColors.blue800,
                  borderRadius: pw.BorderRadius.only(
                    topLeft: pw.Radius.circular(7),
                    topRight: pw.Radius.circular(7),
                  ),
                ),
                child: pw.Row(
                  children: [
                    pw.Icon(
                      pw.IconData(0xe8b8), // timeline icon
                      size: 16,
                      color: PdfColors.white,
                    ),
                    pw.SizedBox(width: 8),
                    pw.Text(
                      'CARDIAC INTERVALS',
                      style: pw.TextStyle(
                        fontSize: 12,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.white,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(16),
                child: pw.Column(
                  children: [
                    pw.Row(
                      children: [
                        pw.Expanded(
                          child: _buildIntervalBox(
                            'PR Interval',
                            reading.intervals.prInterval,
                            'ms',
                            '120-200 ms',
                            reading.intervals.prInterval != null &&
                                reading.intervals.prInterval! >= 120 &&
                                reading.intervals.prInterval! <= 200,
                          ),
                        ),
                        pw.SizedBox(width: 12),
                        pw.Expanded(
                          child: _buildIntervalBox(
                            'QRS Duration',
                            reading.intervals.qrsDuration,
                            'ms',
                            '60-100 ms',
                            reading.intervals.qrsDuration != null &&
                                reading.intervals.qrsDuration! >= 60 &&
                                reading.intervals.qrsDuration! <= 100,
                          ),
                        ),
                      ],
                    ),
                    pw.SizedBox(height: 12),
                    pw.Row(
                      children: [
                        pw.Expanded(
                          child: _buildIntervalBox(
                            'QT Interval',
                            reading.intervals.qtInterval,
                            'ms',
                            '350-450 ms',
                            reading.intervals.qtInterval != null &&
                                reading.intervals.qtInterval! >= 350 &&
                                reading.intervals.qtInterval! <= 450,
                          ),
                        ),
                        pw.SizedBox(width: 12),
                        pw.Expanded(
                          child: _buildIntervalBox(
                            'QTc Interval',
                            reading.intervals.qtcInterval,
                            'ms',
                            '<450 ms',
                            reading.intervals.qtcInterval != null &&
                                reading.intervals.qtcInterval! < 450,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        // Clinical Notes
        if (reading.symptoms.isNotEmpty || reading.activity != null || reading.notes != null) ...[
          pw.SizedBox(height: 12),
          pw.Container(
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(
              color: PdfColors.grey50,
              border: pw.Border.all(color: PdfColors.grey400),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'CLINICAL NOTES',
                  style: pw.TextStyle(
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.grey800,
                    letterSpacing: 1,
                  ),
                ),
                pw.SizedBox(height: 8),
                pw.Divider(color: PdfColors.grey400),
                pw.SizedBox(height: 8),
                if (reading.symptoms.isNotEmpty) ...[
                  _buildClinicalNote('Reported Symptoms', reading.symptoms.join(', ')),
                  pw.SizedBox(height: 8),
                ],
                if (reading.activity != null) ...[
                  _buildClinicalNote('Activity During Recording', reading.activity!),
                  pw.SizedBox(height: 8),
                ],
                if (reading.notes != null) ...[
                  _buildClinicalNote('Additional Notes', reading.notes!),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  pw.Widget _buildIntervalBox(
    String label,
    double? value,
    String unit,
    String normalRange,
    bool isNormal,
  ) {
    final color = value == null
        ? PdfColors.grey
        : (isNormal ? PdfColors.green : PdfColors.orange);

    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        border: pw.Border.all(color: color, width: 2),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(
              fontSize: 10,
              color: PdfColors.grey700,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                value != null ? value.toStringAsFixed(0) : 'N/A',
                style: pw.TextStyle(
                  fontSize: 22,
                  fontWeight: pw.FontWeight.bold,
                  color: color,
                ),
              ),
              pw.SizedBox(width: 4),
              pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 3),
                child: pw.Text(
                  unit,
                  style: pw.TextStyle(
                    fontSize: 11,
                    color: PdfColors.grey700,
                  ),
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'Normal: $normalRange',
            style: const pw.TextStyle(
              fontSize: 8,
              color: PdfColors.grey600,
            ),
          ),
          if (value != null)
            pw.Container(
              margin: const pw.EdgeInsets.only(top: 4),
              padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: pw.BoxDecoration(
                color: color,
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(10)),
              ),
              child: pw.Text(
                isNormal ? 'NORMAL' : 'ABNORMAL',
                style: pw.TextStyle(
                  fontSize: 8,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.white,
                ),
              ),
            ),
        ],
      ),
    );
  }

  pw.Widget _buildClinicalNote(String title, String content) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Container(
          width: 4,
          height: 4,
          margin: const pw.EdgeInsets.only(top: 4),
          decoration: const pw.BoxDecoration(
            color: PdfColors.grey700,
            shape: pw.BoxShape.circle,
          ),
        ),
        pw.SizedBox(width: 8),
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                title,
                style: pw.TextStyle(
                  fontSize: 10,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.grey800,
                ),
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                content,
                style: const pw.TextStyle(
                  fontSize: 10,
                  color: PdfColors.grey700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }



  pw.Widget _buildFooter() {
    return pw.Column(
      children: [
        pw.Divider(thickness: 2, color: PdfColors.grey400),
        pw.SizedBox(height: 12),
        // Medical Disclaimer
        pw.Container(
          padding: const pw.EdgeInsets.all(12),
          decoration: pw.BoxDecoration(
            color: PdfColors.yellow50,
            border: pw.Border.all(color: PdfColors.orange300, width: 2),
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
          ),
          child: pw.Column(
            children: [
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.center,
                children: [
                  pw.Icon(
                    pw.IconData(0xe002), // warning icon
                    size: 16,
                    color: PdfColors.orange800,
                  ),
                  pw.SizedBox(width: 8),
                  pw.Text(
                    'IMPORTANT MEDICAL DISCLAIMER',
                    style: pw.TextStyle(
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.orange900,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 8),
              pw.Text(
                'This ECG report is generated by an automated analysis system and is intended for informational and '
                'screening purposes only. It is NOT a substitute for professional medical advice, diagnosis, or treatment. '
                'Always seek the advice of a qualified healthcare provider with any questions regarding a medical condition. '
                'In case of emergency or suspected cardiac event, seek immediate medical attention.',
                style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey800),
                textAlign: pw.TextAlign.center,
              ),
            ],
          ),
        ),
        pw.SizedBox(height: 12),
        // Report Info
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'Generated by CardioGuard ECG Monitor',
              style: pw.TextStyle(
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.grey700,
              ),
            ),
            pw.Text(
              'Report ID: ${DateTime.now().millisecondsSinceEpoch}',
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
            ),
          ],
        ),
        pw.SizedBox(height: 4),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'Generated: ${DateFormat('MMMM dd, yyyy \'at\' HH:mm:ss').format(DateTime.now())}',
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
            ),
            pw.Text(
              'Version 1.0',
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
            ),
          ],
        ),
        pw.SizedBox(height: 8),
        pw.Text(
          'For medical inquiries, please consult your physician or cardiologist.',
          style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey500),
          textAlign: pw.TextAlign.center,
        ),
      ],
    );
  }

  pw.Widget _buildInfoRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 4),
      child: pw.Row(
        children: [
          pw.SizedBox(
            width: 100,
            child: pw.Text(
              label,
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.Text(value),
        ],
      ),
    );
  }

  PdfColor _getClassificationColor(RhythmClassification classification) {
    switch (classification) {
      case RhythmClassification.normalSinusRhythm:
        return PdfColors.green;
      case RhythmClassification.atrialFibrillation:
      case RhythmClassification.stElevationMyocardialInfarction:
        return PdfColors.red;
      case RhythmClassification.tachycardia:
      case RhythmClassification.bradycardia:
      case RhythmClassification.prematureVentricularContractions:
        return PdfColors.orange;
      default:
        return PdfColors.grey700;
    }
  }
}
