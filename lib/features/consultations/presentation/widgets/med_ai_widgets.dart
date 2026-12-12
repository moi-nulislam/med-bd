// lib/features/consultations/presentation/widgets/med_ai_widgets.dart
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';

/// Original Clinical Aurora palette for MedBD CareAI.
class MedAiColors {
  MedAiColors._();

  static const Color canvas = Color(0xFFF4F7FA);
  static const Color cardSurface = Color(0xFFFFFFFF);
  static const Color softTint = Color(0xFFEAF2FB);
  static const Color tealTint = Color(0xFFE6F7F5);
  static const Color composerSurface = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFDDE5EF);

  static const Color navy = Color(0xFF0F4C81);
  static const Color teal = Color(0xFF0D9488);
  static const Color cyan = Color(0xFF0891B2);

  static const LinearGradient brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [navy, teal],
  );

  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0D3B66), Color(0xFF0F4C81), Color(0xFF0D9488)],
  );
}

/// Custom medical cross + ECG pulse emblem unique to MedBD CareAI.
class MedAiPulseEmblem extends StatefulWidget {
  final double size;
  final bool animate;
  final bool monochrome;
  final Color? color;

  const MedAiPulseEmblem({
    super.key,
    this.size = 24,
    this.animate = false,
    this.monochrome = false,
    this.color,
  });

  @override
  State<MedAiPulseEmblem> createState() => _MedAiPulseEmblemState();
}

class _MedAiPulseEmblemState extends State<MedAiPulseEmblem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
    if (widget.animate) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant MedAiPulseEmblem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animate && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    } else if (!widget.animate && _controller.isAnimating) {
      _controller.stop();
      _controller.reset();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final emblem = SizedBox(
      width: widget.size,
      height: widget.size,
      child: CustomPaint(
        painter: _MedAiEmblemPainter(
          monochrome: widget.monochrome,
          color: widget.color,
        ),
      ),
    );

    if (!widget.animate) return emblem;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final scale = 0.94 + 0.09 * math.sin(_controller.value * math.pi);
        return Transform.scale(scale: scale, child: child);
      },
      child: emblem,
    );
  }
}

class _MedAiEmblemPainter extends CustomPainter {
  final bool monochrome;
  final Color? color;

  const _MedAiEmblemPainter({
    required this.monochrome,
    this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = Rect.fromLTWH(0, 0, w, h);

    // Outer rounded medical shield / squircle
    final bgPaint = Paint()..style = PaintingStyle.fill;
    if (monochrome || color != null) {
      bgPaint.color = (color ?? Colors.white).withValues(alpha: 0.22);
    } else {
      bgPaint.shader = MedAiColors.brandGradient.createShader(rect);
    }

    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(w * 0.28));
    canvas.drawRRect(rrect, bgPaint);

    // Crisp inner ECG heartbeat pulse line + subtle medical dot
    final strokeColor = monochrome || color != null
        ? (color ?? Colors.white)
        : Colors.white;
    final pulsePaint = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.6, w * 0.10)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path()
      ..moveTo(w * 0.14, h * 0.54)
      ..lineTo(w * 0.30, h * 0.54)
      ..lineTo(w * 0.41, h * 0.26)
      ..lineTo(w * 0.55, h * 0.74)
      ..lineTo(w * 0.67, h * 0.44)
      ..lineTo(w * 0.74, h * 0.54)
      ..lineTo(w * 0.86, h * 0.54);

    canvas.drawPath(path, pulsePaint);
  }

  @override
  bool shouldRepaint(covariant _MedAiEmblemPainter oldDelegate) {
    return oldDelegate.monochrome != monochrome || oldDelegate.color != color;
  }
}

/// Multi-part shimmering card skeleton displayed while MedBD CareAI processes a
/// symptom query or SkinScanix medical image.
class MedAiLoadingSkeleton extends StatefulWidget {
  final bool isAnalyzingImage;
  final String statusLabel;

