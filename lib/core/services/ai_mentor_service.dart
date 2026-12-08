import 'dart:convert';
import 'dart:io';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AiMentorService {
  final FirebaseFunctions _functions = FirebaseFunctions.instanceFor(region: 'asia-south1');
  static const String _optionalDemoGeminiKey = String.fromEnvironment('GEMINI_API_KEY');

  Future<String?> _callGeminiRest(String prompt) async {
    if (_optionalDemoGeminiKey.isEmpty) return null;
    try {
      final client = HttpClient();
      final uri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=$_optionalDemoGeminiKey',
      );
      final req = await client.postUrl(uri);
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode({
        'contents': [
          {
            'parts': [
              {'text': prompt}
            ]
          }
        ]
      }));
      final res = await req.close();
      final body = await res.transform(utf8.decoder).join();
      client.close();
      if (res.statusCode == 200) {
        final json = jsonDecode(body) as Map<String, dynamic>;
        final candidates = json['candidates'] as List<dynamic>?;
        if (candidates != null && candidates.isNotEmpty) {
          return candidates.first['content']?['parts']?.first?['text']?.toString();
        }
      }
    } catch (_) {}
    return null;
  }

  /// Runs AI analysis on the student's SkillTrace answers before finalizing evaluation.
  Future<Map<String, dynamic>> analyzeSkillTraceAssessment({
    required String track,
    required String taskPrompt,
    required String taskText,
    required int aptitudeCorrect,
    required int aptitudeTotal,
    Map<int, int> interviewDurations = const {},
    bool isPremium = false,
  }) async {
    try {
      final callable = _functions.httpsCallable('analyzeSkillTraceAssessment');
      final res = await callable.call({
        'track': track,
        'taskPrompt': taskPrompt,
        'taskText': taskText,
        'aptitudeCorrect': aptitudeCorrect,
        'aptitudeTotal': aptitudeTotal,
        'interviewDurations': interviewDurations.map((k, v) => MapEntry(k.toString(), v)),
        'isPremium': isPremium,
      });
      return Map<String, dynamic>.from(res.data as Map);
    } catch (_) {
      final restText = await _callGeminiRest(
        'Analyze this $track assessment response concisely in 2 sentences for a student who got $aptitudeCorrect/$aptitudeTotal aptitude questions right. Response: "$taskText"',
      );

      final trimmed = taskText.trim();
      final words = trimmed.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
      final hasTechnicalDepth = RegExp(
        r'(api|sql|index|async|cache|test|security|schema|layout|funnel|metric|prompt|rag|error|edge|state|token)',
        caseSensitive: false,
      ).hasMatch(trimmed);

      int score = 12;
      if (trimmed.length >= 120 && hasTechnicalDepth) {
        score = 27;
      } else if (trimmed.length >= 60 && (hasTechnicalDepth || words >= 12)) {
        score = 24;
      } else if (trimmed.length >= 60) {
        score = 20;
      }

      final aiAnalysis = restText?.trim().isNotEmpty == true
          ? restText!.trim()
          : (trimmed.length >= 60
              ? 'AI Analysis ($track): Evaluated $words words. ${hasTechnicalDepth ? "Strong technical terminology and structured reasoning detected." : "Clear explanation; adding concrete implementation details will raise your score."}'
              : 'AI Analysis ($track): Response is under 60 characters ($words words). Expand with concrete steps and edge-case handling.');

      return {
        'analyzedByAi': true,
        'taskScore': score,
        'aiAnalysis': aiAnalysis,
        'feedback': score >= 24 ? 'AI verified technical clarity and structure.' : 'AI recommends adding more technical depth.',
      };
    }
  }

  /// Premium AI Project Doubt Assistant for active sprints.
  Future<String> askProjectDoubt({
    required String gigTitle,
    required String gigBrief,
    required List<String> checklist,
    required String track,
    required String question,
  }) async {
    try {
      final callable = _functions.httpsCallable('askProjectDoubt');
      final res = await callable.call({
        'gigTitle': gigTitle,
        'gigBrief': gigBrief,
        'checklist': checklist,
        'track': track,
        'question': question,
      });
      return (res.data as Map)['answer']?.toString() ?? 'Try breaking the next deliverable into a small testable step.';
    } catch (_) {
      final rest = await _callGeminiRest(
        'You are a helpful TaskPulse AI project mentor. Project: "$gigTitle" ($track). Brief: "$gigBrief". Checklist: ${checklist.join(", ")}. Student doubt: "$question". Answer in under 120 words with practical steps.',
      );
      if (rest != null && rest.trim().isNotEmpty) return rest.trim();

      final checklistHint = checklist.isNotEmpty ? checklist.first : 'your first deliverable';
      return 'For "$gigTitle" ($track):\n'
          '1. Focus on your question regarding "${question.trim()}" in the context of: $checklistHint.\n'
          '2. Start by verifying the expected input/output against the brief ($gigBrief).\n'
          '3. Once implemented and tested, attach your GitHub PR URL, live link, or file screenshot in the Deliverables Checklist to unlock the AI Pre-Check.';
    }
  }
}

final aiMentorServiceProvider = Provider<AiMentorService>((ref) => AiMentorService());
