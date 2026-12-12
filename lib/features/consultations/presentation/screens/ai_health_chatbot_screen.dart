// lib/features/consultations/presentation/screens/ai_health_chatbot_screen.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/models/domain_models.dart';
import '../../../../core/services/ai_health_assistant_service.dart';
import '../../../../core/services/skinscanix_service.dart';
import '../widgets/med_ai_widgets.dart';

class _ChatSession {
  final String id;
  final String title;
  final DateTime updatedAt;
  final List<ChatMessageModel> messages;

  const _ChatSession({
    required this.id,
    required this.title,
    required this.updatedAt,
    required this.messages,
  });
}

class AiHealthChatbotScreen extends StatefulWidget {
  const AiHealthChatbotScreen({super.key});

  @override
  State<AiHealthChatbotScreen> createState() => _AiHealthChatbotScreenState();
}

class _AiHealthChatbotScreenState extends State<AiHealthChatbotScreen> {
  final TextEditingController _textController = TextEditingController();
  final FocusNode _inputFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();

  final List<ChatMessageModel> _messages = [];
  final List<_ChatSession> _sessionHistory = [];
  final Map<String, String> _feedbackByMessageId = {};

  String _activeSessionId = DateTime.now().millisecondsSinceEpoch.toString();
  String _selectedMode = 'Health Triage';
  bool _isLoading = false;
  bool _isAnalyzingImage = false;
  bool _isComposerFocused = false;
  bool _hasInputText = false;

  // Image Upload State
  Uint8List? _selectedImageBytes;
  String? _selectedImageName;
  String _selectedCategoryHint = 'auto';

  // Standard sample PNG base64 for instant testing without camera/file access
  static const String _samplePngBase64 =
      'iVBORw0KGgoAAAANSUhEUgAAAAoAAAAKCAYAAACNMs+9AAAAFUlEQVR42mP8z8BQDwYZGBgY/jMAAFvj/wcg7h0HAAAAAElFTkSuQmCC';

  @override
  void initState() {
    super.initState();
    _inputFocusNode.addListener(() {
      if (mounted) {
        setState(() => _isComposerFocused = _inputFocusNode.hasFocus);
      }
    });
    _textController.addListener(() {
      final hasText = _textController.text.trim().isNotEmpty;
      if (hasText != _hasInputText && mounted) {
        setState(() => _hasInputText = hasText);
      }
    });
  }

