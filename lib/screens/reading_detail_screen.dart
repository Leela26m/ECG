import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/ecg_reading.dart';
import '../services/storage_service.dart';
import '../services/pdf_export_service.dart';
import '../widgets/ecg_waveform_painter.dart';

class ReadingDetailScreen extends StatelessWidget {
  final ECGReading reading;

  const ReadingDetailScreen({super.key, required this.reading});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Container(
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: Colors.deepPurple),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: IconButton(
              icon: const Icon(Icons.picture_as_pdf_rounded, color: Colors.red),
              onPressed: () => _exportPDF(context),
            ),
          ),
          Container(
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: IconButton(
              icon: const Icon(Icons.share_rounded, color: Colors.deepPurple),
              onPressed: () => _sharePDF(context),
            ),
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.blue.shade50,
              Colors.purple.shade50,
              Colors.white,
            ],
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 100, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(context),
              const SizedBox(height: 20),
              _buildWaveformCard(context),
              const SizedBox(height: 20),
              _buildDetailsCard(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final statusColor = _getStatusColor(reading.classification);
    final gradient = _getStatusGradient(reading.classification);
    
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: gradient,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: statusColor.withOpacity(0.3),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Icon(Icons.favorite_rounded, size: 48, color: Colors.white),
            ),
            const SizedBox(height: 20),
            Text(
              reading.classificationText,
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: statusColor,
                letterSpacing: 0.5,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.calendar_today_rounded, size: 16, color: Colors.grey[500]),
                const SizedBox(width: 6),
                Text(
                  DateFormat('MMMM dd, yyyy - HH:mm:ss').format(reading.timestamp),
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildMetric('Heart Rate', '${reading.heartRate} BPM', Icons.favorite_rounded, Colors.red),
                if (reading.hrv != null)
                  _buildMetric('HRV', '${reading.hrv!.toStringAsFixed(1)} ms', Icons.show_chart_rounded, Colors.blue),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetric(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [color.withOpacity(0.1), color.withOpacity(0.05)],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 24, color: color),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWaveformCard(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.green.shade400, Colors.teal.shade400],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.green.withOpacity(0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.waves_rounded, color: Colors.white, size: 22),
                ),
                const SizedBox(width: 14),
                const Text(
                  'ECG Waveform',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Container(
              height: 250,
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade800, width: 2),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: CustomPaint(
                  painter: ECGWaveformPainter(data: reading.rawData),
                  size: Size.infinite,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailsCard(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.blue.shade400, Colors.cyan.shade400],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.blue.withOpacity(0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.info_rounded, color: Colors.white, size: 22),
                ),
                const SizedBox(width: 14),
                const Text(
                  'Complete Details',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            _buildDetailRow('Duration', '${reading.duration} seconds', Icons.timer_rounded),
            _buildDetailRow('Signal Quality', reading.signalQuality.name.toUpperCase(), Icons.signal_cellular_alt_rounded),
            if (reading.intervals.prInterval != null)
              _buildDetailRow('PR Interval', '${reading.intervals.prInterval!.toStringAsFixed(0)} ms', Icons.trending_flat_rounded),
            if (reading.intervals.qrsDuration != null)
              _buildDetailRow('QRS Duration', '${reading.intervals.qrsDuration!.toStringAsFixed(0)} ms', Icons.show_chart_rounded),
            if (reading.intervals.qtInterval != null)
              _buildDetailRow('QT Interval', '${reading.intervals.qtInterval!.toStringAsFixed(0)} ms', Icons.timeline_rounded),
            if (reading.intervals.qtcInterval != null)
              _buildDetailRow('QTc Interval', '${reading.intervals.qtcInterval!.toStringAsFixed(0)} ms', Icons.analytics_rounded),
            if (reading.symptoms.isNotEmpty)
              _buildDetailRow('Symptoms', reading.symptoms.join(', '), Icons.medical_services_rounded),
            if (reading.activity != null)
              _buildDetailRow('Activity', reading.activity!, Icons.directions_run_rounded),
            if (reading.notes != null && reading.notes!.isNotEmpty)
              _buildDetailRow('Notes', reading.notes!, Icons.note_rounded),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: Colors.grey.shade700),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: Colors.grey[700],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _exportPDF(BuildContext context) async {
    try {
      final storageService = StorageService();
      final user = await storageService.getUserProfile();

      if (user == null) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('User profile not found')),
        );
        return;
      }

      final pdfService = PDFExportService();
      await pdfService.printPDFReport(reading, user);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  Future<void> _sharePDF(BuildContext context) async {
    try {
      final storageService = StorageService();
      final user = await storageService.getUserProfile();

      if (user == null) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('User profile not found')),
        );
        return;
      }

      final pdfService = PDFExportService();
      await pdfService.sharePDFReport(reading, user);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  Color _getStatusColor(RhythmClassification classification) {
    switch (classification) {
      case RhythmClassification.normalSinusRhythm:
        return Colors.green;
      case RhythmClassification.atrialFibrillation:
      case RhythmClassification.stElevationMyocardialInfarction:
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  LinearGradient _getStatusGradient(RhythmClassification classification) {
    switch (classification) {
      case RhythmClassification.normalSinusRhythm:
        return LinearGradient(
          colors: [Colors.green.shade400, Colors.teal.shade400],
        );
      case RhythmClassification.atrialFibrillation:
      case RhythmClassification.stElevationMyocardialInfarction:
        return LinearGradient(
          colors: [Colors.red.shade400, Colors.pink.shade400],
        );
      default:
        return LinearGradient(
          colors: [Colors.orange.shade400, Colors.deepOrange.shade400],
        );
    }
  }
}
