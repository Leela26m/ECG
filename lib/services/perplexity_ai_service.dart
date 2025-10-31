import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/ecg_reading.dart';
import '../config/api_keys.dart';

class PerplexityAIService {
  static const String _baseUrl = 'https://api.perplexity.ai/chat/completions';
  
  // Use API key from config file
  String get _apiKey => ApiKeys.perplexityApiKey;

  /// Get AI-powered analysis of ECG reading
  Future<Map<String, dynamic>> analyzeECG(ECGReading reading) async {
    try {
      final prompt = _buildAnalysisPrompt(reading);
      
      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {
          'Authorization': 'Bearer $_apiKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'model': 'llama-3.1-sonar-large-128k-online',
          'messages': [
            {
              'role': 'system',
              'content': 'You are an expert cardiologist AI assistant. Provide detailed, '
                  'accurate ECG analysis in JSON format. Be concise but thorough. '
                  'Focus on clinical significance and actionable insights.'
            },
            {
              'role': 'user',
              'content': prompt,
            }
          ],
          'max_tokens': 1500,
          'temperature': 0.2,
          'top_p': 0.9,
          'return_citations': true,
          'search_recency_filter': 'month',
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final content = data['choices'][0]['message']['content'] as String;
        final citations = data['citations'] as List?;
        
        // Parse the AI response
        return _parseAIResponse(content, citations);
      } else {
        throw Exception('Perplexity AI request failed: ${response.statusCode}');
      }
    } catch (e) {
      print('Error calling Perplexity AI: $e');
      return _getFallbackAnalysis(reading);
    }
  }

  /// Get lifestyle recommendations based on ECG patterns
  Future<List<String>> getLifestyleRecommendations(
    List<ECGReading> recentReadings,
    List<String> medications,
  ) async {
    try {
      final prompt = '''
Analyze these recent ECG readings and current medications to provide personalized lifestyle recommendations:

Recent Readings (last 7 days):
${recentReadings.map((r) => '''
- ${r.timestamp}: HR ${r.heartRate} BPM, ${r.classification.name}
  HRV: ${r.hrv?.toStringAsFixed(1) ?? 'N/A'} ms
  Risk Score: ${r.riskScore?.toStringAsFixed(0) ?? 'N/A'}
  Symptoms: ${r.symptoms.join(', ')}
''').join('\n')}

Current Medications:
${medications.isEmpty ? 'None' : medications.map((m) => '- $m').join('\n')}

Provide 5-7 specific, actionable lifestyle recommendations in JSON array format:
["recommendation 1", "recommendation 2", ...]

Focus on: diet, exercise, stress management, sleep, and medication adherence.
''';

      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {
          'Authorization': 'Bearer $_apiKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'model': 'llama-3.1-sonar-large-128k-online',
          'messages': [
            {
              'role': 'system',
              'content': 'You are a cardiac health advisor. Provide evidence-based lifestyle recommendations.'
            },
            {
              'role': 'user',
              'content': prompt,
            }
          ],
          'max_tokens': 800,
          'temperature': 0.3,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final content = data['choices'][0]['message']['content'] as String;
        
        // Try to parse JSON array from response
        try {
          final recommendations = jsonDecode(content) as List;
          return recommendations.map((e) => e.toString()).toList();
        } catch (_) {
          // If not JSON, split by lines
          return content.split('\n')
              .where((line) => line.trim().isNotEmpty && !line.startsWith('[') && !line.startsWith(']'))
              .map((line) => line.replaceAll(RegExp(r'^[-•\d.]\s*'), '').trim())
              .where((line) => line.isNotEmpty)
              .toList();
        }
      }
    } catch (e) {
      print('Error getting recommendations: $e');
    }
    
    return _getDefaultRecommendations();
  }

  /// Get medication interaction warnings
  Future<List<String>> checkMedicationInteractions(
    List<String> medications,
    ECGReading latestReading,
  ) async {
    if (medications.isEmpty) return [];

    try {
      final prompt = '''
Check for potential medication interactions and cardiac effects:

Medications:
${medications.map((m) => '- $m').join('\n')}

Latest ECG:
- Heart Rate: ${latestReading.heartRate} BPM
- Rhythm: ${latestReading.classification.name}
- QTc Interval: ${latestReading.intervals.qtcInterval?.toStringAsFixed(0) ?? 'N/A'} ms

Identify any:
1. Drug-drug interactions
2. QT prolongation risks
3. Cardiac side effects
4. Dosage concerns

Return as JSON array of warning strings.
''';

      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {
          'Authorization': 'Bearer $_apiKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'model': 'llama-3.1-sonar-large-128k-online',
          'messages': [
            {
              'role': 'system',
              'content': 'You are a clinical pharmacist AI. Identify medication safety concerns.'
            },
            {
              'role': 'user',
              'content': prompt,
            }
          ],
          'max_tokens': 600,
          'temperature': 0.1,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final content = data['choices'][0]['message']['content'] as String;
        
        try {
          final warnings = jsonDecode(content) as List;
          return warnings.map((e) => e.toString()).toList();
        } catch (_) {
          // Parse as text
          return content.split('\n')
              .where((line) => line.trim().isNotEmpty)
              .map((line) => line.replaceAll(RegExp(r'^[-•\d.]\s*'), '').trim())
              .where((line) => line.isNotEmpty)
              .take(5)
              .toList();
        }
      }
    } catch (e) {
      print('Error checking interactions: $e');
    }
    
    return [];
  }

