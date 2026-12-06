import 'package:material_ui/material_ui.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('QuantNexs Technologies is an AI product company based in Guduvanchery, Chennai.\nOur tagline is "Intelligence for Everyday Impact".', style: TextStyle(fontSize: 16)),
            const SizedBox(height: 24),
            const Text('Products', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              child: const Padding(
                padding: EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('TaskPulse – Paid Micro‑Internships', style: TextStyle(fontWeight: FontWeight.bold)),
                    SizedBox(height: 4),
                    Text('SkillTrace AI – placement‑readiness assessment powering TaskPulse.'),
                    SizedBox(height: 4),
                    Text('More verticals coming soon.'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Center(
              child: ElevatedButton(onPressed: () {}, child: const Text('Partner with us')),
            ),
          ],
        ),
      ),
    );
  }
}
