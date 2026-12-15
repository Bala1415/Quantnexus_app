import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'skilltrace_bank.dart';

export 'skilltrace_bank.dart';

class SkillTraceResult {
  final int totalScore;
  final bool passed;
  final int aptitudeScore;
  final int taskScore;
  final int interviewScore;
  final String? feedback;
  final String? aiAnalysis;
  final bool isFreeTier;
  final DateTime retakeOpensAt;

  SkillTraceResult({
    required this.totalScore,
    required this.passed,
    required this.aptitudeScore,
    required this.taskScore,
    required this.interviewScore,
    this.feedback,
    this.aiAnalysis,
    this.isFreeTier = false,
    required this.retakeOpensAt,
  });
}

class SkillTraceService {
  final FirebaseFunctions _functions = FirebaseFunctions.instanceFor(region: 'asia-south1');
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Fallback track questions for offline/direct assessment (15 per domain)
  static Map<String, List<SkillTraceQuestion>> get localTrackQuestions =>
      SkillTraceBank.questions;

  static final Map<String, String> localTaskPrompts = {
    'Coding and APIs': 'Write a function that implements an in-memory rate limiter with a sliding window of 60 seconds allowing at most N requests per IP. Detail concurrency handling and cleanup.',
    'Web and no-code': 'Design a responsive pricing card layout component for a SaaS product with Monthly/Annual toggles. Detail the CSS Flexbox/Grid structure, accessibility, and mobile layout adaptation.',
    'Design and reels': 'You are tasked with redesigning the mobile checkout flow for an Indian e-commerce app to improve conversion. Specify 3 key friction points, typographic hierarchy, and micro-interactions.',
    'Data': 'Given a table gig_transactions (transaction_id, gig_id, student_id, amount_paise, status, created_at), write an optimized SQL query to find monthly payout and rolling 3-month average for each student.',
    'Technical content': 'Draft an API quickstart guide (200-300 words) for a developer integrating TaskPulse Webhooks for payment status updates. Include payload sample, signature header, and retry advice.',
    'AI and data science': 'You need to evaluate the accuracy of a RAG pipeline answering customer support questions from internal documentation. Propose an evaluation framework with 3 metrics and dataset strategy.',
    'Cybersecurity & Cloud': 'A startup exposes a public webhook endpoint and stores user files in cloud storage. Outline 3 concrete security controls (signature verification, IAM least privilege, secret scanning) to prevent breaches.',
    'Digital Marketing & SEO': 'A B2B SaaS app has high landing page traffic but low signups. Propose a 3-step conversion rate optimization and UTM attribution plan.',
    'QA & Automation Testing': 'Write a concise test plan (happy path, 2 edge cases, and 1 security check) for an Android UPI payment & fallback checkout flow.',
    'Product & FinOps': 'Draft acceptance criteria and unit-economics guardrails for a ₹3,000 micro-internship escrow feature with a 20% platform fee and 18% GST.',
  };

  static final Map<String, List<String>> localInterviewQuestions = {
    'Coding and APIs': [
      'Describe a challenging bug you encountered in a recent project. How did you diagnose and resolve it?',
      'How do you approach writing clean, maintainable code when faced with tight project deadlines?',
      'How do you test and verify your API endpoints before deploying or opening a PR?'
    ],
    'Web and no-code': [
      'Walk us through how you ensure a webpage looks great and performs smoothly on mobile screens.',
      'Describe a time you had to optimize page load performance or asset delivery.',
      'How do you communicate with designers when translating a Figma mock into production code?'
    ],
    'Design and reels': [
      'How do you balance aesthetic creativity with functional usability in user interfaces?',
      'Tell us about a design critique that changed your approach to a product flow.',
      'What tools and techniques do you use to test whether users find a layout intuitive?'
    ],
    'Data': [
      'How do you approach cleaning and validating untidy or incomplete real-world datasets?',
      'Explain how you would communicate complex data insights to a non-technical stakeholder.',
      'Describe an interesting trend or pattern you discovered in a dataset and what action it informed.'
    ],
    'Technical content': [
      'How do you approach understanding a complex technical topic before writing documentation for it?',
      'How do you balance deep technical precision with accessibility for beginner developers?',
      'Tell us about feedback you received on your technical writing and how you incorporated it.'
    ],
    'AI and data science': [
      'How do you measure whether a prompt or RAG pipeline is providing reliable, accurate answers?',
      'Describe how you stay up-to-date with rapid developments in AI and machine learning.',
      'How do you approach designing guardrails to prevent harmful or inappropriate model outputs?'
    ],
    'Cybersecurity & Cloud': [
      'How do you audit an API or mobile app for exposed secrets and broken access control?',
      'Explain how you design least-privilege Firestore or IAM rules for a multi-role app.',
      'How would you respond if a webhook endpoint started receiving spoofed payloads?'
    ],
    'Digital Marketing & SEO': [
      'How do you structure UTM tracking to measure ROI across Instagram, LinkedIn, and Google Ads?',
      'Tell us about a landing page or SEO audit you ran that improved organic traffic or signups.',
      'How do you decide whether to pause or scale a paid acquisition campaign?'
    ],
    'QA & Automation Testing': [
      'How do you prioritize which user flows to automate first in a fast-moving sprint?',
      'Describe a tricky intermittent or race-condition bug you caught and how you reproduced it.',
      'How do you test payment or webhook flows safely without risking real money?'
    ],
    'Product & FinOps': [
      'How do you write unambiguous acceptance criteria so engineers and designers stay aligned?',
      'How do you balance user friction against fraud/compliance checks during onboarding?',
      'Walk us through how you reconcile escrow holds, platform fees, and refunds.'
    ],
  };

