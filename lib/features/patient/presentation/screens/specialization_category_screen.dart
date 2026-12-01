// lib/features/patient/presentation/screens/specialization_category_screen.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/models/domain_models.dart';
import '../../../../core/services/mock_data.dart';
import '../../../../core/widgets/shared_widgets.dart';

class SpecializationCategoryScreen extends StatefulWidget {
  final String categoryName;
  const SpecializationCategoryScreen({super.key, required this.categoryName});

  @override
  State<SpecializationCategoryScreen> createState() => _SpecializationCategoryScreenState();
}

class _SpecializationCategoryScreenState extends State<SpecializationCategoryScreen> {
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    // Find matching specialization model
    final specialization = MockData.specializations.firstWhere(
      (s) => s.name.toLowerCase() == widget.categoryName.toLowerCase(),
      orElse: () => SpecializationModel(
        id: 'spec-custom',
        name: widget.categoryName,
        icon: '🩺',
        description: 'Specialized healthcare consultations and patient management',
      ),
    );

    // Retrieve doctors for this category from database/mock data
    final matchingDoctors = MockData.doctors.where((doc) {
      final matchesCategory = doc.specialization.toLowerCase().contains(specialization.name.toLowerCase()) ||
          specialization.name.toLowerCase().contains(doc.specialization.toLowerCase());
      final matchesSearch = _searchQuery.isEmpty ||
          doc.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          doc.hospital.toLowerCase().contains(_searchQuery.toLowerCase());
      return matchesCategory && matchesSearch;
    }).toList();

    // Fallback if none found: show General Practice or top specialists
    final displayDoctors = matchingDoctors.isNotEmpty
        ? matchingDoctors
        : MockData.doctors.where((doc) {
            final matchesSearch = _searchQuery.isEmpty ||
                doc.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                doc.hospital.toLowerCase().contains(_searchQuery.toLowerCase());
            return matchesSearch;
          }).toList();

    final isFallback = matchingDoctors.isEmpty;

    return Scaffold(
      appBar: AppBar(
        title: Text(specialization.name),
      ),
      body: CustomScrollView(
        slivers: [
          // ── HERO CATEGORY BANNER ───────────────────────────────────
          SliverToBoxAdapter(
            child: Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: BorderRadius.circular(20),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        specialization.icon,
                        style: const TextStyle(fontSize: 34),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          specialization.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          specialization.description.isNotEmpty
                              ? specialization.description
                              : 'Connect with certified ${specialization.name} specialists',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 12,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${matchingDoctors.isNotEmpty ? matchingDoctors.length : specialization.doctorCount} Doctors Available',
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── SEARCH IN CATEGORY ─────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    onChanged: (val) => setState(() => _searchQuery = val),
                    decoration: InputDecoration(
                      hintText: 'Search within ${specialization.name}...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () => setState(() => _searchQuery = ''),
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (isFallback)
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF3E0),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.accent.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.info_outline, size: 20, color: AppColors.accent),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Showing recommended primary care specialists available for immediate teleconsultation in ${specialization.name}.',
                              style: const TextStyle(fontSize: 12, color: Color(0xFFE65100)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  Text(
                    'Available ${specialization.name} Specialists (${displayDoctors.length})',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            ),
          ),

          // ── DOCTORS LIST ───────────────────────────────────────────
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final doctor = displayDoctors[index];
                  return DoctorCard(
                    doctor: doctor,
                    onTap: () => context.push('/patient/doctor/${doctor.id}'),
                  );
                },
                childCount: displayDoctors.length,
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
    );
  }
}
