import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/ecg_reading.dart';
import '../utils/constants.dart';
import '../services/storage_service.dart';
import '../widgets/ecg_waveform_painter.dart';

class ResultsScreen extends StatefulWidget {
  final ECGReading reading;

  const ResultsScreen({super.key, required this.reading});

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  final _storageService = StorageService();
  List<String> _selectedSymptoms = [];
  String? _selectedActivity;
  String? _notes;

  Future<void> _saveAdditionalInfo() async {
    final updatedReading = widget.reading.copyWith(
      symptoms: _selectedSymptoms,
      activity: _selectedActivity,
      notes: _notes,
    );

    await _storageService.updateECGReading(updatedReading);
    
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Reading saved successfully'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _showSymptomDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select Symptoms'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: commonSymptoms.map((symptom) {
              return CheckboxListTile(
                title: Text(symptom),
                value: _selectedSymptoms.contains(symptom),
                onChanged: (checked) {
                  setState(() {
                    if (checked == true) {
                      if (symptom == 'None') {
                        _selectedSymptoms.clear();
                      } else {
                        _selectedSymptoms.remove('None');
                      }
                      _selectedSymptoms.add(symptom);
                    } else {
                      _selectedSymptoms.remove(symptom);
                    }
                  });
                  Navigator.of(context).pop();
                  _showSymptomDialog();
                },
              );
            }).toList(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  void _showActivityDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select Activity'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: commonActivities.map((activity) {
              return RadioListTile<String>(
                title: Text(activity),
                value: activity,
                groupValue: _selectedActivity,
                onChanged: (value) {
                  setState(() => _selectedActivity = value);
                  Navigator.of(context).pop();
                },
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = _getStatusColor(widget.reading.classification);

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
            onPressed: () => Navigator.of(context).pop(true),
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
              icon: const Icon(Icons.share_rounded, color: Colors.deepPurple),
              onPressed: () {
                // Share functionality
              },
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
          padding: const EdgeInsets.fromLTRB(16, 100, 16, 100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildResultsCard(statusColor),
              const SizedBox(height: 20),
              // AI Insights Card - always show, either real or demo
              _buildAIInsightsCard(),
              const SizedBox(height: 20),
              _buildHeartRateCard(),
              const SizedBox(height: 20),
              _buildDetailedMeasurements(),
              const SizedBox(height: 20),
              _buildWaveformCard(),
              const SizedBox(height: 20),
              _buildAdditionalInfo(),
            ],
          ),
        ),
      ),
      floatingActionButton: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.deepPurple.shade600, Colors.purple.shade400],
          ),
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: Colors.deepPurple.withOpacity(0.4),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () async {
              await _saveAdditionalInfo();
              if (!mounted) return;
              Navigator.of(context).pop(true);
            },
            borderRadius: BorderRadius.circular(30),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check_circle_rounded, color: Colors.white, size: 24),
                  SizedBox(width: 12),
                  Text(
                    'Save & Done',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  Widget _buildResultsCard(Color statusColor) {
    final gradient = _getStatusGradient(widget.reading.classification);
    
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
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(28),
        child: Column(
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                gradient: gradient,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: statusColor.withOpacity(0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Icon(
                _getStatusIcon(widget.reading.classification),
                size: 50,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              widget.reading.classificationText,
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
                  DateFormat('MMM dd, yyyy - HH:mm').format(widget.reading.timestamp),
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            if (widget.reading.detectedAnomalies.isNotEmpty) ...[
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.orange.shade50, Colors.amber.shade50],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.orange.shade200, width: 1.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Colors.orange.shade400, Colors.amber.shade400],
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.warning_rounded, color: Colors.white, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Detected Anomalies',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: Colors.orange[900],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ...widget.reading.detectedAnomalies.map(
                      (anomaly) => Padding(
                        padding: const EdgeInsets.only(left: 40, top: 6),
                        child: Text(
                          '• $anomaly',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.orange[900],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (widget.reading.riskScore != null) ...[
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      _getRiskColor(widget.reading.riskScore!).withOpacity(0.1),
                      _getRiskColor(widget.reading.riskScore!).withOpacity(0.05),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _getRiskColor(widget.reading.riskScore!).withOpacity(0.3),
                    width: 1.5,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Risk Score: ',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey[700],
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '${widget.reading.riskScore!.toStringAsFixed(0)}/100',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: _getRiskColor(widget.reading.riskScore!),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildHeartRateCard() {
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
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.red.shade400, Colors.pink.shade400],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.red.withOpacity(0.3),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(Icons.favorite_rounded, color: Colors.white, size: 24),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Heart Rate',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${widget.reading.heartRate}',
                    style: const TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                      color: Colors.red,
                    ),
                  ),
                  const Text(
                    'BPM',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.red,
                    ),
                  ),
                ],
              ),
            ),
            if (widget.reading.hrv != null) ...[
              Container(
                width: 1,
                height: 100,
                color: Colors.grey.shade300,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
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
                      child: const Icon(Icons.show_chart_rounded, color: Colors.white, size: 24),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'HRV',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.reading.hrv!.toStringAsFixed(1),
                      style: const TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                    const Text(
                      'ms',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.blue,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDetailedMeasurements() {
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
                      colors: [Colors.indigo.shade400, Colors.purple.shade400],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.indigo.withOpacity(0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.timeline_rounded, color: Colors.white, size: 22),
                ),
                const SizedBox(width: 14),
                const Text(
                  'Detailed Measurements',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: _buildMeasurement(
                    'PR Interval',
                    widget.reading.intervals.prInterval,
                    'ms',
                    '120-200',
                    Colors.blue,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildMeasurement(
                    'QRS Duration',
                    widget.reading.intervals.qrsDuration,
                    'ms',
                    '80-120',
                    Colors.purple,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: _buildMeasurement(
                    'QT Interval',
                    widget.reading.intervals.qtInterval,
                    'ms',
                    '350-450',
                    Colors.orange,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildMeasurement(
                    'QTc Interval',
                    widget.reading.intervals.qtcInterval,
                    'ms',
                    '<450',
                    Colors.green,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMeasurement(
    String label,
    double? value,
    String unit,
    String normal,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withOpacity(0.1), color.withOpacity(0.05)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.grey[700],
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value != null ? '${value.toStringAsFixed(0)} $unit' : 'N/A',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Normal: $normal $unit',
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWaveformCard() {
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
              height: 200,
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade800, width: 2),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: CustomPaint(
                  painter: ECGWaveformPainter(
                    data: widget.reading.rawData,
                    isRecording: false,
                  ),
                  size: Size.infinite,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAdditionalInfo() {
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
                  'Additional Information',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            
            InkWell(
              onTap: _showSymptomDialog,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.red.shade400, Colors.pink.shade400],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.medical_services_rounded, color: Colors.white, size: 20),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Symptoms',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _selectedSymptoms.isEmpty
                                ? 'Tap to add'
                                : _selectedSymptoms.join(', '),
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: Colors.grey[400]),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 12),
            
            InkWell(
              onTap: _showActivityDialog,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.orange.shade400, Colors.amber.shade400],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.directions_run_rounded, color: Colors.white, size: 20),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Activity',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _selectedActivity ?? 'Tap to add',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: Colors.grey[400]),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 20),
            
            TextField(
              decoration: InputDecoration(
                labelText: 'Notes',
                labelStyle: const TextStyle(fontWeight: FontWeight.w600),
                hintText: 'Add any additional notes...',
                filled: true,
                fillColor: Colors.grey.shade50,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: Colors.grey.shade200),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: Colors.grey.shade200),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: Colors.deepPurple.shade400, width: 2),
                ),
              ),
              maxLines: 3,
              onChanged: (value) => _notes = value,
            ),
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(RhythmClassification classification) {
    switch (classification) {
      case RhythmClassification.normalSinusRhythm:
        return Colors.green;
      case RhythmClassification.atrialFibrillation:
      case RhythmClassification.stElevationMyocardialInfarction:
        return Colors.red;
      case RhythmClassification.tachycardia:
      case RhythmClassification.bradycardia:
      case RhythmClassification.prematureVentricularContractions:
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  IconData _getStatusIcon(RhythmClassification classification) {
    switch (classification) {
      case RhythmClassification.normalSinusRhythm:
        return Icons.check_circle;
      case RhythmClassification.atrialFibrillation:
      case RhythmClassification.stElevationMyocardialInfarction:
        return Icons.emergency;
      default:
        return Icons.warning;
    }
  }

  Color _getRiskColor(double risk) {
    if (risk < 30) return Colors.green;
    if (risk < 60) return Colors.orange;
    return Colors.red;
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
      case RhythmClassification.tachycardia:
      case RhythmClassification.bradycardia:
      case RhythmClassification.prematureVentricularContractions:
        return LinearGradient(
          colors: [Colors.orange.shade400, Colors.deepOrange.shade400],
        );
      default:
        return LinearGradient(
          colors: [Colors.grey.shade400, Colors.grey.shade300],
        );
    }
  }

  Widget _buildAIInsightsCard() {
    // Parse AI notes to extract analysis and clinical significance
    final notes = widget.reading.notes ?? '';
    String aiAnalysis = '';
    String clinicalSignificance = '';
    bool hasRealAI = false;
    
    if (notes.contains('AI Analysis:')) {
      hasRealAI = true;
      final parts = notes.split('Clinical Significance:');
      aiAnalysis = parts[0].replaceFirst('AI Analysis:', '').trim();
      if (parts.length > 1) {
        clinicalSignificance = parts[1].trim();
      }
    } else {
      // Generate demo/fallback analysis based on ECG data
      aiAnalysis = _generateFallbackAnalysis();
      clinicalSignificance = _generateFallbackSignificance();
    }

    // Determine urgency level from content
    String urgencyLevel = 'routine';
    Color urgencyColor = Colors.green;
    IconData urgencyIcon = Icons.info_outline;
    
    final lowerNotes = notes.toLowerCase();
    final lowerAnalysis = aiAnalysis.toLowerCase();
    if (lowerNotes.contains('emergency') || lowerNotes.contains('immediate') || lowerNotes.contains('urgent') ||
        lowerAnalysis.contains('emergency') || lowerAnalysis.contains('urgent')) {
      urgencyLevel = 'URGENT';
      urgencyColor = Colors.red;
      urgencyIcon = Icons.emergency;
    } else if (lowerNotes.contains('monitor') || lowerNotes.contains('follow up') ||
               lowerAnalysis.contains('monitor') || lowerAnalysis.contains('follow')) {
      urgencyLevel = 'Monitor';
      urgencyColor = Colors.orange;
      urgencyIcon = Icons.visibility;
    } else {
      urgencyLevel = 'Routine';
      urgencyColor = Colors.green;
      urgencyIcon = Icons.check_circle_outline;
    }

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.purple.shade400, Colors.blue.shade400],
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withOpacity(0.9),
              Colors.white.withOpacity(0.95),
            ],
          ),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.purple.shade400, Colors.blue.shade400],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.purple.withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.psychology,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'AI Insights',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.auto_awesome, size: 14, color: Colors.purple),
                          const SizedBox(width: 4),
                          Text(
                            hasRealAI ? 'Powered by Perplexity AI' : 'Basic Analysis (AI on next recording)',
                            style: TextStyle(
                              fontSize: 12,
                              color: hasRealAI ? Colors.purple : Colors.grey.shade600,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: urgencyColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: urgencyColor, width: 1.5),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(urgencyIcon, size: 14, color: urgencyColor),
                      const SizedBox(width: 4),
                      Text(
                        urgencyLevel,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: urgencyColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            
            // AI Analysis
            if (aiAnalysis.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.blue.shade100, width: 1),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.analytics_outlined, 
                          size: 18, 
                          color: Colors.blue.shade700,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Analysis',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue.shade700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      aiAnalysis,
                      style: const TextStyle(
                        fontSize: 15,
                        height: 1.5,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            
            // Clinical Significance
            if (clinicalSignificance.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.purple.shade50,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.purple.shade100, width: 1),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.medical_information_outlined, 
                          size: 18, 
                          color: Colors.purple.shade700,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Clinical Significance',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.purple.shade700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      clinicalSignificance,
                      style: const TextStyle(
                        fontSize: 15,
                        height: 1.5,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            
            // Disclaimer
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.amber.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.amber.shade200, width: 1),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, size: 16, color: Colors.amber.shade900),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      hasRealAI
                        ? 'This is AI-generated analysis for informational purposes. Always consult a healthcare professional for medical advice.'
                        : 'Full AI analysis will appear on your next ECG recording. This is basic automated analysis.',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.amber.shade900,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _generateFallbackAnalysis() {
    final hr = widget.reading.heartRate;
    final classification = widget.reading.classification;
    final hrv = widget.reading.hrv;
    
    String analysis = 'ECG recording shows ';
    
    // Heart rate assessment
    if (hr < 60) {
      analysis += 'bradycardia with a heart rate of $hr BPM, which is below the normal resting range. ';
    } else if (hr > 100) {
      analysis += 'tachycardia with a heart rate of $hr BPM, which is above the normal resting range. ';
    } else {
      analysis += 'a heart rate of $hr BPM, which is within the normal resting range (60-100 BPM). ';
    }
    
    // Rhythm classification
    if (classification == RhythmClassification.normalSinusRhythm) {
      analysis += 'The rhythm appears to be normal sinus rhythm. ';
    } else if (classification == RhythmClassification.atrialFibrillation) {
      analysis += 'Signs of atrial fibrillation detected - irregular rhythm pattern observed. ';
    } else {
      analysis += 'Rhythm classification: ${classification.name.replaceAll('_', ' ')}. ';
    }
    
    // HRV assessment
    if (hrv != null) {
      if (hrv < 20) {
        analysis += 'Heart rate variability is low at ${hrv.toStringAsFixed(1)}ms, which may indicate stress or reduced cardiovascular fitness.';
      } else if (hrv > 50) {
        analysis += 'Heart rate variability is good at ${hrv.toStringAsFixed(1)}ms, indicating healthy autonomic function.';
      } else {
        analysis += 'Heart rate variability is ${hrv.toStringAsFixed(1)}ms, within moderate range.';
      }
    }
    
    return analysis;
  }

  String _generateFallbackSignificance() {
    final risk = widget.reading.riskScore ?? 0;
    final classification = widget.reading.classification;
    
    if (risk < 30 && classification == RhythmClassification.normalSinusRhythm) {
      return 'This appears to be a normal ECG reading with low risk. Continue regular monitoring and maintain a healthy lifestyle.';
    } else if (risk >= 30 && risk < 60) {
      return 'Moderate risk factors detected. Consider scheduling a follow-up with your healthcare provider for further evaluation.';
    } else if (risk >= 60) {
      return 'Elevated risk factors present. Please consult with a cardiologist for comprehensive evaluation and personalized treatment plan.';
    }
    
    return 'Continue monitoring your heart health regularly. Consult a healthcare professional for personalized medical advice.';
  }
}
