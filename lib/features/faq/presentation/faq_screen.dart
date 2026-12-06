import 'package:material_ui/material_ui.dart';

class FaqScreen extends StatefulWidget {
  const FaqScreen({super.key});

  @override
  State<FaqScreen> createState() => _FaqScreenState();
}

class _FaqScreenState extends State<FaqScreen> {
  final String _selectedCategory = 'General';

  final Map<String, List<Map<String, String>>> faqContent = {
    'General': [
      {'question': 'What is TaskPulse?', 'answer': 'TaskPulse connects students with short-term micro-internships (3-7 days) to gain practical experience.'},
      {'question': 'Do I need prior experience?', 'answer': 'No! Our SkillTrace AI assessment evaluates your skills and we match you accordingly.'},
      {'question': 'How do payments work?', 'answer': 'Company payments are held in escrow by Razorpay Route and released after project completion.'},
    ],
    'Payment': [
      {'question': 'When do I get paid?', 'answer': 'Payments are released 3 days after your submission is approved by the company.'},
      {'question': 'What platform fee applies?', 'answer': '20% of the bounty is retained as platform fee. GST (18%) is applicable on the fee.'},
    ],
  };

  @override
  Widget build(BuildContext context) {
    final categories = faqContent.keys.toList();
    final entries = faqContent[_selectedCategory] ?? [];
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('FAQ', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              const SizedBox(height: 32),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: categories.map((cat) {
                  return ChoiceChip(
                    label: Text(cat),
                    selected: _selectedCategory == cat,
                    onSelected: (val) {},
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
              ListView.separated(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                itemCount: entries.length,
                separatorBuilder: (_, __) => const Divider(),
                itemBuilder: (context, index) {
                  final entry = entries[index];
                  return Card(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(entry['question'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  );
                },
              ),
              const SizedBox(height: 32),
              ElevatedButton(onPressed: () {}, child: const Text('Contact Us')),
            ],
          ),
        ),
      ),
    );
  }
}
