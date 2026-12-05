// lib/features/consultations/presentation/widgets/gemini_ui_widgets.dart
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';

/// Gemini-inspired visual tokens harmonized with MedBD's medical palette.
class GeminiColors {
  GeminiColors._();

  static const Color canvas = Color(0xFFFFFFFF);
  static const Color composerSurface = Color(0xFFF0F4F9);
  static const Color cardSurface = Color(0xFFF0F4F9);
  static const Color userBubble = Color(0xFFE8F0FE);
  static const Color chipSurface = Color(0xFFF8FAFD);
  static const Color subtleBorder = Color(0xFFDCE3EE);

  static const Color blue = Color(0xFF1A73E8);
  static const Color indigo = Color(0xFF4F46E5);
  static const Color teal = Color(0xFF00897B);

  static const List<Color> sparkleColors = [
    blue,
    indigo,
    teal,
  ];

  static const LinearGradient sparkleGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [blue, indigo, teal],
  );
}

/// Custom 4-point Gemini sparkle icon with optional smooth rotation & pulse.
class GeminiSparkleIcon extends StatefulWidget {
  final double size;
  final bool animate;
  final bool monochrome;
  final Color? color;

  const GeminiSparkleIcon({
    super.key,
    this.size = 24,
    this.animate = false,
    this.monochrome = false,
    this.color,
  });

  @override
  State<GeminiSparkleIcon> createState() => _GeminiSparkleIconState();
}

class _GeminiSparkleIconState extends State<GeminiSparkleIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    if (widget.animate) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant GeminiSparkleIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animate && !_controller.isAnimating) {
      _controller.repeat();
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
    final paintWidget = SizedBox(
      width: widget.size,
      height: widget.size,
      child: CustomPaint(
        painter: _GeminiSparklePainter(
          monochrome: widget.monochrome,
          color: widget.color,
        ),
      ),
    );

    if (!widget.animate) return paintWidget;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final pulse = 0.92 + 0.10 * math.sin(_controller.value * 2 * math.pi);
        return Transform.rotate(
          angle: _controller.value * 2 * math.pi,
          child: Transform.scale(
            scale: pulse,
            child: child,
          ),
        );
      },
      child: paintWidget,
    );
  }
}

class _GeminiSparklePainter extends CustomPainter {
  final bool monochrome;
  final Color? color;

  const _GeminiSparklePainter({
    required this.monochrome,
    this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;

    // 4-point concave diamond/star matching Gemini's signature silhouette.
    final path = Path()
      ..moveTo(cx, 0)
      ..quadraticBezierTo(cx, cy, w, cy)
      ..quadraticBezierTo(cx, cy, cx, h)
      ..quadraticBezierTo(cx, cy, 0, cy)
      ..quadraticBezierTo(cx, cy, cx, 0)
      ..close();

    final paint = Paint()..style = PaintingStyle.fill;
    if (monochrome || color != null) {
      paint.color = color ?? Colors.white;
    } else {
      paint.shader = GeminiColors.sparkleGradient.createShader(
        Rect.fromLTWH(0, 0, w, h),
      );
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _GeminiSparklePainter oldDelegate) {
    return oldDelegate.monochrome != monochrome || oldDelegate.color != color;
  }
}

/// Gemini-style gradient shimmer loading state with rotating sparkle.
class GeminiThinkingShimmer extends StatefulWidget {
  final bool isAnalyzingImage;

  const GeminiThinkingShimmer({
    super.key,
    required this.isAnalyzingImage,
  });

  @override
  State<GeminiThinkingShimmer> createState() => _GeminiThinkingShimmerState();
}

class _GeminiThinkingShimmerState extends State<GeminiThinkingShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shimmerController;

  @override
  void initState() {
    super.initState();
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _shimmerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const GeminiSparkleIcon(size: 22, animate: true),
              const SizedBox(width: 10),
              Text(
                widget.isAnalyzingImage
                    ? 'Analyzing medical image with Vision AI...'
                    : 'MedBD AI is thinking...',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: GeminiColors.blue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.only(left: 32),
            child: AnimatedBuilder(
              animation: _shimmerController,
              builder: (context, _) {
                final slide = _shimmerController.value * 2 - 0.5;
                final gradient = LinearGradient(
                  begin: Alignment(slide - 0.6, 0),
                  end: Alignment(slide + 0.6, 0),
                  colors: const [
                    Color(0xFFE8EEF7),
                    Color(0xFFD2E3FC),
                    Color(0xFFE0F2F1),
                    Color(0xFFE8EEF7),
                  ],
                );
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _shimmerBar(gradient, widthFactor: 0.94),
                    const SizedBox(height: 8),
                    _shimmerBar(gradient, widthFactor: 0.80),
                    const SizedBox(height: 8),
                    _shimmerBar(gradient, widthFactor: 0.56),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _shimmerBar(LinearGradient gradient, {required double widthFactor}) {
    return FractionallySizedBox(
      widthFactor: widthFactor,
      child: Container(
        height: 12,
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }
}

/// Parses structured AI health responses (bold markers, numbered steps, bullets,
/// and warning callouts) into clean Gemini-style editorial typography.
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

      // Indented sub-bullet ("   • ...") or top-level bullet ("• ...")
      final isIndentedBullet = rawLine.startsWith('   •') || rawLine.startsWith('  •');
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
                    color: isWarning ? AppColors.error : GeminiColors.blue,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildRichLine(
                    content,
                    baseStyle: TextStyle(
                      fontSize: 14.5,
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

      // Numbered list item ("1. Step...")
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
                      fontSize: 14.5,
                      height: 1.55,
                      fontWeight: FontWeight.w700,
                      color: GeminiColors.blue,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: _buildRichLine(
                    content,
                    baseStyle: const TextStyle(
                      fontSize: 14.5,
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

      // Section heading heuristic (ends with ':' or starts with section emoji)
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
          trimmed.startsWith('👃');

      final isWarningHeading =
          trimmed.startsWith('⚠️') || trimmed.startsWith('🚨') || trimmed.startsWith('🛑');

      widgets.add(
        Padding(
          padding: EdgeInsets.only(
            top: isHeading ? 4 : 0,
            bottom: 4,
          ),
          child: _buildRichLine(
            trimmed,
            baseStyle: TextStyle(
              fontSize: isHeading ? 15 : 14.5,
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

/// Gemini-style prompt starter card shown on the empty/welcome canvas.
class GeminiPromptCard extends StatelessWidget {
  final String title;
  final String category;
  final IconData icon;
  final Color iconColor;
  final VoidCallback onTap;

  const GeminiPromptCard({
    super.key,
    required this.title,
    required this.category,
    required this.icon,
    required this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: GeminiColors.cardSurface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: GeminiColors.subtleBorder.withValues(alpha: 0.7),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    category.toUpperCase(),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                      color: iconColor,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      height: 1.35,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.bottomRight,
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 18, color: iconColor),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
