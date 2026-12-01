// lib/features/doctor/presentation/screens/doctor_screens.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/constants/route_constants.dart';
import '../../../../core/services/mock_data.dart';
import '../../../../core/widgets/shared_widgets.dart';

class DoctorMainShell extends StatefulWidget {
  final Widget child;
  const DoctorMainShell({super.key, required this.child});

  @override
  State<DoctorMainShell> createState() => _DoctorMainShellState();
}

class _DoctorMainShellState extends State<DoctorMainShell> {
  int _currentIndex = 0;

  void _onItemTapped(int index) {
    setState(() => _currentIndex = index);
    switch (index) {
      case 0:
        context.go(RouteConstants.doctorHome);
        break;
      case 1:
        context.go(RouteConstants.doctorSchedule);
        break;
      case 2:
        context.go(RouteConstants.doctorProfile);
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
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'Dashboard'),
          NavigationDestination(icon: Icon(Icons.access_time_outlined), selectedIcon: Icon(Icons.access_time_filled), label: 'Schedule'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'My Profile'),
        ],
      ),
    );
  }
}

class DoctorDashboardScreen extends StatelessWidget {
  const DoctorDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Doctor Portal', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
            Text('Dr. Ahmed Hossain', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: const Color(0xFFE8F5E9), borderRadius: BorderRadius.circular(8)),
            child: const Row(
              children: [
                Icon(Icons.verified, size: 14, color: AppColors.success),
                SizedBox(width: 4),
                Text('BMDC: A-28491', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.success)),
              ],
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // METRICS ROW
            Row(
              children: [
                _buildMetricCard('Today\'s Patients', '6', Icons.people_outline, AppColors.primary),
                const SizedBox(width: 12),
                _buildMetricCard('Completed', '248', Icons.done_all, AppColors.success),
                const SizedBox(width: 12),
                _buildMetricCard('Rating', '4.9 ⭐', Icons.star_outline, AppColors.accent),
              ],
            ),
            const SizedBox(height: 24),

