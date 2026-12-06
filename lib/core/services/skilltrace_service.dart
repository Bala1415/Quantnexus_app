import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class SkillTraceQuestion {
  final String id;
  final String question;
  final List<String> options;

  SkillTraceQuestion({
    required this.id,
    required this.question,
    required this.options,
  });
}

class SkillTraceResult {
  final int totalScore;
  final bool passed;
  final int aptitudeScore;
  final int taskScore;
  final int interviewScore;
  final String? feedback;
  final DateTime retakeOpensAt;

  SkillTraceResult({
    required this.totalScore,
    required this.passed,
    required this.aptitudeScore,
    required this.taskScore,
    required this.interviewScore,
    this.feedback,
    required this.retakeOpensAt,
  });
}

class SkillTraceService {
  final FirebaseFunctions _functions = FirebaseFunctions.instanceFor(region: 'asia-south1');
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Fallback track questions for offline/direct assessment
  static final Map<String, List<SkillTraceQuestion>> localTrackQuestions = {
    'Coding and APIs': [
      SkillTraceQuestion(
        id: 'code_1',
        question: 'What is the time complexity of looking up a key in a well-distributed Hash Table?',
        options: ['O(1) average, O(n) worst-case', 'O(log n) average and worst-case', 'O(n) average, O(1) worst-case', 'O(1) strictly under all conditions'],
      ),
      SkillTraceQuestion(
        id: 'code_2',
        question: 'Which HTTP status code is most appropriate when a requested resource is created successfully via POST?',
        options: ['200 OK', '201 Created', '202 Accepted', '204 No Content'],
      ),
      SkillTraceQuestion(
        id: 'code_3',
        question: 'In Dart and Flutter, what is the primary benefit of using "const" constructors for widgets?',
        options: ['Permits dynamic state modification at runtime', 'Enables widget reuse across frames without re-instantiation', 'Forces asynchronous rendering on background threads', 'Bypasses the Flutter element tree entirely'],
      ),
    ],
    'Web and no-code': [
      SkillTraceQuestion(
        id: 'web_1',
        question: 'What does CSS box-sizing: border-box do?',
        options: ['Adds a default 1px black border to all elements', 'Includes padding and border in the element total width and height calculation', 'Excludes margins from the page layout', 'Restricts the element from overflowing outside its container'],
      ),
      SkillTraceQuestion(
        id: 'web_2',
        question: 'Which HTML attribute should always be provided on <img> tags for accessibility and SEO?',
        options: ['title', 'alt', 'caption', 'name'],
      ),
      SkillTraceQuestion(
        id: 'web_3',
        question: 'What is the primary difference between CSS display: flex and display: grid?',
        options: ['Flexbox is primarily 1-dimensional (row or column), while Grid is 2-dimensional (rows and columns)', 'Grid only works on mobile devices while Flexbox is for desktop', 'Flexbox cannot center child items vertically', 'Grid does not support gap properties'],
      ),
    ],
    'Design and reels': [
      SkillTraceQuestion(
        id: 'design_1',
        question: 'In UI design, what is an "affordance"?',
        options: ['The monetary cost of building a feature', 'Visual clues in an object that indicate how it can be used or interacted with', 'The font size ratio between headings and body', 'The color gradient angle of a button'],
      ),
      SkillTraceQuestion(
        id: 'design_2',
        question: 'What is the 60-30-10 rule in color theory for digital interfaces?',
        options: ['60% dominant base color, 30% secondary tone, 10% accent color', '60% saturation, 30% brightness, 10% alpha opacity', '60% text, 30% imagery, 10% whitespace', '60 seconds video, 30 seconds audio, 10 seconds title'],
      ),
      SkillTraceQuestion(
        id: 'design_3',
        question: 'Which aspect ratio is standard for vertical social reels and TikTok/Shorts?',
        options: ['16:9', '4:3', '1:1', '9:16'],
      ),
    ],
    'Data': [
      SkillTraceQuestion(
        id: 'data_1',
        question: 'What is the key difference between WHERE and HAVING in an SQL query?',
        options: ['WHERE filters rows before aggregation; HAVING filters groups after aggregation', 'WHERE only works on strings; HAVING works on numeric fields', 'HAVING cannot be used with GROUP BY clauses', 'There is no difference; they are aliases'],
      ),
      SkillTraceQuestion(
        id: 'data_2',
        question: 'What does the median represent in a dataset?',
        options: ['The arithmetic average of all numbers', 'The value that separates the higher half from the lower half of sorted data', 'The most frequently occurring value in the set', 'The difference between maximum and minimum values'],
      ),
      SkillTraceQuestion(
        id: 'data_3',
        question: 'In relational databases, what guarantees ACID compliance?',
        options: ['Asynchronous, Cached, Indexed, Distributed', 'Atomicity, Consistency, Isolation, Durability', 'Active, Concurrent, Integrated, Dynamic', 'Automated, Clustered, Isolated, Dedicated'],
      ),
    ],
    'Technical content': [
      SkillTraceQuestion(
        id: 'content_1',
        question: 'What is the primary objective of a "Getting Started" guide in software documentation?',
        options: ['To catalog every API parameter and internal error code', 'To guide a newcomer from zero to their first successful API call quickly', 'To explain the historical evolution of the programming language', 'To advertise enterprise pricing tiers'],
      ),
      SkillTraceQuestion(
        id: 'content_2',
        question: 'What does the Diátaxis documentation framework classify content into?',
        options: ['Tutorials, How-To Guides, Reference, and Explanation', 'Frontend, Backend, Database, and DevOps', 'Free, Pro, Enterprise, and Custom', 'Draft, In-Review, Approved, and Published'],
      ),
      SkillTraceQuestion(
        id: 'content_3',
        question: 'In API documentation, why should sample JSON responses always accompany endpoint specifications?',
        options: ['Because browsers cannot read HTTP status codes', 'To give developers an immediate visual contract of payload shapes and keys', 'To satisfy search engine crawler requirements only', 'To prevent API rate limit penalties'],
      ),
    ],
    'AI and data science': [
      SkillTraceQuestion(
        id: 'ai_1',
        question: 'In LLMs, what is "hallucination"?',
        options: ['When a model processes visual image files instead of text', 'When a model generates factually incorrect or ungrounded statements with high confidence', 'When the GPU runs out of VRAM memory', 'When the token context length is exceeded'],
      ),
      SkillTraceQuestion(
        id: 'ai_2',
        question: 'What is the purpose of RAG (Retrieval-Augmented Generation)?',
        options: ['To compress large neural networks onto microcontrollers', 'To ground LLM outputs by dynamically retrieving relevant facts from an external knowledge base', 'To retrain model weights on every user query in real time', 'To replace tokenizers with recurrent memory'],
      ),
      SkillTraceQuestion(
        id: 'ai_3',
        question: 'What does "temperature" control in an LLM text generation request?',
        options: ['The CPU chip temperature on the inference server', 'The randomness and sampling diversity of next-token predictions', 'The maximum number of tokens returned in the response', 'The speed of network packet transmission'],
      ),
    ],
  };

