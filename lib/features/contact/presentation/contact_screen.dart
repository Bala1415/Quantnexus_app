import 'package:material_ui/material_ui.dart';

class ContactScreen extends StatelessWidget {
  const ContactScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Contact Us', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            _contactCard(icon: Icons.email, title: 'Email', subtitle: 'info@quantnexustechnologies.com'),
            const SizedBox(height: 12),
            _contactCard(icon: Icons.phone, title: 'Phone', subtitle: '+91 8925661217'),
            const SizedBox(height: 12),
            _contactCard(icon: Icons.location_on, title: 'Address', subtitle: 'No 15 VV Iyer Street,\nSrinivasapuram, Guduvanchery,\nChennai 603202'),
          ],
        ),
      ),
    );
  }

  Widget _contactCard({required IconData icon, required String title, required String subtitle, VoidCallback? onTap}) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ListTile(
        leading: const CircleAvatar(),
        title: Text(title),
        subtitle: Text(subtitle),
        onTap: onTap,
      ),
    );
  }
}