            const SectionHeader(title: 'Today\'s Appointments Agenda'),
            ...MockData.appointments.map((apt) {
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(apt.patientName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          AppointmentStatusBadge(status: apt.status),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text('Symptoms: ${apt.symptoms}', style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              icon: const Icon(Icons.video_call, size: 20),
                              label: const Text('Start Call'),
                              onPressed: () => context.push('/consultation/${apt.id}'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              icon: const Icon(Icons.edit_note, size: 20),
                              label: const Text('Write Rx'),
                              onPressed: () => context.push('/doctor/consultation/${apt.id}/prescription'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCard(String title, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 10),
            Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
            const SizedBox(height: 2),
            Text(title, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}

class DoctorScheduleScreen extends StatefulWidget {
  const DoctorScheduleScreen({super.key});

  @override
  State<DoctorScheduleScreen> createState() => _DoctorScheduleScreenState();
}

class _DoctorScheduleScreenState extends State<DoctorScheduleScreen> {
  final Map<String, bool> _activeDays = {
    'Saturday': true,
    'Sunday': true,
    'Monday': true,
    'Tuesday': true,
    'Wednesday': true,
    'Thursday': false,
    'Friday': false,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Consultation Hours & Schedule')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Row(
              children: [
                Icon(Icons.lock_clock, color: AppColors.primary),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Slots are 20 minutes duration. Overlaps are blocked atomically at database level via btree_gist exclusion constraints.',
                    style: TextStyle(fontSize: 13, color: AppColors.primaryDark),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text('Weekly Availability Windows', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),

          ..._activeDays.keys.map((day) {
            final active = _activeDays[day]!;
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: SwitchListTile(
                title: Text(day, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(active ? '06:00 PM - 09:00 PM (9 Slots)' : 'Day Off'),
                value: active,
                onChanged: (val) => setState(() => _activeDays[day] = val),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class WritePrescriptionScreen extends StatefulWidget {
  final String appointmentId;
  const WritePrescriptionScreen({super.key, required this.appointmentId});

  @override
  State<WritePrescriptionScreen> createState() => _WritePrescriptionScreenState();
}

class _WritePrescriptionScreenState extends State<WritePrescriptionScreen> {
  final _diagnosisCtrl = TextEditingController(text: 'Essential Hypertension');
  final _adviceCtrl = TextEditingController(text: 'Low sodium diet, brisk walking 30 mins daily.');
  final List<Map<String, String>> _medicines = [
    {'name': 'Tab. Amlodipine (Amlocard)', 'dose': '5mg', 'freq': '1-0-0', 'duration': '30 Days'},
  ];

  void _addMedicine() {
    setState(() {
      _medicines.add({'name': 'Tab. Losartan Potassium', 'dose': '50mg', 'freq': '0-0-1', 'duration': '30 Days'});
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Write Digital Prescription')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Patient: Rahim Chowdhury (26Y / Male)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 14),

            const Text('Clinical Diagnosis *', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            TextField(controller: _diagnosisCtrl, decoration: const InputDecoration(hintText: 'Enter clinical diagnosis...')),
            const SizedBox(height: 20),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Medications (Rx)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                TextButton.icon(onPressed: _addMedicine, icon: const Icon(Icons.add), label: const Text('Add Medicine')),
              ],
            ),
            const SizedBox(height: 8),

            ..._medicines.asMap().entries.map((entry) {
              final idx = entry.key + 1;
              final med = entry.value;
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('$idx. ${med['name']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                          IconButton(icon: const Icon(Icons.delete_outline, size: 20, color: AppColors.error), onPressed: () {}),
                        ],
                      ),
                      Text('${med['dose']} • ${med['freq']} • ${med['duration']}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                    ],
                  ),
                ),
              );
            }),
            const SizedBox(height: 14),

            const Text('Advice & Follow-up Instructions', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            TextField(controller: _adviceCtrl, maxLines: 3, decoration: const InputDecoration(hintText: 'Advice for patient...')),
            const SizedBox(height: 28),

            FilledButton.icon(
              icon: const Icon(Icons.check_circle_outline),
              label: const Text('Issue Signed Prescription'),
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Prescription issued and stored in patient EMR!')));
                context.pop();
              },
            ),
          ],
        ),
      ),
    );
  }
}

class DoctorProfileScreen extends StatelessWidget {
  const DoctorProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Doctor Profile')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Center(
            child: CircleAvatar(
              radius: 44,
              backgroundColor: AppColors.primaryLight,
              child: Text('AH', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: AppColors.primary)),
            ),
          ),
          const SizedBox(height: 12),
          const Center(child: Text('Dr. Ahmed Hossain', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
          const Center(child: Text('MBBS, MD (Cardiology) • BMDC: A-28491', style: TextStyle(color: AppColors.textSecondary, fontSize: 13))),
          const SizedBox(height: 24),

          _buildProfileTile(Icons.medical_information, 'BMDC Registration Document', () {}),
          _buildProfileTile(Icons.monetization_on_outlined, 'Consultation Fee (৳800 BDT)', () {}),
          _buildProfileTile(Icons.apartment_outlined, 'Affiliated Hospital (National Heart Foundation)', () {}),
          _buildProfileTile(Icons.logout, 'Log Out', () => context.go(RouteConstants.login), isDestructive: true),
        ],
      ),
    );
  }

  Widget _buildProfileTile(IconData icon, String title, VoidCallback onTap, {bool isDestructive = false}) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: Icon(icon, color: isDestructive ? AppColors.error : AppColors.primary),
        title: Text(title, style: TextStyle(fontWeight: FontWeight.w600, color: isDestructive ? AppColors.error : AppColors.textPrimary)),
        trailing: const Icon(Icons.arrow_forward_ios, size: 14),
        onTap: onTap,
      ),
    );
  }
}
