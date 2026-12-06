// lib/features/faq/data/faq_content.dart


class FaqEntry {
  final String question;
  final String answer;
  const FaqEntry({required this.question, required this.answer});
}

// Map<Category, List<FaqEntry>>
const Map<String, List<FaqEntry>> faqContent = {
  'About QuantNexs': [
    FaqEntry(
      question: 'What is QuantNexs Technologies?',
      answer:
          'QuantNexs Technologies is an AI product company based in Guduvanchery, Chennai. Our tagline is "Intelligence for Everyday Impact": we build simple, practical AI tools for students, colleges and businesses.',
    ),
    FaqEntry(
      question: 'What is TaskPulse?',
      answer:
          'TaskPulse is our paid micro-internship platform. Companies post short 3–7 day projects, students who have cleared SkillTrace AI apply, and every approved project earns pay and counts toward a certificate.',
    ),
    FaqEntry(
      question: 'What other products do you offer?',
      answer:
          'SkillTrace AI, our placement-readiness assessment, powers TaskPulse. More products will be added to this app as new verticals launch.',
    ),
    FaqEntry(
      question: 'How do I reach you?',
      answer:
          'Email info@quantnexustechnologies.com, call +91 8925661217 or 044-46113187, or visit No 15 VV Iyer Street, Srinivasapuram, Guduvanchery, Chennai 603202.',
    ),
  ],
  'Students': [
    FaqEntry(
      question: 'Who can join?',
      answer: 'Students aged 18 or older who are currently enrolled in a UG or PG programme at a college in India.',
    ),
    FaqEntry(
      question: 'Does it cost anything?',
      answer: 'No. Students never pay to join, to take SkillTrace AI, to work on projects or to receive a certificate.',
    ),
    FaqEntry(
      question: 'How much time does a project take?',
      answer: 'Most projects need 5–15 hours spread over 3–7 days. You can hold two at a time, or one during exam weeks.',
    ),
    FaqEntry(
      question: 'Can I work around my exams?',
      answer: 'Yes. Mark your exam weeks or switch on exam mode, and we stop offering you projects during those dates.',
    ),
  ],
  'Companies': [
    FaqEntry(
      question: 'How do I post a project?',
      answer:
          "Describe the task, and our AI turns it into a clear scope with a checklist and suggested price. You confirm it and pay into escrow; verified students apply within a day.",
    ),
    FaqEntry(
      question: 'What does it cost?',
      answer:
          "You pay the student's bounty plus a platform fee of 15–20% and GST on the fee. Subscription plans lower the fee.",
    ),
    FaqEntry(
      question: 'How do you make sure the work is good?',
      answer:
          "Only SkillTrace-verified students can apply, and every submission passes an automated quality check before you see it. You can ask for one revision.",
    ),
    FaqEntry(
      question: 'Who owns the work?',
      answer:
          "Full files and intellectual-property rights transfer to you when you release payment.",
    ),
  ],
  'Payments': [
    FaqEntry(
      question: 'Where is the money held?',
      answer:
          "The company pays into an escrow account held by our licensed payment partner before work begins. QuantNexs never holds project money in its own account.",
    ),
    FaqEntry(
      question: 'When does the student get paid?',
      answer:
          "As soon as the company approves the work, or automatically 48 hours after submission if the company does not respond. Payment goes to the student's verified UPI ID.",
    ),
    FaqEntry(
      question: 'What about tax?',
      answer:
          "Statutory TDS is deducted where it applies, and students can download earning statements from the wallet.",
    ),
    FaqEntry(
      question: 'Can a company get a refund?',
      answer:
          "Yes. If no student is matched within 7 days the full amount is refunded. Disputes are reviewed by our team, who can release, split or refund.",
    ),
  ],
  'SkillTrace AI': [
    FaqEntry(
      question: 'Why must students clear SkillTrace AI first?',
      answer:
          "It shows companies that every applicant has already proven the skill, which is why projects stay locked until a student passes.",
    ),
    FaqEntry(
      question: 'What does it test?',
      answer:
          "A track choice, aptitude and work-judgement questions, one short skill task and a three-question AI interview. It takes about 20 minutes.",
    ),
    FaqEntry(
      question: 'What is the pass mark?',
      answer: '75 out of 100. Students who score lower see where to improve and can retake after 7 days.',
    ),
  ],
  'Certificates': [
    FaqEntry(
      question: 'Who issues the Micro-Internship Certificate?',
      answer: 'QuantNexs Technologies issues and signs it, after a Certificate Officer checks the record.',
    ),
    FaqEntry(
      question: 'How do I earn one?',
      answer:
          'Complete 40 verified hours across at least 4 approved projects within one semester.',
    ),
    FaqEntry(
      question: 'Can employers check it?',
      answer:
          'Yes. Each certificate has a unique ID and QR code that anyone can verify in this app or online.',
    ),
    FaqEntry(
      question: 'Can I buy a certificate?',
      answer:
          "Never. Certificates are only earned through approved, paid work, and they can be revoked if fraud is proven.",
    ),
  ],
  'Privacy': [
    FaqEntry(
      question: 'Where is my data stored?',
      answer: 'In India, on secure cloud servers. We keep only what we need to run the platform.',
    ),
    FaqEntry(
      question: 'Do you record my interview?',
      answer:
          "The SkillTrace AI interview is analysed only with your consent, and you can ask us to delete it.",
    ),
    FaqEntry(
      question: 'Who can see my profile?',
      answer:
          "Your public Talent Passport shows badges and skills. You can hide earnings, client names, or opt out of recruiter search.",
    ),
  ],
};