  @override
  void dispose() {
    _textController.dispose();
    _inputFocusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 160,
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  // ── SESSION MANAGEMENT (NEW CHAT & HISTORY) ─────────────────────────────
  void _saveCurrentSessionIfNeeded() {
    if (_messages.isEmpty) return;
    final firstUserMsg = _messages.where((m) => m.isUser).firstOrNull;
    final title = firstUserMsg != null
        ? firstUserMsg.text.trim()
        : 'Clinical Consultation';
    final session = _ChatSession(
      id: _activeSessionId,
      title: title.length > 42 ? '${title.substring(0, 42)}...' : title,
      updatedAt: DateTime.now(),
      messages: List<ChatMessageModel>.from(_messages),
    );
    _sessionHistory.removeWhere((s) => s.id == _activeSessionId);
    _sessionHistory.insert(0, session);
  }

  void _startNewChat() {
    if (_isLoading) return;
    setState(() {
      _saveCurrentSessionIfNeeded();
      _messages.clear();
      _selectedImageBytes = null;
      _selectedImageName = null;
      _selectedCategoryHint = 'auto';
      _activeSessionId = DateTime.now().millisecondsSinceEpoch.toString();
    });
  }

  void _loadSession(_ChatSession session) {
    if (_isLoading) return;
    setState(() {
      _saveCurrentSessionIfNeeded();
      _activeSessionId = session.id;
      _messages
        ..clear()
        ..addAll(session.messages);
    });
    _scrollToBottom();
  }

  void _showHistorySheet() {
    _saveCurrentSessionIfNeeded();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: MedAiColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const MedAiPulseEmblem(size: 22),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Recent Sessions',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _startNewChat();
                    },
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('New session'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (_sessionHistory.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: MedAiColors.canvas,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: MedAiColors.border),
                  ),
                  child: const Column(
                    children: [
                      Icon(
                        Icons.chat_bubble_outline_rounded,
                        color: AppColors.textSecondary,
                        size: 28,
                      ),
                      SizedBox(height: 8),
                      Text(
                        'No previous consultations yet',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Your CareAI sessions from this visit will appear here.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 320),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: _sessionHistory.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, index) {
                      final session = _sessionHistory[index];
                      final isCurrent = session.id == _activeSessionId;
                      return Material(
                        color: isCurrent
                            ? MedAiColors.softTint
                            : MedAiColors.canvas,
                        borderRadius: BorderRadius.circular(14),
                        child: ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          leading: Icon(
                            Icons.medical_services_outlined,
                            size: 18,
                            color: isCurrent
                                ? MedAiColors.navy
                                : AppColors.textSecondary,
                          ),
                          title: Text(
                            session.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: isCurrent
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          subtitle: Text(
                            '${session.messages.length} messages • ${DateFormat('h:mm a').format(session.updatedAt)}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          trailing: isCurrent
                              ? const Icon(
                                  Icons.check_circle_rounded,
                                  size: 18,
                                  color: MedAiColors.teal,
                                )
                              : null,
                          onTap: () {
                            Navigator.pop(ctx);
                            if (!isCurrent) _loadSession(session);
                          },
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showModeSelectorSheet() {
    final modes = [
      (
        title: 'Health Triage',
        subtitle: 'Symptom triage, first aid & verified doctor matching',
        icon: Icons.medical_information_outlined,
      ),
      (
        title: 'SkinScanix Scan',
        subtitle:
            'Live skin disease screening (Acne, Eczema, Psoriasis, Fungal) + PDF',
        icon: Icons.biotech_outlined,
      ),
      (
        title: 'First Aid Guide',
        subtitle: 'Urgent burn, wound, sprain, choking & CPR protocols',
        icon: Icons.healing_outlined,
      ),
      (
        title: 'Lab & X-Ray Vision',
        subtitle: 'Analyze CBC lab reports, prescriptions & chest X-rays',
        icon: Icons.document_scanner_outlined,
      ),
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: MedAiColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Row(
                  children: [
                    MedAiPulseEmblem(size: 22),
                    SizedBox(width: 10),
                    Text(
                      'CareAI Clinical Mode',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ...modes.map((mode) {
                  final selected = _selectedMode == mode.title;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Material(
                      color: selected
                          ? MedAiColors.softTint
                          : MedAiColors.canvas,
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () {
                          setState(() {
                            _selectedMode = mode.title;
                            if (mode.title == 'SkinScanix Scan') {
                              _selectedCategoryHint = 'skin';
                            } else if (mode.title == 'Lab & X-Ray Vision') {
                              _selectedCategoryHint = 'document';
                            }
                          });
                          Navigator.pop(ctx);
                          if ((mode.title == 'Lab & X-Ray Vision' ||
                                  mode.title == 'SkinScanix Scan') &&
                              _selectedImageBytes == null) {
                            _showImagePickerSheet();
                          }
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  mode.icon,
                                  size: 20,
                                  color: selected
                                      ? MedAiColors.navy
                                      : AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      mode.title,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: selected
                                            ? MedAiColors.navy
                                            : AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      mode.subtitle,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (selected)
                                const Icon(
                                  Icons.check_circle_rounded,
                                  color: MedAiColors.teal,
                                  size: 20,
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 10),
                const Divider(),
                const SizedBox(height: 8),
                const Text(
                  'SKINSCANIX INFERENCE SERVER',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text(
                        'Cloud Server (Render)',
                        style: TextStyle(fontSize: 12),
                      ),
                      selected: SkinScanixService.backendMode ==
                          SkinScanixBackendMode.cloudGradio,
                      onSelected: (_) {
                        setState(() {
                          SkinScanixService.backendMode =
                              SkinScanixBackendMode.cloudGradio;
                        });
                        setSheetState(() {});
                      },
                    ),
                    ChoiceChip(
                      label: const Text(
                        'Local Flask (127.0.0.1:5000)',
                        style: TextStyle(fontSize: 12),
                      ),
                      selected: SkinScanixService.backendMode ==
                          SkinScanixBackendMode.localFlask,
                      onSelected: (_) {
                        setState(() {
                          SkinScanixService.backendMode =
                              SkinScanixBackendMode.localFlask;
                        });
                        setSheetState(() {});
                      },
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.tune_rounded, size: 15),
                      label: const Text(
                        'Custom URL',
                        style: TextStyle(fontSize: 12),
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _showCustomEndpointDialog();
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Endpoint: ${SkinScanixService.activeBaseUrl}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showCustomEndpointDialog() {
    final controller = TextEditingController(
      text: SkinScanixService.customBaseUrl,
    );
    var isRemoteWebUi =
        SkinScanixService.backendMode == SkinScanixBackendMode.customGradio;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'SkinScanix Server URL',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Connect to your local or LAN SkinScanix server.',
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                decoration: const InputDecoration(
                  labelText: 'Base URL',
                  hintText: 'http://192.168.1.10:5000',
                ),
              ),
              const SizedBox(height: 10),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'SSE Stream Protocol',
                  style: TextStyle(fontSize: 13),
                ),
                subtitle: const Text(
                  'Off = Flask /api/predict • On = Hosted UI stream',
                  style: TextStyle(fontSize: 11),
                ),
                value: isRemoteWebUi,
                onChanged: (v) => setDialogState(() => isRemoteWebUi = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                setState(() {
                  SkinScanixService.customBaseUrl = controller.text.trim();
                  SkinScanixService.backendMode = isRemoteWebUi
                      ? SkinScanixBackendMode.customGradio
                      : SkinScanixBackendMode.customFlask;
                });
                Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _showSafetyDisclaimerDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            MedAiPulseEmblem(size: 24),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Clinical Safety Notice',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        content: const Text(
          AiHealthAssistantService.welcomeMessage,
          style: TextStyle(
            fontSize: 13.5,
            height: 1.5,
            color: AppColors.textPrimary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  // ── IMAGE PICKING & VALIDATION ──────────────────────────────────────────
  Future<void> _pickImage(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 85,
      );
      if (picked == null) return;

      final bytes = await picked.readAsBytes();

      if (bytes.lengthInBytes > 5 * 1024 * 1024) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'File exceeds 5MB size limit. Please choose a smaller image.',
              ),
              backgroundColor: AppColors.error,
            ),
          );
        }
        return;
      }

      final name = picked.name.isNotEmpty ? picked.name : 'medical_upload.jpg';
      final lowerName = name.toLowerCase();
      final isValidExt = lowerName.endsWith('.jpg') ||
          lowerName.endsWith('.jpeg') ||
          lowerName.endsWith('.png') ||
          lowerName.endsWith('.webp');

      if (!isValidExt) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Unsupported format. Please select a JPG, JPEG, PNG, or WEBP image.',
              ),
              backgroundColor: AppColors.error,
            ),
          );
        }
        return;
      }

      setState(() {
        _selectedImageBytes = bytes;
        _selectedImageName = name;
        if (_selectedMode == 'SkinScanix Scan') {
          _selectedCategoryHint = 'skin';
        } else {
          _selectedCategoryHint = 'auto';
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error selecting image: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  void _selectDemoSample(String type, {bool autoSubmit = false}) {
    final bytes = base64Decode(_samplePngBase64);
    String name;
    String hint;
    String sampleNote;

    switch (type) {
      case 'skin':
        name = 'skin_rash_sample.jpg';
        hint = 'skin';
        sampleNote =
            'I noticed this red itchy rash on my arm. What could it be?';
        break;
      case 'injury':
        name = 'minor_cut_wound.jpg';
        hint = 'injury';
        sampleNote =
            'Minor cut on finger while cooking. How should I clean and bandage it?';
        break;
      case 'document':
        name = 'blood_test_cbc_report.png';
        hint = 'document';
        sampleNote =
            'Can you review this CBC laboratory report and explain the parameters?';
        break;
      case 'xray':
        name = 'chest_radiograph_pa.jpg';
        hint = 'xray';
        sampleNote =
            'Please review this chest X-ray image for any observations.';
        break;
      case 'emergency':
        name = 'deep_trauma_bleed.jpg';
        hint = 'emergency';
        sampleNote = 'Severe bleeding from deep laceration, what should I do?';
        break;
      default:
        name = 'medical_sample.jpg';
        hint = 'auto';
        sampleNote = 'Please examine this image.';
    }

    setState(() {
      _selectedImageBytes = bytes;
      _selectedImageName = name;
      _selectedCategoryHint = hint;
      if (_textController.text.trim().isEmpty || autoSubmit) {
        _textController.text = sampleNote;
      }
    });

    if (autoSubmit) {
      _handleSubmitted(sampleNote);
    }
  }

  void _showImagePickerSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: MedAiColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  const MedAiPulseEmblem(size: 24),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Upload Medical Photo or Report',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          'SkinScanix Dermatology AI • Lab OCR • Chest X-Ray (Max 5MB)',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 20),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _SheetSourceTile(
                      icon: Icons.photo_camera_outlined,
                      label: 'Camera',
                      subtitle: 'Capture photo',
                      color: MedAiColors.navy,
                      onTap: () {
                        Navigator.pop(ctx);
                        _pickImage(ImageSource.camera);
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _SheetSourceTile(
                      icon: Icons.photo_library_outlined,
                      label: 'Gallery',
                      subtitle: 'Choose file',
                      color: MedAiColors.teal,
                      onTap: () {
                        Navigator.pop(ctx);
                        _pickImage(ImageSource.gallery);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              const Text(
                'INSTANT CLINICAL VISION DEMOS',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.7,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildDemoChip(ctx, '🔬', 'Skin Rash', 'skin'),
                  _buildDemoChip(ctx, '🩹', 'Minor Cut', 'injury'),
                  _buildDemoChip(ctx, '📄', 'CBC Lab Report', 'document'),
                  _buildDemoChip(ctx, '🫁', 'Chest X-Ray', 'xray'),
                  _buildDemoChip(
                    ctx,
                    '🚨',
                    'Severe Bleed',
                    'emergency',
                    isDanger: true,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDemoChip(
    BuildContext ctx,
    String emoji,
    String label,
    String type, {
    bool isDanger = false,
  }) {
    return ActionChip(
      avatar: Text(emoji, style: const TextStyle(fontSize: 13)),
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: isDanger ? AppColors.error : AppColors.textPrimary,
        ),
      ),
      backgroundColor: isDanger
          ? const Color(0xFFFEF2F2)
          : MedAiColors.canvas,
      side: BorderSide(
        color: isDanger
            ? AppColors.error.withValues(alpha: 0.35)
            : MedAiColors.border,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      onPressed: () {
        Navigator.pop(ctx);
        _selectDemoSample(type);
      },
    );
  }

  // ── SUBMIT & REGENERATE HANDLERS ────────────────────────────────────────
  Future<void> _handleSubmitted(String text) async {
    final trimmed = text.trim();
    final hasImage = _selectedImageBytes != null;

    if ((trimmed.isEmpty && !hasImage) || _isLoading) return;

    final imageBytesToSend = _selectedImageBytes;
    final imageNameToSend = _selectedImageName;
    final categoryHintToSend = (_selectedCategoryHint == 'auto' &&
            _selectedMode == 'SkinScanix Scan')
        ? 'skin'
        : _selectedCategoryHint;

    _textController.clear();

    setState(() {
      _selectedImageBytes = null;
      _selectedImageName = null;
      _selectedCategoryHint = 'auto';
      _isLoading = true;
      _isAnalyzingImage = hasImage;
    });

    final userMsg = ChatMessageModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      text: trimmed.isNotEmpty
          ? trimmed
          : 'Please analyze this medical image and recommend safe next steps.',
      isUser: true,
      timestamp: DateTime.now(),
      imageBytes: imageBytesToSend,
      imageName: imageNameToSend,
    );

    setState(() {
      _messages.add(userMsg);
    });
    _scrollToBottom();

    await _fetchAiResponse(
      prompt: trimmed,
      imageBytes: imageBytesToSend,
      imageName: imageNameToSend,
      categoryHint: categoryHintToSend,
    );
  }

  Future<void> _regenerateResponse(int botMessageIndex) async {
    if (_isLoading) return;
    ChatMessageModel? previousUserMsg;
    for (var i = botMessageIndex - 1; i >= 0; i--) {
      if (_messages[i].isUser) {
        previousUserMsg = _messages[i];
        break;
      }
    }
    if (previousUserMsg == null) return;

    setState(() {
      _isLoading = true;
      _isAnalyzingImage = previousUserMsg!.imageBytes != null;
    });
    _scrollToBottom();

    await _fetchAiResponse(
      prompt: previousUserMsg.text,
      imageBytes: previousUserMsg.imageBytes,
      imageName: previousUserMsg.imageName,
      categoryHint: null,
    );
  }

  Future<void> _fetchAiResponse({
    required String prompt,
    Uint8List? imageBytes,
    String? imageName,
    String? categoryHint,
  }) async {
    try {
      ChatMessageModel response;
      if (imageBytes != null) {
        response = await AiHealthAssistantService.processImageQuery(
          imageBytes: imageBytes,
          prompt: prompt,
          fileName: imageName,
          categoryHint: categoryHint,
        );
      } else {
        response = await AiHealthAssistantService.processQuery(prompt);
      }

      if (mounted) {
        setState(() {
          _messages.add(response);
          _isLoading = false;
          _isAnalyzingImage = false;
        });
        _scrollToBottom();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _messages.add(
            ChatMessageModel(
              id: DateTime.now().millisecondsSinceEpoch.toString(),
              text:
                  'Sorry, I encountered an error connecting to the health service. Please try again or seek emergency assistance if in distress.',
              isUser: false,
              timestamp: DateTime.now(),
            ),
          );
          _isLoading = false;
          _isAnalyzingImage = false;
        });
        _scrollToBottom();
      }
    }
  }

  void _triggerEmergency999() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Calling Bangladesh National Emergency Hotline (999)...',
        ),
        backgroundColor: AppColors.error,
      ),
    );
  }

  void _showImageFullscreen(Uint8List bytes, String? name) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      name ?? 'Medical Image',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
            ),
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(20),
              ),
              child: InteractiveViewer(
                child: Image.memory(
                  bytes,
                  fit: BoxFit.contain,
                  height: 360,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openReportUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to open SkinScanix PDF report.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasMessages = _messages.isNotEmpty || _isLoading;
    final lastBotWithSuggestions = !_isLoading &&
        _messages.isNotEmpty &&
        !_messages.last.isUser &&
        _messages.last.suggestedQuestions.isNotEmpty;

    return Scaffold(
      backgroundColor: MedAiColors.canvas,
      appBar: _buildClinicalAppBar(),
      body: Column(
        children: [
          // ── SLIM CLINICAL STATUS STRIP ────────────────────────────
          _buildClinicalStatusStrip(),

          // ── MAIN WORKSPACE: WELCOME HUB OR CONVERSATION ──────────
          Expanded(
            child: hasMessages ? _buildMessageList() : _buildWelcomeHub(),
          ),

          // ── FOLLOW-UP CHIPS ───────────────────────────────────────
          if (lastBotWithSuggestions)
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                itemCount: _messages.last.suggestedQuestions.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, idx) {
                  final suggestion = _messages.last.suggestedQuestions[idx];
                  return ActionChip(
                    avatar: const Icon(
                      Icons.subdirectory_arrow_right_rounded,
                      size: 15,
                      color: MedAiColors.teal,
                    ),
                    label: Text(
                      suggestion,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: MedAiColors.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    onPressed: () => _handleSubmitted(suggestion),
                  );
                },
              ),
            ),

          // ── DOCKED CLINICAL COMPOSER ──────────────────────────────
          _buildClinicalComposer(),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildClinicalAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      titleSpacing: 0,
      leading: IconButton(
        icon: const Icon(
          Icons.arrow_back_rounded,
          color: AppColors.textPrimary,
        ),
        onPressed: () => context.pop(),
      ),
      title: InkWell(
        onTap: _showModeSelectorSheet,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const MedAiPulseEmblem(size: 28),
              const SizedBox(width: 9),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'MedBD CareAI',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            _selectedMode,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: MedAiColors.teal,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 14,
                          color: MedAiColors.teal,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        IconButton(
          icon: const Icon(
            Icons.history_rounded,
            color: AppColors.textPrimary,
          ),
          tooltip: 'Recent sessions',
          onPressed: _showHistorySheet,
        ),
        if (_messages.isNotEmpty)
          IconButton(
            icon: const Icon(
              Icons.add_comment_outlined,
              size: 21,
              color: AppColors.textPrimary,
            ),
            tooltip: 'New chat',
            onPressed: _startNewChat,
          ),
        Padding(
          padding: const EdgeInsets.only(right: 12, left: 2),
          child: InkWell(
            onTap: _triggerEmergency999,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFFEE2E2),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: AppColors.error.withValues(alpha: 0.3),
                ),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.phone_in_talk, size: 14, color: AppColors.error),
                  SizedBox(width: 4),
                  Text(
                    '999',
                    style: TextStyle(
                      color: AppColors.error,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildClinicalStatusStrip() {
    final engineLabel =
        SkinScanixService.backendMode == SkinScanixBackendMode.cloudGradio
            ? 'SkinScanix Cloud'
            : SkinScanixService.backendMode == SkinScanixBackendMode.localFlask
                ? 'Local Flask API'
                : 'Custom Server';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: const BoxDecoration(
        color: MedAiColors.softTint,
        border: Border(
          top: BorderSide(color: MedAiColors.border),
          bottom: BorderSide(color: MedAiColors.border),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: const BoxDecoration(
              color: MedAiColors.teal,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              'Engine: $engineLabel • Guidance only, not a diagnosis',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: MedAiColors.navy,
              ),
            ),
          ),
          InkWell(
            onTap: _showSafetyDisclaimerDialog,
            child: const Text(
              'Notice',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: MedAiColors.teal,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWelcomeHub() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Unique MedBD Clinical Hero Banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: MedAiColors.heroGradient,
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: MedAiColors.navy.withValues(alpha: 0.22),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const MedAiPulseEmblem(
                      size: 36,
                      animate: true,
                      monochrome: true,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Hi Rahim, how are you feeling?',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            '24/7 Symptom Triage & SkinScanix Vision',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.white.withValues(alpha: 0.85),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: MedAiColors.navy,
                          minimumSize: const Size(0, 40),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.biotech_outlined, size: 17),
                        label: const Text(
                          'Scan Skin Photo',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        onPressed: () {
                          setState(() {
                            _selectedMode = 'SkinScanix Scan';
                            _selectedCategoryHint = 'skin';
                          });
                          _showImagePickerSheet();
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.55),
                          ),
                          minimumSize: const Size(0, 40),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(
                          Icons.document_scanner_outlined,
                          size: 17,
                        ),
                        label: const Text(
                          'Lab / X-Ray',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        onPressed: _showImagePickerSheet,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Guided Clinical Topics
          const Text(
            'GUIDED CARE TOPICS',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.7,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          MedAiTopicTile(
            tag: 'First Aid',
            title: 'First aid steps for minor burns',
            subtitle: 'Cooling, dressing, and when to visit a clinic',
            icon: Icons.local_fire_department_outlined,
            accentColor: const Color(0xFFEA580C),
            onTap: () => _handleSubmitted('First aid for minor burns'),
          ),
          const SizedBox(height: 10),
          MedAiTopicTile(
            tag: 'Pediatrics',
            title: 'My child has a high fever',
            subtitle: 'Safe hydration, monitoring & Pediatrician advice',
            icon: Icons.child_care_outlined,
            accentColor: MedAiColors.teal,
            onTap: () => _handleSubmitted('My child has a high fever'),
          ),
          const SizedBox(height: 10),
          MedAiTopicTile(
            tag: 'Neurology',
            title: 'I have frequent headaches',
            subtitle: 'Relief measures & verified Neurologist matching',
            icon: Icons.psychology_outlined,
            accentColor: MedAiColors.navy,
            onTap: () => _handleSubmitted('I have frequent headaches'),
          ),
          const SizedBox(height: 18),

          // Quick Vision & Triage Demos
          const Text(
            'INSTANT SCREENING & TRIAGE DEMOS',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.7,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _quickStarterChip(
                '🔬 Skin Rash Photo',
                () => _selectDemoSample('skin', autoSubmit: true),
              ),
              _quickStarterChip(
                '📄 CBC Lab Report',
                () => _selectDemoSample('document', autoSubmit: true),
              ),
              _quickStarterChip(
                '🫁 Chest X-Ray',
                () => _selectDemoSample('xray', autoSubmit: true),
              ),
              _quickStarterChip(
                '🩹 Minor Cut First Aid',
                () => _handleSubmitted('Bleeding from a minor cut'),
              ),
              _quickStarterChip(
                '🚨 Chest Pain Triage',
                () => _handleSubmitted('Severe chest pain & sweating'),
                isEmergency: true,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _quickStarterChip(
    String label,
    VoidCallback onTap, {
    bool isEmergency = false,
  }) {
    return ActionChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: isEmergency ? AppColors.error : AppColors.textPrimary,
        ),
      ),
      backgroundColor: isEmergency
          ? const Color(0xFFFEF2F2)
          : Colors.white,
      side: BorderSide(
        color: isEmergency
            ? AppColors.error.withValues(alpha: 0.35)
            : MedAiColors.border,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      onPressed: onTap,
    );
  }

  Widget _buildMessageList() {
    final loadingStatus = _isAnalyzingImage
        ? 'Analyzing photo with SkinScanix & Vision AI...'
        : 'CareAI is preparing clinical guidance...';

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      itemCount: _messages.length + (_isLoading ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == _messages.length && _isLoading) {
          return MedAiLoadingSkeleton(
            isAnalyzingImage: _isAnalyzingImage,
            statusLabel: loadingStatus,
          );
        }
        final message = _messages[index];
        return _buildMessageItem(message, index);
      },
    );
  }

  Widget _buildMessageItem(ChatMessageModel message, int index) {
    if (message.isUser) {
      return _buildUserPromptBubble(message);
    }
    return _buildAiResponseCard(message, index);
  }

  Widget _buildUserPromptBubble(ChatMessageModel message) {
    final maxWidth = MediaQuery.of(context).size.width * 0.78;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: const BoxDecoration(
                gradient: MedAiColors.brandGradient,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                  bottomLeft: Radius.circular(20),
                  bottomRight: Radius.circular(6),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (message.imageBytes != null) ...[
                    GestureDetector(
                      onTap: () => _showImageFullscreen(
                        message.imageBytes!,
                        message.imageName,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Stack(
                          children: [
                            Image.memory(
                              message.imageBytes!,
                              width: 210,
                              height: 145,
                              fit: BoxFit.cover,
                            ),
                            Positioned(
                              right: 6,
                              bottom: 6,
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.55),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(
                                  Icons.zoom_out_map_rounded,
                                  size: 14,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (message.imageName != null) ...[
                      const SizedBox(height: 6),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.image_outlined,
                            size: 12,
                            color: Colors.white70,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              message.imageName!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 8),
                  ],
                  Text(
                    message.text,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14.5,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAiResponseCard(ChatMessageModel message, int index) {
    final feedback = _feedbackByMessageId[message.id];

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Clinical Response Header Bar
          Row(
            children: [
              const MedAiPulseEmblem(size: 24),
              const SizedBox(width: 8),
              const Text(
                'MedBD CareAI',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              if (message.detectedCategory != null) ...[
                const SizedBox(width: 8),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: MedAiColors.tealTint,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      message.detectedCategory!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: MedAiColors.teal,
                      ),
                    ),
                  ),
                ),
              ],
              const Spacer(),
              Text(
                DateFormat('h:mm a').format(message.timestamp),
                style: const TextStyle(
                  fontSize: 10.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const Divider(height: 20, color: MedAiColors.border),

          // Emergency Highlight Card
          if (message.isEmergency)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.error, width: 1.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        color: AppColors.error,
                        size: 22,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'CRITICAL EMERGENCY ALERT',
                          style: TextStyle(
                            color: AppColors.error,
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Immediate emergency medical evaluation required. Do not delay hospital care.',
                    style: TextStyle(
                      color: Color(0xFF991B1B),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.error,
                      minimumSize: const Size(double.infinity, 40),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.phone_in_talk, size: 16),
                    label: const Text(
                      'Call Bangladesh Emergency (999)',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                    onPressed: _triggerEmergency999,
                  ),
                ],
              ),
            ),

          // Image Analysis Summary Banner
          if (message.imageAnalysisSummary != null)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 9,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF6EE7B7)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.check_circle_outline_rounded,
                    size: 16,
                    color: AppColors.success,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      message.imageAnalysisSummary!,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF065F46),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Structured Clinical Text
          FormattedAiResponseText(text: message.text),

          // SkinScanix Structured Screening Metrics & PDF Report
          if (message.confidenceScore != null ||
              message.topPredictions.isNotEmpty ||
              message.reportUrl != null)
            _buildSkinScanixTelemetryCard(message),

          // Find Specialists Button
          if (message.suggestedSpecialization != null &&
              !message.isEmergency) ...[
            const SizedBox(height: 14),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: MedAiColors.softTint,
                foregroundColor: MedAiColors.navy,
                elevation: 0,
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.person_search_outlined, size: 17),
              label: Text(
                'Find ${message.suggestedSpecialization} Specialists',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              onPressed: () {
                context.push(
                  '/patient/category/${Uri.encodeComponent(message.suggestedSpecialization!)}',
                );
              },
            ),
          ],

          // Response Action Toolbar
          const SizedBox(height: 10),
          Row(
            children: [
              _ResponseActionIcon(
                icon: Icons.thumb_up_outlined,
                activeIcon: Icons.thumb_up_rounded,
                isActive: feedback == 'like',
                tooltip: 'Helpful',
                onTap: () {
                  setState(() {
                    _feedbackByMessageId[message.id] =
                        feedback == 'like' ? '' : 'like';
                  });
                },
              ),
              _ResponseActionIcon(
                icon: Icons.thumb_down_outlined,
                activeIcon: Icons.thumb_down_rounded,
                isActive: feedback == 'dislike',
                tooltip: 'Not helpful',
                onTap: () {
                  setState(() {
                    _feedbackByMessageId[message.id] =
                        feedback == 'dislike' ? '' : 'dislike';
                  });
                },
              ),
              _ResponseActionIcon(
                icon: Icons.refresh_rounded,
                tooltip: 'Regenerate response',
                onTap: () => _regenerateResponse(index),
              ),
              _ResponseActionIcon(
                icon: Icons.content_copy_rounded,
                tooltip: 'Copy response',
                onTap: () {
                  Clipboard.setData(ClipboardData(text: message.text));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Copied to clipboard'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                },
              ),
            ],
          ),

          // Verified MedBD Doctor Recommendations
          if (message.recommendedDoctors.isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(
                  Icons.verified_user_outlined,
                  size: 15,
                  color: MedAiColors.teal,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Verified ${message.suggestedSpecialization ?? 'Specialists'} on MedBD',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 176,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: message.recommendedDoctors.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, idx) {
                  return _buildDoctorMiniCard(
                    message.recommendedDoctors[idx],
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSkinScanixTelemetryCard(ChatMessageModel message) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: MedAiColors.canvas,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: MedAiColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.biotech_outlined,
                size: 16,
                color: MedAiColors.navy,
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'SkinScanix Screening Metrics',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              if (message.confidenceScore != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: MedAiColors.border),
                  ),
                  child: Text(
                    'Score: ${message.confidenceScore}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: MedAiColors.navy,
                    ),
                  ),
                ),
            ],
          ),
          if (message.severityLevel != null) ...[
            const SizedBox(height: 8),
            Text(
              'Severity: ${message.severityLevel}',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ],
          if (message.imageQualityNote != null) ...[
            const SizedBox(height: 4),
            Text(
              message.imageQualityNote!,
              style: const TextStyle(
                fontSize: 11.5,
                color: AppColors.textSecondary,
              ),
            ),
          ],
          if (message.topPredictions.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Text(
              'TOP PREDICTIONS',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            ...message.topPredictions.map((entry) {
              final cond = entry['condition'] ?? '';
              final pctStr = entry['confidence'] ?? '0%';
              final pctVal =
                  (double.tryParse(pctStr.replaceAll('%', '').trim()) ?? 0.0) /
                      100.0;
              return Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Text(
                        cond,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11.5),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 3,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: pctVal.clamp(0.0, 1.0),
                          minHeight: 6,
                          backgroundColor: Colors.white,
                          color: MedAiColors.teal,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 42,
                      child: Text(
                        pctStr,
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
          if (message.reportUrl != null) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: MedAiColors.navy,
                minimumSize: const Size(double.infinity, 38),
                side: const BorderSide(color: MedAiColors.border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.picture_as_pdf_outlined, size: 17),
              label: const Text(
                'Download SkinScanix PDF Report',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
              onPressed: () => _openReportUrl(message.reportUrl!),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDoctorMiniCard(DoctorModel doctor) {
    final initials = doctor.name
        .split(' ')
        .map((e) => e.isNotEmpty ? e[0] : '')
        .take(2)
        .join();

    return Container(
      width: 244,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: MedAiColors.canvas,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MedAiColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: MedAiColors.softTint,
                child: Text(
                  initials,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: MedAiColors.navy,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      doctor.name,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      doctor.specialization,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: MedAiColors.teal,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            doctor.hospital,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.star_rounded,
                    size: 15,
                    color: Color(0xFFF59E0B),
                  ),
                  const SizedBox(width: 3),
                  Text(
                    '${doctor.rating} (${doctor.totalReviews})',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              Text(
                '৳${doctor.consultationFee.toInt()}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: MedAiColors.navy,
                ),
              ),
            ],
          ),
          const Spacer(),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    minimumSize: const Size(0, 32),
                    side: const BorderSide(color: MedAiColors.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => context.push('/patient/doctor/${doctor.id}'),
                  child: const Text('Profile', style: TextStyle(fontSize: 11.5)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: MedAiColors.navy,
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    minimumSize: const Size(0, 32),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () =>
                      context.push('/patient/doctor/${doctor.id}/book'),
                  child: const Text('Book', style: TextStyle(fontSize: 11.5)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildClinicalComposer() {
    final canSend = (_hasInputText || _selectedImageBytes != null) && !_isLoading;

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: MedAiColors.border)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Attached Medical Image Preview
            if (_selectedImageBytes != null) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: MedAiColors.canvas,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: MedAiColors.border),
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.memory(
                        _selectedImageBytes!,
                        width: 48,
                        height: 48,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _selectedImageName ?? 'Medical Image',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: MedAiColors.softTint,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${(_selectedImageBytes!.lengthInBytes / 1024).toStringAsFixed(1)} KB',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: MedAiColors.navy,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          DropdownButton<String>(
                            value: _selectedCategoryHint,
                            isDense: true,
                            underline: const SizedBox(),
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: MedAiColors.teal,
                              fontWeight: FontWeight.w600,
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'auto',
                                child: Text('Auto-Detect Type'),
                              ),
                              DropdownMenuItem(
                                value: 'skin',
                                child: Text('Skin Scan (SkinScanix)'),
                              ),
                              DropdownMenuItem(
                                value: 'injury',
                                child: Text('Minor Cut / Burn'),
                              ),
                              DropdownMenuItem(
                                value: 'document',
                                child: Text('Lab Report (OCR)'),
                              ),
                              DropdownMenuItem(
                                value: 'xray',
                                child: Text('Chest X-Ray'),
                              ),
                            ],
                            onChanged: (val) {
                              if (val != null) {
                                setState(() => _selectedCategoryHint = val);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: AppColors.textSecondary,
                      ),
                      tooltip: 'Remove Image',
                      onPressed: () {
                        setState(() {
                          _selectedImageBytes = null;
                          _selectedImageName = null;
                          _selectedCategoryHint = 'auto';
                        });
                      },
                    ),
                  ],
                ),
              ),
            ],

            // Input Row + Quick Attach Actions
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.fromLTRB(8, 4, 6, 4),
              decoration: BoxDecoration(
                color: MedAiColors.canvas,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: _isComposerFocused
                      ? MedAiColors.teal
                      : MedAiColors.border,
                  width: _isComposerFocused ? 1.5 : 1,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.add_photo_alternate_outlined,
                      color: MedAiColors.navy,
                      size: 22,
                    ),
                    tooltip: 'Attach medical image or demo',
                    onPressed: _showImagePickerSheet,
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.photo_camera_outlined,
                      color: AppColors.textSecondary,
                      size: 21,
                    ),
                    tooltip: 'Take photo',
                    onPressed: () => _pickImage(ImageSource.camera),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _textController,
                      focusNode: _inputFocusNode,
                      minLines: 1,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.send,
                      style: const TextStyle(
                        fontSize: 14.5,
                        color: AppColors.textPrimary,
                      ),
                      decoration: InputDecoration(
                        hintText: _selectedImageBytes != null
                            ? 'Add symptom notes for this image...'
                            : 'Ask MedBD CareAI',
                        hintStyle: const TextStyle(
                          fontSize: 14.5,
                          color: AppColors.textSecondary,
                        ),
                        filled: false,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 11,
                        ),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                      ),
                      onSubmitted: _handleSubmitted,
                    ),
                  ),
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: canSend
                        ? () => _handleSubmitted(_textController.text)
                        : null,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 40,
                      height: 40,
                      margin: const EdgeInsets.only(bottom: 2),
                      decoration: BoxDecoration(
                        gradient: canSend ? MedAiColors.brandGradient : null,
                        color: canSend ? null : MedAiColors.border,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: _isLoading
                          ? const Padding(
                              padding: EdgeInsets.all(10),
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: MedAiColors.navy,
                              ),
                            )
                          : Icon(
                              Icons.send_rounded,
                              size: 19,
                              color: canSend
                                  ? Colors.white
                                  : AppColors.textSecondary,
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResponseActionIcon extends StatelessWidget {
  final IconData icon;
  final IconData? activeIcon;
  final bool isActive;
  final String tooltip;
  final VoidCallback onTap;

  const _ResponseActionIcon({
    required this.icon,
    this.activeIcon,
    this.isActive = false,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onTap,
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      padding: const EdgeInsets.all(6),
      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
      icon: Icon(
        isActive ? (activeIcon ?? icon) : icon,
        size: 17,
        color: isActive ? MedAiColors.teal : AppColors.textSecondary,
      ),
    );
  }
}

class _SheetSourceTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _SheetSourceTile({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: MedAiColors.canvas,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