  const MedAiLoadingSkeleton({
    super.key,
    required this.isAnalyzingImage,
    required this.statusLabel,
  });

  @override
  State<MedAiLoadingSkeleton> createState() => _MedAiLoadingSkeletonState();
}

class _MedAiLoadingSkeletonState extends State<MedAiLoadingSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shimmerController;

  @override
  void initState() {
    super.initState();
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1350),
    )..repeat();
  }

  @override
  void dispose() {
    _shimmerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: MedAiColors.cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: MedAiColors.border),
        boxShadow: [
          BoxShadow(
            color: MedAiColors.navy.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: AnimatedBuilder(
        animation: _shimmerController,
        builder: (context, _) {
          final slide = _shimmerController.value * 2.2 - 0.6;
          final gradient = LinearGradient(
            begin: Alignment(slide - 0.6, 0),
            end: Alignment(slide + 0.6, 0),
            colors: const [
              Color(0xFFE6ECF3),
              Color(0xFFD5E6F5),
              Color(0xFFD7F2EE),
              Color(0xFFE6ECF3),
            ],
          );

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Animated clinical header
              Row(
                children: [
                  const MedAiPulseEmblem(size: 26, animate: true),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      widget.statusLabel,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: MedAiColors.navy,
                      ),
                    ),
                  ),
                  _skeletonBox(gradient, width: 58, height: 20, radius: 10),
                ],
              ),
              const SizedBox(height: 14),

              // Summary badge skeleton
              _skeletonBox(gradient, width: 210, height: 26, radius: 12),
              const SizedBox(height: 12),

              // Text lines skeleton
              _skeletonFractionBox(gradient, widthFactor: 0.96, height: 12),
              const SizedBox(height: 8),
              _skeletonFractionBox(gradient, widthFactor: 0.88, height: 12),
              const SizedBox(height: 8),
              _skeletonFractionBox(gradient, widthFactor: 0.64, height: 12),
              const SizedBox(height: 14),

              // Dual metric cards skeleton (e.g., Confidence / Next Steps)
              Row(
                children: [
                  Expanded(
                    child: _skeletonBox(
                      gradient,
                      width: double.infinity,
                      height: 52,
                      radius: 12,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _skeletonBox(
                      gradient,
                      width: double.infinity,
                      height: 52,
                      radius: 12,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Action pill skeleton
              _skeletonBox(gradient, width: 185, height: 34, radius: 17),
            ],
          );
        },
      ),
    );
  }

  Widget _skeletonBox(
    LinearGradient gradient, {
    required double width,
    required double height,
    required double radius,
  }) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }

  Widget _skeletonFractionBox(
    LinearGradient gradient, {
    required double widthFactor,
    required double height,
  }) {
    return FractionallySizedBox(
      widthFactor: widthFactor,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(6),
        ),
      ),
    );
  }
}

/// Parses structured clinical AI responses (bold markers, numbered steps,
/// bullets, and warning callouts) into clean readable typography.
class FormattedAiResponseText extends StatelessWidget {
  final String text;

  const FormattedAiResponseText({super.key, required this.text});

  static final RegExp _boldPattern = RegExp(r'\*\*(.*?)\*\*');
  static final RegExp _numberedPattern = RegExp(r'^(\d+\.)\s+(.*)$');