  String _buildAnalysisPrompt(ECGReading reading) {
    return '''
Analyze this ECG reading and provide clinical insights:

Basic Measurements:
- Heart Rate: ${reading.heartRate} BPM
- HRV (SDNN): ${reading.hrv?.toStringAsFixed(1) ?? 'N/A'} ms
- Signal Quality: ${reading.signalQuality.name}

Intervals:
- PR Interval: ${reading.intervals.prInterval?.toStringAsFixed(0) ?? 'N/A'} ms (normal: 120-200)
- QRS Duration: ${reading.intervals.qrsDuration?.toStringAsFixed(0) ?? 'N/A'} ms (normal: 60-100)
- QT Interval: ${reading.intervals.qtInterval?.toStringAsFixed(0) ?? 'N/A'} ms
- QTc Interval: ${reading.intervals.qtcInterval?.toStringAsFixed(0) ?? 'N/A'} ms (normal: <450)

Classification: ${reading.classification.name}
Detected Anomalies: ${reading.detectedAnomalies.join(', ')}
Risk Score: ${reading.riskScore?.toStringAsFixed(0) ?? 'N/A'}/100

Patient Symptoms: ${reading.symptoms.isEmpty ? 'None reported' : reading.symptoms.join(', ')}
Activity: ${reading.activity ?? 'Not specified'}

Provide detailed analysis in this JSON format:
{
  "clinical_significance": "Brief clinical interpretation",
  "concerns": ["concern 1", "concern 2"],
  "recommendations": ["recommendation 1", "recommendation 2"],
  "follow_up_needed": true/false,
  "urgency_level": "low/moderate/high/critical",
  "additional_tests": ["test 1", "test 2"],
  "patient_advice": "Advice for patient"
}
''';
  }

  Map<String, dynamic> _parseAIResponse(String content, List? citations) {
    try {
      // Try to extract JSON from response
      final jsonMatch = RegExp(r'\{[\s\S]*\}').firstMatch(content);
      if (jsonMatch != null) {
        final jsonStr = jsonMatch.group(0)!;
        final parsed = jsonDecode(jsonStr) as Map<String, dynamic>;
        
        // Add citations if available
        if (citations != null && citations.isNotEmpty) {
          parsed['citations'] = citations;
        }
        
        return parsed;
      }
    } catch (e) {
      print('Error parsing AI response: $e');
    }
    
    // Fallback: return structured format from text
    return {
      'clinical_significance': content.split('\n').first,
      'concerns': [],
      'recommendations': [],
      'follow_up_needed': false,
      'urgency_level': 'low',
      'additional_tests': [],
      'patient_advice': content,
    };
  }

  Map<String, dynamic> _getFallbackAnalysis(ECGReading reading) {
    final concerns = <String>[];
    final recommendations = <String>[];
    
    // Basic rule-based analysis
    if (reading.heartRate < 60) {
      concerns.add('Bradycardia detected');
      recommendations.add('Monitor for symptoms like dizziness or fatigue');
    } else if (reading.heartRate > 100) {
      concerns.add('Tachycardia detected');
      recommendations.add('Avoid caffeine and manage stress');
    }
    
    if (reading.intervals.qtcInterval != null && reading.intervals.qtcInterval! > 450) {
      concerns.add('Prolonged QTc interval');
      recommendations.add('Consult cardiologist about medication review');
    }
    
    return {
      'clinical_significance': 'Basic automated analysis',
      'concerns': concerns,
      'recommendations': recommendations.isEmpty 
          ? ['Continue regular monitoring', 'Maintain healthy lifestyle']
          : recommendations,
      'follow_up_needed': concerns.isNotEmpty,
      'urgency_level': concerns.length > 1 ? 'moderate' : 'low',
      'additional_tests': [],
      'patient_advice': 'Consult with your healthcare provider for personalized medical advice.',
    };
  }

  List<String> _getDefaultRecommendations() {
    return [
      'Maintain a heart-healthy diet rich in fruits, vegetables, and whole grains',
      'Exercise regularly (aim for 30 minutes of moderate activity most days)',
      'Manage stress through meditation, deep breathing, or yoga',
      'Get 7-9 hours of quality sleep each night',
      'Limit caffeine and alcohol intake',
      'Take medications as prescribed and at consistent times',
      'Monitor your heart rate and symptoms regularly',
    ];
  }
}