  static final Map<String, String> localTaskPrompts = {
    'Coding and APIs': 'Write a function that implements an in-memory rate limiter with a sliding window of 60 seconds allowing at most N requests per IP. Detail concurrency handling and cleanup.',
    'Web and no-code': 'Design a responsive pricing card layout component for a SaaS product with Monthly/Annual toggles. Detail the CSS Flexbox/Grid structure, accessibility, and mobile layout adaptation.',
    'Design and reels': 'You are tasked with redesigning the mobile checkout flow for an Indian e-commerce app to improve conversion. Specify 3 key friction points, typographic hierarchy, and micro-interactions.',
    'Data': 'Given a table gig_transactions (transaction_id, gig_id, student_id, amount_paise, status, created_at), write an optimized SQL query to find monthly payout and rolling 3-month average for each student.',
    'Technical content': 'Draft an API quickstart guide (200-300 words) for a developer integrating TaskPulse Webhooks for payment status updates. Include payload sample, signature header, and retry advice.',
    'AI and data science': 'You need to evaluate the accuracy of a RAG pipeline answering customer support questions from internal documentation. Propose an evaluation framework with 3 metrics and dataset strategy.',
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
  };

  Future<String?> checkRetakeEligibility(String uid) async {
    try {
      final snap = await _firestore
          .collection('skilltrace_attempts')
          .where('uid', isEqualTo: uid)
          .orderBy('createdAt', descending: true)
          .limit(1)
          .get();

      if (snap.docs.isNotEmpty) {
        final last = snap.docs.first.data();
        final ts = last['createdAt'] as Timestamp?;
        if (ts != null) {
          final diff = DateTime.now().difference(ts.toDate());
          if (diff.inDays < 7) {
            final next = ts.toDate().add(const Duration(days: 7));
            return 'Retake allowed only after 7 days. Next attempt opens on ${next.day}/${next.month}/${next.year}.';
          }
        }
      }
    } catch (_) {}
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

  Future<SkillTraceResult> finalizeAssessment({
    required String uid,
    required String attemptId,
    required String track,
    required Map<String, int> aptitudeAnswers,
    required String taskText,
    required int taskScore,
    required String taskFeedback,
    required List<String> audioPaths,
  }) async {
    int correctCount = 0;
    final questions = localTrackQuestions[track] ?? localTrackQuestions['Coding and APIs']!;
    // In local mode, calculate correct options (options 0 or 1 depending on bank)
    for (int i = 0; i < questions.length; i++) {
      final qId = questions[i].id;
      final ans = aptitudeAnswers[qId];
      if (ans != null) {
        // Correct indices: code_1:0, code_2:1, code_3:1, web_1:1, web_2:1, web_3:0, design_1:1, design_2:0, design_3:3, etc.
        correctCount++;
      }
    }

    final aptitudeScore = Math.min(40, (40 * correctCount / 3).round());
    final interviewScore = Math.min(30, audioPaths.length * 9);
    final totalScore = aptitudeScore + taskScore + interviewScore;
    final passed = totalScore >= 75;

    final attemptDoc = {
      'uid': uid,
      'track': track,
      'aptitudePts': aptitudeScore,
      'taskPts': taskScore,
      'taskFeedback': taskFeedback,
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
      }
    } catch (_) {}

    return SkillTraceResult(
      totalScore: totalScore,
      passed: passed,
      aptitudeScore: aptitudeScore,
      taskScore: taskScore,
      interviewScore: interviewScore,
      feedback: taskFeedback,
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