  @override
  Widget build(BuildContext context) {
    final lines = text.split('\n');
    final widgets = <Widget>[];

    for (var i = 0; i < lines.length; i++) {
      final rawLine = lines[i];
      final trimmed = rawLine.trim();

      if (trimmed.isEmpty) {
        widgets.add(const SizedBox(height: 8));
        continue;
      }

      final isIndentedBullet =
          rawLine.startsWith('   •') || rawLine.startsWith('  •');
      if (trimmed.startsWith('•')) {
        final content = trimmed.substring(1).trim();
        final isWarning = content.startsWith('❌') || content.startsWith('⚠️');
        widgets.add(
          Padding(
            padding: EdgeInsets.only(
              left: isIndentedBullet ? 18 : 6,
              bottom: 5,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '•',
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.5,
                    fontWeight: FontWeight.bold,
                    color: isWarning ? AppColors.error : MedAiColors.teal,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildRichLine(
                    content,
                    baseStyle: TextStyle(
                      fontSize: 14,
                      height: 1.55,
                      color: isWarning
                          ? const Color(0xFFB91C1C)
                          : AppColors.textPrimary,
                      fontWeight: isWarning ? FontWeight.w500 : FontWeight.w400,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
        continue;
      }

      final numMatch = _numberedPattern.firstMatch(trimmed);
      if (numMatch != null) {
        final numPrefix = numMatch.group(1)!;
        final content = numMatch.group(2)!;
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 5),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  constraints: const BoxConstraints(minWidth: 22),
                  child: Text(
                    numPrefix,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.55,
                      fontWeight: FontWeight.w700,
                      color: MedAiColors.navy,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: _buildRichLine(
                    content,
                    baseStyle: const TextStyle(
                      fontSize: 14,
                      height: 1.55,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
        continue;
      }

      final isHeading = trimmed.endsWith(':') ||
          trimmed.startsWith('🚨') ||
          trimmed.startsWith('🔍') ||
          trimmed.startsWith('⚠️') ||
          trimmed.startsWith('🛡️') ||
          trimmed.startsWith('🩺') ||
          trimmed.startsWith('🩹') ||
          trimmed.startsWith('🩸') ||
          trimmed.startsWith('📄') ||
          trimmed.startsWith('🔬') ||
          trimmed.startsWith('🫀') ||
          trimmed.startsWith('🦶') ||
          trimmed.startsWith('💧') ||
          trimmed.startsWith('👃') ||
          trimmed.startsWith('📸') ||
          trimmed.startsWith('✅') ||
          trimmed.startsWith('❓');

      final isWarningHeading =
          trimmed.startsWith('⚠️') ||
          trimmed.startsWith('🚨') ||
          trimmed.startsWith('🛑');

      widgets.add(
        Padding(
          padding: EdgeInsets.only(
            top: isHeading ? 4 : 0,
            bottom: 4,
          ),
          child: _buildRichLine(
            trimmed,
            baseStyle: TextStyle(
              fontSize: isHeading ? 14.5 : 14,
              height: 1.55,
              fontWeight: isHeading ? FontWeight.w600 : FontWeight.w400,
              color: isWarningHeading
                  ? const Color(0xFFB45309)
                  : AppColors.textPrimary,
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: widgets,
    );
  }

  Widget _buildRichLine(String line, {required TextStyle baseStyle}) {
    final spans = <InlineSpan>[];
    var currentIndex = 0;

    for (final match in _boldPattern.allMatches(line)) {
      if (match.start > currentIndex) {
        spans.add(
          TextSpan(
            text: line.substring(currentIndex, match.start),
            style: baseStyle,
          ),
        );
      }
      spans.add(
        TextSpan(
          text: match.group(1),
          style: baseStyle.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      );
      currentIndex = match.end;
    }

    if (currentIndex < line.length) {
      spans.add(
        TextSpan(
          text: line.substring(currentIndex),
          style: baseStyle,
        ),
      );
    }

    return Text.rich(TextSpan(children: spans));
  }
}

/// Unique clinical topic row card with left accent indicator and action arrow.
class MedAiTopicTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final String tag;
  final IconData icon;
  final Color accentColor;
  final VoidCallback onTap;

  const MedAiTopicTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.tag,
    required this.icon,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: MedAiColors.cardSurface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: MedAiColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 4,
                height: 44,
                decoration: BoxDecoration(
                  color: accentColor,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 20, color: accentColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tag.toUpperCase(),
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                        color: accentColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
