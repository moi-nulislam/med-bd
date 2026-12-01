// lib/features/consultations/presentation/screens/ai_health_chatbot_screen.dart
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/models/domain_models.dart';
import '../../../../core/services/ai_health_assistant_service.dart';

class AiHealthChatbotScreen extends StatefulWidget {
  const AiHealthChatbotScreen({super.key});

  @override
  State<AiHealthChatbotScreen> createState() => _AiHealthChatbotScreenState();
}

class _AiHealthChatbotScreenState extends State<AiHealthChatbotScreen> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<ChatMessageModel> _messages = [];
  bool _isLoading = false;
  bool _isAnalyzingImage = false;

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
    // Initialize with welcome message
    _messages.add(
      ChatMessageModel(
        id: 'welcome-0',
        text: AiHealthAssistantService.welcomeMessage,
        isUser: false,
        timestamp: DateTime.now(),
        suggestedQuestions: AiHealthAssistantService.defaultSuggestions,
      ),
    );
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 120,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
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

      // File size validation: max 5MB
      if (bytes.lengthInBytes > 5 * 1024 * 1024) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('File exceeds 5MB size limit. Please choose a smaller image.'),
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
              content: Text('Unsupported format. Please select a JPG, JPEG, PNG, or WEBP image.'),
              backgroundColor: AppColors.error,
            ),
          );
        }
        return;
      }

      setState(() {
        _selectedImageBytes = bytes;
        _selectedImageName = name;
        _selectedCategoryHint = 'auto';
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

  void _selectDemoSample(String type) {
    final bytes = base64Decode(_samplePngBase64);
    String name;
    String hint;
    String sampleNote;

    switch (type) {
      case 'skin':
        name = 'skin_rash_sample.jpg';
        hint = 'skin';
        sampleNote = 'I noticed this red itchy rash on my arm. What could it be?';
        break;
      case 'injury':
        name = 'minor_cut_wound.jpg';
        hint = 'injury';
        sampleNote = 'Minor cut on finger while cooking. How should I clean and bandage it?';
        break;
      case 'document':
        name = 'blood_test_cbc_report.png';
        hint = 'document';
        sampleNote = 'Can you review this CBC laboratory report and explain the parameters?';
        break;
      case 'xray':
        name = 'chest_radiograph_pa.jpg';
        hint = 'xray';
        sampleNote = 'Please review this chest X-ray image for any observations.';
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
      if (_textController.text.trim().isEmpty) {
        _textController.text = sampleNote;
      }
    });
  }

  void _showImagePickerSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.add_photo_alternate, color: AppColors.primary, size: 22),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Upload Medical Image',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          'Multimodal AI Image Understanding',
                          style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F9FF),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFBAE6FD)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline, size: 16, color: Color(0xFF0284C7)),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Supports JPG, PNG, WEBP (Max 5MB). AI analyzes skin conditions, minor cuts/injuries, medical reports, and radiographs.',
                        style: TextStyle(fontSize: 11, color: Color(0xFF0369A1)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.camera_alt_outlined, color: AppColors.primary),
                      label: const Text('Camera'),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _pickImage(ImageSource.camera);
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.photo_library_outlined),
                      label: const Text('Gallery'),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _pickImage(ImageSource.gallery);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              const Divider(),
              const SizedBox(height: 10),
              const Row(
                children: [
                  Icon(Icons.science_outlined, size: 16, color: AppColors.secondary),
                  SizedBox(width: 6),
                  Text(
                    'Instant Medical Test Demonstrations:',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primaryDark),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ActionChip(
                    avatar: const Text('🔬', style: TextStyle(fontSize: 13)),
                    label: const Text('Skin Rash (Dermatology)', style: TextStyle(fontSize: 11)),
                    backgroundColor: AppColors.primaryLight,
                    onPressed: () {
                      Navigator.pop(ctx);
                      _selectDemoSample('skin');
                    },
                  ),
                  ActionChip(
                    avatar: const Text('🩹', style: TextStyle(fontSize: 13)),
                    label: const Text('Minor Cut (First Aid)', style: TextStyle(fontSize: 11)),
                    backgroundColor: AppColors.primaryLight,
                    onPressed: () {
                      Navigator.pop(ctx);
                      _selectDemoSample('injury');
                    },
                  ),
                  ActionChip(
                    avatar: const Text('📄', style: TextStyle(fontSize: 13)),
                    label: const Text('CBC Lab Report (OCR)', style: TextStyle(fontSize: 11)),
                    backgroundColor: AppColors.primaryLight,
                    onPressed: () {
                      Navigator.pop(ctx);
                      _selectDemoSample('document');
                    },
                  ),
                  ActionChip(
                    avatar: const Text('🫁', style: TextStyle(fontSize: 13)),
                    label: const Text('Chest Radiograph (X-Ray)', style: TextStyle(fontSize: 11)),
                    backgroundColor: AppColors.primaryLight,
                    onPressed: () {
                      Navigator.pop(ctx);
                      _selectDemoSample('xray');
                    },
                  ),
                  ActionChip(
                    avatar: const Text('🚨', style: TextStyle(fontSize: 13)),
                    label: const Text('Severe Bleed (Emergency)', style: TextStyle(fontSize: 11)),
                    backgroundColor: const Color(0xFFFFEBEE),
                    onPressed: () {
                      Navigator.pop(ctx);
                      _selectDemoSample('emergency');
                    },
                  ),
                ],
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );
  }

  // ── SUBMIT HANDLER ──────────────────────────────────────────────────────
  Future<void> _handleSubmitted(String text) async {
    final trimmed = text.trim();
    final hasImage = _selectedImageBytes != null;

    if ((trimmed.isEmpty && !hasImage) || _isLoading) return;

    final imageBytesToSend = _selectedImageBytes;
    final imageNameToSend = _selectedImageName;
    final categoryHintToSend = _selectedCategoryHint;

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
      text: trimmed.isNotEmpty ? trimmed : 'Please analyze this medical image and recommend safe next steps.',
      isUser: true,
      timestamp: DateTime.now(),
      imageBytes: imageBytesToSend,
      imageName: imageNameToSend,
    );

    setState(() {
      _messages.add(userMsg);
    });
    _scrollToBottom();

    try {
      ChatMessageModel response;
      if (hasImage && imageBytesToSend != null) {
        response = await AiHealthAssistantService.processImageQuery(
          imageBytes: imageBytesToSend,
          prompt: trimmed,
          fileName: imageNameToSend,
          categoryHint: categoryHintToSend,
        );
      } else {
        response = await AiHealthAssistantService.processQuery(trimmed);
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
              text: 'Sorry, I encountered an error connecting to the health service. Please try again or seek emergency assistance if in distress.',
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            Stack(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    gradient: AppColors.primaryGradient,
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Text('🤖', style: TextStyle(fontSize: 20)),
                  ),
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: AppColors.success,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'MedBD Health Assistant',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'Multimodal Vision & Specialist Guide',
                    style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 12),
            child: ActionChip(
              avatar: const Icon(Icons.phone_in_talk, size: 14, color: Colors.white),
              label: const Text('Call 999', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
              backgroundColor: AppColors.error,
              side: BorderSide.none,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Calling Bangladesh National Emergency Hotline (999)...'),
                    backgroundColor: AppColors.error,
                  ),
                );
              },
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // ── EMERGENCY TOP BANNER ──────────────────────────────────
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            color: const Color(0xFFFFF3E0),
            child: const Row(
              children: [
                Icon(Icons.shield_outlined, size: 16, color: Color(0xFFE65100)),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'AI Health Assistant does not prescribe medicine or replace emergency clinical diagnosis.',
                    style: TextStyle(fontSize: 11, color: Color(0xFFE65100), fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),

          // ── CHAT MESSAGE LIST ─────────────────────────────────────
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              itemCount: _messages.length + (_isLoading ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == _messages.length && _isLoading) {
                  return _buildTypingIndicator();
                }
                final message = _messages[index];
                return _buildMessageItem(message);
              },
            ),
          ),

          // ── QUICK SUGGESTION CHIPS (IF AVAILABLE ON LAST BOT MSG) ─
          if (_messages.isNotEmpty && !_messages.last.isUser && _messages.last.suggestedQuestions.isNotEmpty && !_isLoading)
            Container(
              height: 42,
              margin: const EdgeInsets.only(bottom: 6),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: _messages.last.suggestedQuestions.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, idx) {
                  final suggestion = _messages.last.suggestedQuestions[idx];
                  return ActionChip(
                    label: Text(suggestion, style: const TextStyle(fontSize: 11, color: AppColors.primary, fontWeight: FontWeight.w500)),
                    backgroundColor: AppColors.primaryLight,
                    side: BorderSide(color: AppColors.primary.withValues(alpha: 0.2)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    onPressed: () => _handleSubmitted(suggestion),
                  );
                },
              ),
            ),

          // ── SELECTED IMAGE PREVIEW BANNER ────────────────────────
          if (_selectedImageBytes != null)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.memory(
                      _selectedImageBytes!,
                      width: 52,
                      height: 52,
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
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '${(_selectedImageBytes!.lengthInBytes / 1024).toStringAsFixed(1)} KB',
                                style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Text('Category: ', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                            DropdownButton<String>(
                              value: _selectedCategoryHint,
                              isDense: true,
                              underline: const SizedBox(),
                              style: const TextStyle(fontSize: 11, color: AppColors.primaryDark, fontWeight: FontWeight.bold),
                              items: const [
                                DropdownMenuItem(value: 'auto', child: Text('🤖 Auto-Detect')),
                                DropdownMenuItem(value: 'skin', child: Text('🔬 Skin Rash/Acne')),
                                DropdownMenuItem(value: 'injury', child: Text('🩹 Minor Cut/Burn')),
                                DropdownMenuItem(value: 'document', child: Text('📄 Lab Report (OCR)')),
                                DropdownMenuItem(value: 'xray', child: Text('🫁 Chest X-Ray')),
                              ],
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() => _selectedCategoryHint = val);
                                }
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 20, color: AppColors.textSecondary),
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

          // ── INPUT TEXT FIELD WITH ATTACHMENT BUTTON ───────────────
          SafeArea(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  // IMAGE ATTACHMENT BUTTON
                  IconButton(
                    icon: const Icon(Icons.add_photo_alternate_outlined, color: AppColors.primary, size: 24),
                    tooltip: 'Attach Medical Image',
                    onPressed: _showImagePickerSheet,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: TextField(
                      controller: _textController,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: _selectedImageBytes != null
                            ? 'Add notes about this image (optional)...'
                            : 'Describe your symptoms or ask first aid...',
                        hintStyle: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                        ),
                      ),
                      onSubmitted: _handleSubmitted,
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      padding: const EdgeInsets.all(12),
                    ),
                    icon: const Icon(Icons.send_rounded, size: 20, color: Colors.white),
                    onPressed: () => _handleSubmitted(_textController.text),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageItem(ChatMessageModel message) {
    if (message.isUser) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12, left: 48),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Flexible(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(18),
                    topRight: Radius.circular(18),
                    bottomLeft: Radius.circular(18),
                    bottomRight: Radius.circular(4),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (message.imageBytes != null) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.white24),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Image.memory(
                            message.imageBytes!,
                            width: 200,
                            height: 140,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      if (message.imageName != null) ...[
                        const SizedBox(height: 4),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.image_outlined, size: 12, color: Colors.white70),
                            const SizedBox(width: 4),
                            Text(
                              message.imageName!,
                              style: const TextStyle(color: Colors.white70, fontSize: 11),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 8),
                    ],
                    Text(
                      message.text,
                      style: const TextStyle(color: Colors.white, fontSize: 14, height: 1.4),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    // BOT MESSAGE
    return Padding(
      padding: const EdgeInsets.only(bottom: 14, right: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 28,
                height: 28,
                margin: const EdgeInsets.only(top: 2, right: 8),
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Text('🤖', style: TextStyle(fontSize: 14)),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // EMERGENCY HIGHLIGHT CONTAINER IF FLAGGED
                    if (message.isEmergency)
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFEBEE),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.error, width: 1.5),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.warning_amber_rounded, color: AppColors.error, size: 24),
                                SizedBox(width: 8),
                                Text(
                                  'CRITICAL EMERGENCY ALERT',
                                  style: TextStyle(color: AppColors.error, fontWeight: FontWeight.bold, fontSize: 14),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Immediate emergency medical evaluation required. Do not delay hospital care.',
                              style: TextStyle(color: Color(0xFFB71C1C), fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.error,
                                  minimumSize: const Size(double.infinity, 38),
                                ),
                                icon: const Icon(Icons.phone_in_talk, size: 16),
                                label: const Text('Call Bangladesh Emergency (999)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                onPressed: () {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Dialing 999 Emergency Services...'), backgroundColor: AppColors.error),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),

                    // MULTIMODAL AI VISION CATEGORY BADGE
                    if (message.detectedCategory != null) ...[
                      Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.auto_awesome, size: 14, color: AppColors.primary),
                            const SizedBox(width: 6),
                            Text(
                              'Vision AI: ${message.detectedCategory}',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primaryDark),
                            ),
                          ],
                        ),
                      ),
                    ],

                    // IMAGE ANALYSIS SUMMARY
                    if (message.imageAnalysisSummary != null) ...[
                      Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F8E9),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFF81C784)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.check_circle_outline, size: 16, color: Color(0xFF2E7D32)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                message.imageAnalysisSummary!,
                                style: const TextStyle(fontSize: 12, color: Color(0xFF1B5E20), fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    // MAIN TEXT CONTAINER
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(4),
                          topRight: Radius.circular(18),
                          bottomLeft: Radius.circular(18),
                          bottomRight: Radius.circular(18),
                        ),
                        border: Border.all(color: AppColors.border),
                        boxShadow: const [
                          BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2)),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            message.text,
                            style: const TextStyle(fontSize: 13.5, color: AppColors.textPrimary, height: 1.5),
                          ),
                          // ACTION BUTTON: FIND SPECIALISTS
                          if (message.suggestedSpecialization != null && !message.isEmergency) ...[
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                                icon: const Icon(Icons.person_search_outlined, size: 16),
                                label: Text(
                                  'Find ${message.suggestedSpecialization} Specialists',
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                                ),
                                onPressed: () {
                                  context.push(
                                    '/patient/category/${Uri.encodeComponent(message.suggestedSpecialization!)}',
                                  );
                                },
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      DateFormat('h:mm a').format(message.timestamp),
                      style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // ── EMBEDDED DOCTOR RECOMMENDATIONS ───────────────────────
          if (message.recommendedDoctors.isNotEmpty) ...[
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.only(left: 36),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.verified_user, size: 16, color: AppColors.primary),
                      const SizedBox(width: 6),
                      Text(
                        'Verified ${message.suggestedSpecialization ?? 'Specialists'} on MedBD:',
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.primaryDark),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 172,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: message.recommendedDoctors.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 10),
                      itemBuilder: (context, idx) {
                        final doctor = message.recommendedDoctors[idx];
                        return _buildDoctorMiniCard(doctor);
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDoctorMiniCard(DoctorModel doctor) {
    return Container(
      width: 250,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.primaryLight,
                child: Text(
                  doctor.name.split(' ').map((e) => e.isNotEmpty ? e[0] : '').take(2).join(),
                  style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 13),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      doctor.name,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      doctor.specialization,
                      style: const TextStyle(fontSize: 11, color: AppColors.secondary, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            doctor.hospital,
            style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.star, size: 13, color: Color(0xFFFFB300)),
                  const SizedBox(width: 2),
                  Text('${doctor.rating} (${doctor.totalReviews})', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                ],
              ),
              Text(
                '৳${doctor.consultationFee.toInt()}',
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.primary),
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
                    minimumSize: const Size(0, 30),
                  ),
                  onPressed: () => context.push('/patient/doctor/${doctor.id}'),
                  child: const Text('Profile', style: TextStyle(fontSize: 11)),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    minimumSize: const Size(0, 30),
                  ),
                  onPressed: () => context.push('/patient/doctor/${doctor.id}/book'),
                  child: const Text('Book', style: TextStyle(fontSize: 11)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Text('🤖', style: TextStyle(fontSize: 14)),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                ),
                const SizedBox(width: 8),
                Text(
                  _isAnalyzingImage
                      ? 'Analyzing medical image with Multimodal Vision AI...'
                      : 'Health Assistant is thinking...',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
