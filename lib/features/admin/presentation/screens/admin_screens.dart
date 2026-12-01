// lib/features/admin/presentation/screens/admin_screens.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/constants/route_constants.dart';
import '../../../../core/services/mock_data.dart';

class AdminMainShell extends StatefulWidget {
  final Widget child;
  const AdminMainShell({super.key, required this.child});

  @override
  State<AdminMainShell> createState() => _AdminMainShellState();
}

class _AdminMainShellState extends State<AdminMainShell> {
  int _currentIndex = 0;

  void _onItemTapped(int index) {
    setState(() => _currentIndex = index);
    switch (index) {
      case 0:
        context.go(RouteConstants.adminHome);
        break;
      case 1:
        context.go(RouteConstants.doctorVerificationQueue);
        break;
      case 2:
        context.go(RouteConstants.adminSpecializations);
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: widget.child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: _onItemTapped,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.analytics_outlined), selectedIcon: Icon(Icons.analytics), label: 'Analytics'),
          NavigationDestination(icon: Icon(Icons.verified_user_outlined), selectedIcon: Icon(Icons.verified_user), label: 'Doctor Verification'),
          NavigationDestination(icon: Icon(Icons.category_outlined), selectedIcon: Icon(Icons.category), label: 'Taxonomy'),
        ],
      ),
    );
  }
}

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('MedBD Admin Console', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => context.go(RouteConstants.login),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Platform Statistics', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Row(
              children: [
                _buildStatTile('Total Patients', '1,420', Icons.people, AppColors.primary),
                const SizedBox(width: 12),
                _buildStatTile('Verified Doctors', '84', Icons.medical_services, AppColors.secondary),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _buildStatTile('Consultations', '3,890', Icons.video_call, AppColors.accent),
                const SizedBox(width: 12),
                _buildStatTile('Pending Verification', '3', Icons.pending_actions, AppColors.error),
              ],
            ),
            const SizedBox(height: 24),

            const Text('Pending Doctor Applications', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),

            Card(
              child: ListTile(
                leading: const CircleAvatar(backgroundColor: Color(0xFFFFF3E0), child: Icon(Icons.person, color: AppColors.accent)),
                title: const Text('Dr. Sajid Anwar', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text('Neurology • BMDC: A-66710 • Submitted today'),
                trailing: FilledButton(
                  onPressed: () => context.push('/admin/verification/d99'),
                  child: const Text('Review'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatTile(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 12),
            Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color)),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}

class DoctorVerificationQueueScreen extends StatelessWidget {
  const DoctorVerificationQueueScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Doctor Verification Queue')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              title: const Text('Dr. Sajid Anwar', style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text('Specialization: Neurology\nBMDC Registration: A-66710'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () => context.push('/admin/verification/d99'),
            ),
          ),
          Card(
            child: ListTile(
              title: const Text('Dr. Samia Nasrin', style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text('Specialization: Ophthalmology\nBMDC Registration: A-81920'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () => context.push('/admin/verification/d99'),
            ),
          ),
        ],
      ),
    );
  }
}

class DoctorCredentialReviewScreen extends StatelessWidget {
  final String doctorId;
  const DoctorCredentialReviewScreen({super.key, required this.doctorId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Verify Doctor Credentials')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Applicant: Dr. Sajid Anwar', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const Text('MBBS, MD (Neurology) — National Institute of Neurosciences', style: TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: 20),

            const Text('Submitted BMDC Certificate Document', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 10),

            Container(
              height: 220,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.picture_as_pdf, size: 64, color: AppColors.error),
                  SizedBox(height: 8),
                  Text('BMDC_Certificate_A66710.pdf', style: TextStyle(fontWeight: FontWeight.bold)),
                  Text('Cryptographic Checksum: SHA256 Verified', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                ],
              ),
            ),
            const SizedBox(height: 32),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(foregroundColor: AppColors.error, side: const BorderSide(color: AppColors.error)),
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Doctor registration rejected.')));
                      context.pop();
                    },
                    child: const Text('Reject'),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: AppColors.success),
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Doctor approved and listed in directory!')));
                      context.pop();
                    },
                    child: const Text('Approve Doctor'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class SpecializationManagementScreen extends StatelessWidget {
  const SpecializationManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Medical Specializations')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: MockData.specializations.map((s) {
          return Card(
            child: ListTile(
              leading: Text(s.icon, style: const TextStyle(fontSize: 26)),
              title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.bold)),
              trailing: Switch(value: true, onChanged: (_) {}),
            ),
          );
        }).toList(),
      ),
    );
  }
}