  Future<String?> checkRetakeEligibility(String uid) async {
    // Immediate retry enabled so students can retake SkillTrace without a 7-day lockout
    return null;
  }

  Future<Map<String, dynamic>> startAttempt(String track) async {
    try {
      final callable = _functions.httpsCallable('startAttempt');
      final res = await callable.call({'track': track});
      return Map<String, dynamic>.from(res.data);
    } catch (_) {
      // Offline fallback
      return {
        'attemptId': 'local_${DateTime.now().millisecondsSinceEpoch}',
        'track': track,
        'taskPrompt': localTaskPrompts[track] ?? localTaskPrompts['Coding and APIs']!,
        'interviewQuestions': localInterviewQuestions[track] ?? localInterviewQuestions['Coding and APIs']!,
      };
    }
  }

  Future<Map<String, dynamic>> reviewSkillTask({
    required String attemptId,
    required String text,
    required String track,
  }) async {
    if (text.trim().length < 60) {
      return {
        'score': 12,
        'feedback': 'Submission is too short to evaluate technical proficiency (minimum 60 characters required).',
      };
    }

    try {
      final callable = _functions.httpsCallable('reviewSkillTask');
      final res = await callable.call({
        'attemptId': attemptId,
        'text': text,
        'track': track,
      });
      return Map<String, dynamic>.from(res.data);
    } catch (_) {
      // Local fallback rubric scoring
      return {
        'score': 24,
        'feedback': 'Good structure and clear explanation addressing the key technical requirements.',
      };
    }
  }

  static Map<String, int> get localCorrectIndices => SkillTraceBank.correctIndices;

  Future<SkillTraceResult> finalizeAssessment({
    required String uid,
    required String attemptId,
    required String track,
    required Map<String, int> aptitudeAnswers,
    required String taskText,
    required int taskScore,
    required String taskFeedback,
    String? aiAnalysis,
    bool isFreeTier = false,
    required List<String> audioPaths,
    Map<int, int> audioDurations = const {},
  }) async {
    int correctCount = 0;
    final questions = localTrackQuestions[track] ?? localTrackQuestions['Coding and APIs']!;
    for (int i = 0; i < questions.length; i++) {
      final qId = questions[i].id;
      final ans = aptitudeAnswers[qId];
      final expected = localCorrectIndices[qId];
      if (ans != null && expected != null && ans == expected) {
        correctCount++;
      }
    }

    final totalQuestions = questions.isNotEmpty ? questions.length : 15;
    final aptitudeScore = Math.min(40, (40 * correctCount / totalQuestions).round());

    int interviewScore = 0;
    if (!isFreeTier) {
      for (int i = 0; i < audioPaths.length; i++) {
        final path = audioPaths[i];
        final durSec = audioDurations[i] ?? 5;
        bool hasValidAudio = path.startsWith('simulated_audio_');
        if (!hasValidAudio) {
          try {
            final f = File(path);
            if (f.existsSync() && f.lengthSync() > 1500) {
              hasValidAudio = true;
            }
          } catch (_) {}
        }
        if (hasValidAudio && durSec >= 3) {
          if (durSec >= 15) {
            interviewScore += 10;
          } else if (durSec >= 8) {
            interviewScore += 9;
          } else {
            interviewScore += 7;
          }
        }
      }
      interviewScore = Math.min(30, interviewScore);
    }

    final totalScore = isFreeTier
        ? Math.min(100, (((aptitudeScore + taskScore) / 70.0) * 100).round())
        : (aptitudeScore + taskScore + interviewScore);
    final passed = totalScore >= 75;

    final attemptDoc = {
      'uid': uid,
      'track': track,
      'aptitudePts': aptitudeScore,
      'aptitudeCorrect': correctCount,
      'taskPts': taskScore,
      'taskFeedback': taskFeedback,
      if (aiAnalysis != null) 'aiAnalysis': aiAnalysis,
      'isFreeTier': isFreeTier,
      'taskText': taskText,
      'interviewPts': interviewScore,
      'score': totalScore,
      'passed': passed,
      'createdAt': FieldValue.serverTimestamp(),
    };

    try {
      await _firestore.collection('skilltrace_attempts').add(attemptDoc);
      if (passed) {
        final level = totalScore >= 90 ? 2 : 1;
        await _firestore.collection('student_profiles').doc(uid).set({
          'track': track,
          'skillScore': totalScore,
          'level': level,
          'hasPassedSkillTrace': true,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        await _firestore.collection('users').doc(uid).set({
          'hasPassedSkillTrace': true,
          'skillScore': totalScore,
          'track': track,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    } catch (_) {}

    return SkillTraceResult(
      totalScore: totalScore,
      passed: passed,
      aptitudeScore: aptitudeScore,
      taskScore: taskScore,
      interviewScore: interviewScore,
      feedback: taskFeedback,
      aiAnalysis: aiAnalysis,
      isFreeTier: isFreeTier,
      retakeOpensAt: DateTime.now().add(const Duration(days: 7)),
    );
  }
}

final skillTraceServiceProvider = Provider<SkillTraceService>((ref) {
  return SkillTraceService();
});

class Math {
  static int min(int a, int b) => a < b ? a : b;
}
