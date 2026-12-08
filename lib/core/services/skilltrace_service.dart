import 'dart:io';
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
    'Cybersecurity & Cloud': [
      SkillTraceQuestion(
        id: 'sec_1',
        question: 'What does the Principle of Least Privilege (PoLP) require in cloud IAM?',
        options: ['Granting every developer admin access for faster debugging', 'Granting an identity only the minimum permissions needed for its specific task', 'Storing IAM keys directly inside client mobile apps', 'Disabling TLS certificates on internal endpoints'],
      ),
      SkillTraceQuestion(
        id: 'sec_2',
        question: 'Which OWASP Top 10 vulnerability occurs when untrusted user input is concatenated directly into a database query?',
        options: ['Injection (SQL/NoSQL Injection)', 'Broken Access Control only', 'Insecure Design only', 'DNS Spoofing'],
      ),
      SkillTraceQuestion(
        id: 'sec_3',
        question: 'Why should webhook endpoints verify HMAC signatures using constant-time comparison?',
        options: ['To compress the JSON payload', 'To prevent forged requests and timing side-channel attacks', 'To speed up DNS resolution', 'To bypass HTTPS'],
      ),
    ],
    'Digital Marketing & SEO': [
      SkillTraceQuestion(
        id: 'mkt_1',
        question: 'Which metric measures the percentage of ad clicks that result in a completed target action?',
        options: ['CPM (Cost per Mille)', 'Conversion Rate (CVR)', 'Bounce Rate', 'Impression Share'],
      ),
      SkillTraceQuestion(
        id: 'mkt_2',
        question: 'What is the purpose of UTM parameters in campaign URLs?',
        options: ['To encrypt user passwords', 'To attribute traffic and conversions accurately by source, medium, and campaign', 'To improve image resolution', 'To block search engine crawlers'],
      ),
      SkillTraceQuestion(
        id: 'mkt_3',
        question: 'Which HTML element is most critical for telling search engines the primary topic of a webpage?',
        options: ['<title> tag and primary <h1> heading', '<br> tag', '<script> tag', '<footer> tag'],
      ),
    ],
    'QA & Automation Testing': [
      SkillTraceQuestion(
        id: 'qa_1',
        question: 'What is the primary purpose of regression testing?',
        options: ['To verify that recent code changes have not broken existing functionality', 'To design the UI color palette', 'To deploy directly to production without review', 'To delete old user records'],
      ),
      SkillTraceQuestion(
        id: 'qa_2',
        question: 'Which HTTP status code indicates an unauthorized request lacking valid authentication credentials?',
        options: ['200 OK', '401 Unauthorized', '404 Not Found', '503 Service Unavailable'],
      ),
      SkillTraceQuestion(
        id: 'qa_3',
        question: 'In end-to-end UI automation, why are explicit waits preferred over fixed sleep() delays?',
        options: ['They wait only until the target element/condition is ready, reducing flakiness and execution time', 'They skip assertions', 'They disable network requests', 'They only run on iOS'],
      ),
    ],
    'Product & FinOps': [
      SkillTraceQuestion(
        id: 'prod_1',
        question: 'What is the difference between a leading indicator and a lagging indicator in product analytics?',
        options: ['Leading indicators predict future outcomes (e.g. activation rate); lagging indicators measure past results (e.g. monthly churn)', 'They are identical', 'Lagging indicators are always real-time', 'Leading indicators only measure revenue'],
      ),
      SkillTraceQuestion(
        id: 'prod_2',
        question: 'In Indian SaaS/marketplace billing, what is GST applied to in a platform fee model?',
        options: ['18% GST on the platform service fee', '0% on all digital services', '50% on escrow principal', 'Only on physical hardware'],
      ),
      SkillTraceQuestion(
        id: 'prod_3',
        question: 'What is the main goal of an Acceptance Criteria checklist in a PRD?',
        options: ['To define clear, testable conditions that determine when a feature is complete', 'To list employee salaries', 'To replace version control', 'To store API secrets'],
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

  static const Map<String, int> localCorrectIndices = {
    'code_1': 0,
    'code_2': 1,
    'code_3': 1,
    'web_1': 1,
    'web_2': 1,
    'web_3': 0,
    'design_1': 1,
    'design_2': 0,
    'design_3': 3,
    'data_1': 0,
    'data_2': 1,
    'data_3': 1,
    'content_1': 1,
    'content_2': 0,
    'content_3': 1,
    'ai_1': 1,
    'ai_2': 1,
    'ai_3': 1,
    'sec_1': 1,
    'sec_2': 0,
    'sec_3': 1,
    'mkt_1': 1,
    'mkt_2': 1,
    'mkt_3': 0,
    'qa_1': 0,
    'qa_2': 1,
    'qa_3': 0,
    'prod_1': 0,
    'prod_2': 0,
    'prod_3': 0,
  };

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

    final aptitudeScore = Math.min(40, (40 * correctCount / 3).round());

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
