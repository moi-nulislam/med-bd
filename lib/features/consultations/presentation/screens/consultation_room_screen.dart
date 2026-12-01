// lib/features/consultations/presentation/screens/consultation_room_screen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_colors.dart';

class ConsultationRoomScreen extends StatefulWidget {
  final String appointmentId;
  const ConsultationRoomScreen({super.key, required this.appointmentId});

  @override
  State<ConsultationRoomScreen> createState() => _ConsultationRoomScreenState();
}

class _ConsultationRoomScreenState extends State<ConsultationRoomScreen> {
  bool _isMuted = false;
  bool _isVideoOff = false;
  int _seconds = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _seconds++);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatDuration(int s) {
    final m = s ~/ 60;
    final sec = s % 60;
    return '${m.toString().padLeft(2, '0')}:${sec.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: SafeArea(
        child: Stack(
          children: [
            // MAIN VIDEO VIEW (Doctor stream)
            Positioned.fill(
              child: Container(
                color: const Color(0xFF1E293B),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircleAvatar(
                        radius: 64,
                        backgroundColor: AppColors.primaryLight,
                        child: const Icon(Icons.person, size: 72, color: AppColors.primary),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Dr. Ahmed Hossain',
                        style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                      const Text(
                        'Cardiologist • Live Teleconsultation',
                        style: TextStyle(color: Colors.white70, fontSize: 14),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // PATIENT PICTURE-IN-PICTURE (PIP)
            Positioned(
              top: 70,
              right: 18,
              child: Container(
                width: 100,
                height: 140,
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white24, width: 2),
                ),
                child: Center(
                  child: _isVideoOff
                      ? const Icon(Icons.videocam_off, color: Colors.white54)
                      : const Text('You (Patient)', style: TextStyle(color: Colors.white70, fontSize: 11)),
                ),
              ),
            ),

            // TOP BAR: STATUS & DURATION
            Positioned(
              top: 16,
              left: 18,
              right: 18,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(20)),
                    child: Row(
                      children: [
                        Container(width: 8, height: 8, decoration: const BoxDecoration(color: Color(0xFF4ADE80), shape: BoxShape.circle)),
                        const SizedBox(width: 8),
                        Text('Live • ${_formatDuration(_seconds)}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.medical_information, color: Colors.white),
                    onPressed: () {
                      _showPatientRecordsModal(context);
                    },
                  ),
                ],
              ),
            ),

            // BOTTOM CONTROLS
            Positioned(
              bottom: 24,
              left: 20,
              right: 20,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  // Mute Button
                  IconButton.filled(
                    style: IconButton.styleFrom(backgroundColor: _isMuted ? Colors.white : Colors.white24),
                    icon: Icon(_isMuted ? Icons.mic_off : Icons.mic, color: _isMuted ? Colors.black : Colors.white),
                    onPressed: () => setState(() => _isMuted = !_isMuted),
                  ),
                  // Video Toggle
                  IconButton.filled(
                    style: IconButton.styleFrom(backgroundColor: _isVideoOff ? Colors.white : Colors.white24),
                    icon: Icon(_isVideoOff ? Icons.videocam_off : Icons.videocam, color: _isVideoOff ? Colors.black : Colors.white),
                    onPressed: () => setState(() => _isVideoOff = !_isVideoOff),
                  ),
                  // End Call Button
                  IconButton.filled(
                    style: IconButton.styleFrom(backgroundColor: AppColors.error, padding: const EdgeInsets.all(16)),
                    icon: const Icon(Icons.call_end, color: Colors.white, size: 28),
                    onPressed: () {
                      context.pop();
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showPatientRecordsModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Patient Medical History & Reports', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              const ListTile(
                leading: Icon(Icons.picture_as_pdf, color: AppColors.error),
                title: Text('CBC Lab Report (Nov 2026)'),
                subtitle: Text('Normal hemoglobin, no active infection'),
              ),
              const ListTile(
                leading: Icon(Icons.image, color: AppColors.secondary),
                title: Text('Chest X-Ray P/A View'),
                subtitle: Text('Clear lungs, normal cardiac contour'),
              ),
            ],
          ),
        );
      },
    );
  }
}
