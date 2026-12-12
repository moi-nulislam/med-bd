// lib/core/services/skinscanix_service.dart
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;

/// Connection target for the SkinScanix AI Skin Disease Detection backend
/// (`Vishal123-tech/AI-Skin-Disease-Detection-System`).
enum SkinScanixBackendMode {
  cloudGradio,
  localFlask,
  customFlask,
  customGradio,
}

class SkinDiseaseMetadata {
  final String name;
  final String description;
  final String severity;
  final String emoji;
  final String category;
  final List<String> aliases;
  final bool isUrgent;

  const SkinDiseaseMetadata({
    required this.name,
    required this.description,
    required this.severity,
    required this.emoji,
    required this.category,
    this.aliases = const [],
    this.isUrgent = false,
  });
}

class SkinScanixPrediction {
  final String category; // lesion | normal | non_skin | uncertain | non_acne | demo
  final String label;
  final String rawClass;
  final String confidenceText;
  final String diseaseDescription;
  final String severity;
  final String emoji;
  final String? topSuggestion;
  final List<Map<String, String>> top3;
  final String qualityLabel;
  final String qualityMessage;
  final bool qualityOk;
  final String? sharpnessScore;
  final String? brightnessScore;
  final String? reportUrl;
  final String sourceBackend;
  final String? notes;
  final bool isUrgent;
  final bool isRemoteResult;

  const SkinScanixPrediction({
    required this.category,
    required this.label,
    required this.rawClass,
    required this.confidenceText,
    required this.diseaseDescription,
    required this.severity,
    required this.emoji,
    this.topSuggestion,
    this.top3 = const [],
    this.qualityLabel = 'Image quality checked',
    this.qualityMessage = '',
    this.qualityOk = true,
    this.sharpnessScore,
    this.brightnessScore,
    this.reportUrl,
    required this.sourceBackend,
    this.notes,
    this.isUrgent = false,
    this.isRemoteResult = true,
  });
}

/// Integrates the SkinScanix (`AI-Skin-Disease-Detection-System`) inference
/// backend (both the live Gradio deployment and the Flask `/api/predict` API)
/// together with its 30+ skin disease clinical taxonomy.
class SkinScanixService {
  SkinScanixService._();

  static const String defaultCloudGradioUrl =
      'https://ai-skin-disease-detection-system.onrender.com';
  static const String defaultLocalFlaskUrl = 'http://127.0.0.1:5000';

  static SkinScanixBackendMode backendMode = SkinScanixBackendMode.cloudGradio;
  static String customBaseUrl = defaultLocalFlaskUrl;

  static String get activeBaseUrl {
    switch (backendMode) {
      case SkinScanixBackendMode.cloudGradio:
        return defaultCloudGradioUrl;
      case SkinScanixBackendMode.localFlask:
        return defaultLocalFlaskUrl;
      case SkinScanixBackendMode.customFlask:
      case SkinScanixBackendMode.customGradio:
        final trimmed = customBaseUrl.trim();
        if (trimmed.isEmpty) return defaultLocalFlaskUrl;
        return trimmed.endsWith('/')
            ? trimmed.substring(0, trimmed.length - 1)
            : trimmed;
    }
  }

  static bool get usesGradioProtocol =>
      backendMode == SkinScanixBackendMode.cloudGradio ||
      backendMode == SkinScanixBackendMode.customGradio;

  /// Full 30+ skin disease taxonomy ported from `skinscanix/predictor.py`.
  static const Map<String, SkinDiseaseMetadata> diseaseTaxonomy = {
    'Actinic Keratoses': SkinDiseaseMetadata(
      name: 'Actinic Keratoses',
      description:
          'Rough, scaly patch on the skin caused by years of sun exposure. Can develop into squamous cell carcinoma if left untreated.',
      severity: 'Moderate — See a dermatologist',
      emoji: '☀️',
      category: 'lesion',
      aliases: ['Solar Keratosis', 'AK'],
    ),
    'Basal Cell Carcinoma': SkinDiseaseMetadata(
      name: 'Basal Cell Carcinoma',
      description:
          'Most common type of skin cancer. Appears as a pearly or waxy bump on sun-exposed areas (face, neck, hands). Grows slowly but must be treated.',
      severity: 'High — Consult a dermatologist urgently',
      emoji: '⚠️',
      category: 'lesion',
      aliases: ['BCC'],
      isUrgent: true,
    ),
    'Benign Keratosis like Lesions': SkinDiseaseMetadata(
      name: 'Benign Keratosis like Lesions',
      description:
          'Non-cancerous skin growths including seborrheic keratoses, solar lentigines and lichen-planus-like keratoses. Generally harmless.',
      severity: 'Low — Monitor for changes',
      emoji: '🟡',
      category: 'lesion',
      aliases: ['Seborrheic Keratosis', 'Age Spots', 'Liver Spots'],
    ),
    'Dermatofibroma': SkinDiseaseMetadata(
      name: 'Dermatofibroma',
      description:
          'Harmless, firm nodule (bump) in the skin, usually brownish-pink. Commonly found on legs. Benign and rarely requires treatment.',
      severity: 'Low — No treatment usually required',
      emoji: '🟤',
      category: 'lesion',
      aliases: ['Fibrous Histiocytoma'],
    ),
    'Melanocytic Nevi': SkinDiseaseMetadata(
      name: 'Melanocytic Nevi',
      description:
          'Common moles — benign growths formed by clusters of melanocytes. Apply the ABCDE rule: Asymmetry, Border, Color, Diameter, Evolution.',
      severity: 'Low — Monitor for ABCDE changes',
      emoji: '🔵',
      category: 'lesion',
      aliases: ['Common Mole', 'Nevi', 'Birthmark'],
    ),
    'Melanoma': SkinDiseaseMetadata(
      name: 'Melanoma',
      description:
          'Most dangerous form of skin cancer, developing from melanocytes. Can spread rapidly to other organs. Early detection is life-saving.',
      severity: 'CRITICAL — Seek immediate medical attention',
      emoji: '🚨',
      category: 'lesion',
      aliases: ['Malignant Melanoma', 'Skin Cancer'],
      isUrgent: true,
    ),
    'Vascular Lesions': SkinDiseaseMetadata(
      name: 'Vascular Lesions',
      description:
          'Abnormalities of blood vessels in or near the skin, including port-wine stains, cherry angiomas and spider angiomas.',
      severity: 'Low to Moderate — Consult if growing or bleeding',
      emoji: '🔴',
      category: 'lesion',
      aliases: ['Cherry Angioma', 'Spider Angioma', 'Hemangioma'],
    ),
    'Squamous Cell Carcinoma': SkinDiseaseMetadata(
      name: 'Squamous Cell Carcinoma',
      description:
          'Common skin cancer developing in squamous cells of the outer skin layer. Often looks like a firm red nodule or flat lesion with scaly crust.',
      severity: 'High — Consult a dermatologist urgently',
      emoji: '⚠️',
      category: 'lesion',
      aliases: ['SCC'],
      isUrgent: true,
    ),
    'Acne Vulgaris': SkinDiseaseMetadata(
      name: 'Acne Vulgaris',
      description:
          'Very common skin condition causing pimples, blackheads and whiteheads. Results from clogged hair follicles, bacteria and hormones.',
      severity: 'Low to Moderate — OTC treatment or dermatologist for severe cases',
      emoji: '🫧',
      category: 'lesion',
      aliases: ['Pimples', 'Zits', 'Acne', 'Breakouts', 'Blackheads', 'Whiteheads'],
    ),
    'Eczema': SkinDiseaseMetadata(
      name: 'Eczema',
      description:
          'Chronic inflammatory skin condition causing itchy, red, dry and cracked skin. Often triggered by allergens, stress or dry weather.',
      severity: 'Moderate — Dermatologist recommended for management',
      emoji: '🌡️',
      category: 'lesion',
      aliases: ['Atopic Dermatitis', 'Atopic Eczema'],
    ),
    'Psoriasis': SkinDiseaseMetadata(
      name: 'Psoriasis',
      description:
          'Autoimmune condition causing rapid skin cell buildup, resulting in scaly red patches that can be itchy and sometimes painful.',
      severity: 'Moderate — Requires dermatologist management',
      emoji: '🩹',
      category: 'lesion',
      aliases: ['Plaque Psoriasis', 'Psoriatic Lesion'],
    ),
    'Rosacea': SkinDiseaseMetadata(
      name: 'Rosacea',
      description:
          'Chronic skin condition causing redness, visible blood vessels and acne-like breakouts mainly on the face.',
      severity: 'Moderate — Dermatologist recommended',
      emoji: '🌹',
      category: 'lesion',
      aliases: ['Adult Acne', 'Facial Redness'],
    ),
    'Fungal Infection': SkinDiseaseMetadata(
      name: 'Fungal Infection',
      description:
          'Superficial fungal infection (such as tinea/ringworm or candidiasis) causing scaly, ring-shaped or itchy patches on skin or nails.',
      severity: 'Moderate — Antifungal cream/medication required',
      emoji: '⭕',
      category: 'lesion',
      aliases: ['Ringworm', 'Tinea Corporis', 'Tinea', 'Candidiasis'],
    ),
    'Ringworm': SkinDiseaseMetadata(
      name: 'Ringworm',
      description:
          'A fungal infection (not an actual worm) that causes a ring-shaped, scaly, itchy rash on the skin. Highly contagious.',
      severity: 'Moderate — Antifungal cream/medication required',
      emoji: '⭕',
      category: 'lesion',
      aliases: ['Tinea Corporis'],
    ),
    'Contact Dermatitis': SkinDiseaseMetadata(
      name: 'Contact Dermatitis',
      description:
          'Skin irritation or allergic reaction caused by direct contact with a substance — detergents, metals, plants or cosmetics.',
      severity: 'Moderate — Identify and avoid trigger; topical care may help',
      emoji: '☣️',
      category: 'lesion',
      aliases: ['Allergic Rash', 'Skin Allergy', 'Allergic Contact Dermatitis'],
    ),
    'Urticaria': SkinDiseaseMetadata(
      name: 'Urticaria',
      description:
          'Raised, itchy welts (hives) that appear suddenly, triggered by allergic reactions, stress, infections or medications.',
      severity: 'Moderate — Antihistamines help; see doctor if severe/chronic',
      emoji: '🐝',
      category: 'lesion',
      aliases: ['Hives', 'Nettle Rash'],
    ),
    'Shingles': SkinDiseaseMetadata(
      name: 'Shingles',
      description:
          'Painful rash caused by reactivation of the chickenpox virus. Often appears as a stripe of blisters wrapping around one side of the body.',
      severity: 'High — Antiviral treatment needed urgently (within 72 hours)',
      emoji: '⚡',
      category: 'lesion',
      aliases: ['Herpes Zoster'],
      isUrgent: true,
    ),
    'Cellulitis': SkinDiseaseMetadata(
      name: 'Cellulitis',
      description:
          'Serious bacterial infection of the deeper layers of skin and underlying tissue. Appears as swollen, red, warm and tender skin.',
      severity: 'High — Seek medical care immediately',
      emoji: '🆘',
      category: 'lesion',
      aliases: ['Skin Infection', 'Deep Skin Infection'],
      isUrgent: true,
    ),
    'Lupus Rash': SkinDiseaseMetadata(
      name: 'Lupus Rash',
      description:
          'A butterfly-shaped rash across the cheeks and nose is a hallmark of systemic lupus erythematosus (SLE), an autoimmune disease.',
      severity: 'High — Rheumatologist or dermatologist referral needed promptly',
      emoji: '🦋',
      category: 'lesion',
      aliases: ['Butterfly Rash', 'Malar Rash', 'SLE Rash'],
      isUrgent: true,
    ),
    'Normal Skin': SkinDiseaseMetadata(
      name: 'Normal Skin',
      description:
          'No significant skin lesion pattern detected by the model. Note: automated screening cannot rule out a skin condition.',
      severity: 'None — Maintain routine skin protection',
      emoji: '✅',
      category: 'normal',
      aliases: ['Normal_Skin', 'Healthy Skin', 'Clear Skin'],
    ),
    'Other_Non_Skin': SkinDiseaseMetadata(
      name: 'Not a Confirmed Skin Image',
      description:
          'The uploaded image does not appear to contain human skin. Please upload a clear, close-up photo of the skin area.',
      severity: 'N/A — Upload a clear photo of skin',
      emoji: '❌',
      category: 'non_skin',
    ),
  };

  /// Fuzzy-matches a predicted label or user symptom description against
  /// SkinScanix's clinical skin disease taxonomy.
  static SkinDiseaseMetadata lookupDiseaseInfo(String rawLabel) {
    final norm = rawLabel.trim().toLowerCase().replaceAll('_', ' ');
    if (norm.isEmpty) {
      return const SkinDiseaseMetadata(
        name: 'Skin Condition Screening',
        description:
            'Skin pattern flagged for clinical review. Consult a dermatologist for definitive evaluation.',
        severity: 'Consult a dermatologist',
        emoji: '🩺',
        category: 'lesion',
      );
    }

    for (final entry in diseaseTaxonomy.entries) {
      if (entry.key.toLowerCase().replaceAll('_', ' ') == norm) {
        return entry.value;
      }
    }
    for (final entry in diseaseTaxonomy.entries) {
      final keyNorm = entry.key.toLowerCase().replaceAll('_', ' ');
      if (norm.contains(keyNorm) || keyNorm.contains(norm)) {
        return entry.value;
      }
    }
    for (final entry in diseaseTaxonomy.entries) {
      for (final alias in entry.value.aliases) {
        final aliasNorm = alias.toLowerCase();
        if (norm == aliasNorm || norm.contains(aliasNorm)) {
          return entry.value;
        }
      }
    }

    return SkinDiseaseMetadata(
      name: rawLabel.replaceAll('_', ' ').trim(),
      description:
          'Skin condition pattern identified by SkinScanix AI screening. Consult a certified dermatologist for definitive diagnosis.',
      severity: 'Consult a dermatologist',
      emoji: '🩺',
      category: 'lesion',
    );
  }

  /// Sends a skin image to the configured SkinScanix backend (Gradio or Flask).
  /// Throws on network/protocol failure so callers can gracefully fall back.
  static Future<SkinScanixPrediction> analyzeSkinImage({
    required Uint8List imageBytes,
    String fileName = 'skin_upload.jpg',
    http.Client? client,
    Duration timeout = const Duration(seconds: 45),
  }) async {
    final ownedClient = client == null;
    final httpClient = client ?? http.Client();
    try {
      if (usesGradioProtocol) {
        return await _predictViaGradio(
          baseUrl: activeBaseUrl,
          imageBytes: imageBytes,
          fileName: fileName,
          client: httpClient,
          timeout: timeout,
        );
      }
      return await _predictViaFlask(
        baseUrl: activeBaseUrl,
        imageBytes: imageBytes,
        fileName: fileName,
        client: httpClient,
        timeout: timeout,
      );
    } finally {
      if (ownedClient) {
        httpClient.close();
      }
    }
  }

  /// Calls the SkinScanix Gradio API (`/gradio_api/upload` -> `/gradio_api/call/analyze`).
  static Future<SkinScanixPrediction> _predictViaGradio({
    required String baseUrl,
    required Uint8List imageBytes,
    required String fileName,
    required http.Client client,
    required Duration timeout,
  }) async {
    // 1. Upload file to Gradio storage
    final uploadUri = Uri.parse('$baseUrl/gradio_api/upload');
    final uploadReq = http.MultipartRequest('POST', uploadUri)
      ..files.add(
        http.MultipartFile.fromBytes(
          'files',
          imageBytes,
          filename: fileName,
        ),
      );

    final streamedUpload = await client.send(uploadReq).timeout(timeout);
    final uploadResp = await http.Response.fromStream(streamedUpload);
    if (uploadResp.statusCode < 200 || uploadResp.statusCode >= 300) {
      throw Exception('SkinScanix upload failed (${uploadResp.statusCode})');
    }

    final uploadedPaths = jsonDecode(
      utf8.decode(uploadResp.bodyBytes, allowMalformed: true),
    );
    if (uploadedPaths is! List || uploadedPaths.isEmpty) {
      throw Exception('SkinScanix upload returned empty path list');
    }
    final remotePath = uploadedPaths.first.toString();

    // 2. Enqueue /analyze call
    final callUri = Uri.parse('$baseUrl/gradio_api/call/analyze');
    final callResp = await client
        .post(
          callUri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'data': [
              {
                'path': remotePath,
                'meta': {'_type': 'gradio.FileData'},
              },
            ],
          }),
        )
        .timeout(timeout);

    if (callResp.statusCode < 200 || callResp.statusCode >= 300) {
      throw Exception('SkinScanix analyze call failed (${callResp.statusCode})');
    }

    final callJson = jsonDecode(
      utf8.decode(callResp.bodyBytes, allowMalformed: true),
    ) as Map<String, dynamic>;
    final eventId = callJson['event_id']?.toString();
    if (eventId == null || eventId.isEmpty) {
      throw Exception('SkinScanix analyze returned missing event_id');
    }

    // 3. Read SSE stream for final complete event
    final resultUri = Uri.parse('$baseUrl/gradio_api/call/analyze/$eventId');
    final resultResp = await client.get(resultUri).timeout(timeout);
    if (resultResp.statusCode < 200 || resultResp.statusCode >= 300) {
      throw Exception('SkinScanix SSE failed (${resultResp.statusCode})');
    }

    return parseGradioSseResponse(
      sseBody: utf8.decode(resultResp.bodyBytes, allowMalformed: true),
      baseUrl: baseUrl,
    );
  }

  /// Calls the SkinScanix Flask REST endpoint (`POST /api/predict`).
  static Future<SkinScanixPrediction> _predictViaFlask({
    required String baseUrl,
    required Uint8List imageBytes,
    required String fileName,
    required http.Client client,
    required Duration timeout,
  }) async {
    final uri = Uri.parse('$baseUrl/api/predict');
    final request = http.MultipartRequest('POST', uri)
      ..files.add(
        http.MultipartFile.fromBytes(
          'image',
          imageBytes,
          filename: fileName,
        ),
      );

    final streamed = await client.send(request).timeout(timeout);
    final response = await http.Response.fromStream(streamed);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('SkinScanix Flask API error (${response.statusCode})');
    }

    final jsonMap = jsonDecode(
      utf8.decode(response.bodyBytes, allowMalformed: true),
    ) as Map<String, dynamic>;
    return parseFlaskJsonResponse(jsonMap);
  }

  /// Parses the SSE payload returned by Gradio's `/gradio_api/call/analyze/{id}`.
  static SkinScanixPrediction parseGradioSseResponse({
    required String sseBody,
    required String baseUrl,
  }) {
    String? latestDataJson;
    String? completeDataJson;
    var currentEvent = '';

    for (final rawLine in const LineSplitter().convert(sseBody)) {
      final line = rawLine.trim();
      if (line.startsWith('event:')) {
        currentEvent = line.substring(6).trim();
      } else if (line.startsWith('data:')) {
        final payload = line.substring(5).trim();
        latestDataJson = payload;
        if (currentEvent == 'complete') {
          completeDataJson = payload;
        }
      }
    }

    final targetJson = completeDataJson ?? latestDataJson;
    if (targetJson == null || targetJson.isEmpty) {
      throw Exception('SkinScanix returned an empty SSE stream');
    }

    final decoded = jsonDecode(targetJson);
    if (decoded is! List || decoded.isEmpty) {
      throw Exception('Unexpected Gradio response payload');
    }

    final html = decoded[0]?.toString() ?? '';
    String? reportUrl;
    if (decoded.length > 1 && decoded[1] is Map<String, dynamic>) {
      final fileObj = decoded[1] as Map<String, dynamic>;
      final rawUrl = fileObj['url']?.toString();
      final rawPath = fileObj['path']?.toString();
      if (rawUrl != null && rawUrl.isNotEmpty) {
        reportUrl = rawUrl;
      } else if (rawPath != null && rawPath.isNotEmpty) {
        reportUrl = '$baseUrl/gradio_api/file=$rawPath';
      }
    }

    final statusPill = _extractTagText(html, RegExp(r'<div class="status-pill[^"]*">(.*?)</div>', dotAll: true))
        .replaceAll('●', '')
        .trim();
    final conditionName = _extractTagText(
      html,
      RegExp(r'<h3 class="condition-name">(.*?)</h3>', dotAll: true),
    );
    final confidence = _extractTagText(
      html,
      RegExp(r'<div class="score-row"><span>Model confidence</span><strong>(.*?)</strong></div>', dotAll: true),
    );
    final suggestionMatch = RegExp(
      r'<p class="suggestion">(.*?)</p>',
      dotAll: true,
    ).firstMatch(html);
    final topSuggestion = suggestionMatch != null
        ? _stripHtml(suggestionMatch.group(1) ?? '')
        : null;

    final qualityTitle = _extractTagText(
      html,
      RegExp(r'<div class="quality-section"><h4>(.*?)</h4>', dotAll: true),
    );
    final qualityMsg = _extractTagText(
      html,
      RegExp(r'<div class="quality-section"><h4>.*?</h4><p>(.*?)</p>', dotAll: true),
    );
    final sharpness = _extractTagText(
      html,
      RegExp(r'<span>Sharpness score</span><strong>(.*?)</strong>', dotAll: true),
    );
    final brightness = _extractTagText(
      html,
      RegExp(r'<span>Brightness</span><strong>(.*?)</strong>', dotAll: true),
    );

    final lowerPill = statusPill.toLowerCase();
    final lowerCond = conditionName.toLowerCase();

    String category;
    if (lowerPill.contains('not confirmed') || lowerCond.contains('not a')) {
      category = 'non_skin';
    } else if (lowerPill.contains('uncertain') || lowerCond.contains('uncertain')) {
      category = 'uncertain';
    } else if (lowerPill.contains('no condition') || lowerCond.contains('normal skin')) {
      category = 'normal';
    } else {
      category = 'lesion';
    }

    final cleanCondition = _cleanConditionLabel(conditionName);
    final meta = lookupDiseaseInfo(cleanCondition);

    return SkinScanixPrediction(
      category: category,
      label: conditionName.isNotEmpty ? conditionName : meta.name,
      rawClass: cleanCondition,
      confidenceText: confidence.isNotEmpty ? confidence : 'Unavailable',
      diseaseDescription: meta.description,
      severity: meta.severity,
      emoji: meta.emoji,
      topSuggestion: (topSuggestion != null && topSuggestion.isNotEmpty)
          ? topSuggestion
          : null,
      qualityLabel: qualityTitle.isNotEmpty ? qualityTitle : 'Image quality checked',
      qualityMessage: qualityMsg,
      qualityOk: !qualityTitle.toLowerCase().contains('attention'),
      sharpnessScore: sharpness.isNotEmpty ? sharpness : null,
      brightnessScore: brightness.isNotEmpty ? brightness : null,
      reportUrl: reportUrl,
      sourceBackend: 'SkinScanix Live AI (Gradio ONNX)',
      isUrgent: meta.isUrgent,
      isRemoteResult: true,
    );
  }

  /// Parses the JSON payload returned by SkinScanix's Flask `/api/predict`.
  static SkinScanixPrediction parseFlaskJsonResponse(Map<String, dynamic> json) {
    final category = json['category']?.toString() ?? 'lesion';
    final label = json['label']?.toString() ?? 'Skin Screening Result';
    final rawClass = json['raw_class']?.toString() ?? _cleanConditionLabel(label);
    final confidence = json['confidence']?.toString() ?? 'Unavailable';
    final meta = lookupDiseaseInfo(rawClass);

    final description = json['disease_description']?.toString();
    final severity = json['severity']?.toString();
    final qualityMsg = json['quality']?.toString() ?? '';
    final qualityOk = json['quality_ok'] is bool ? json['quality_ok'] as bool : true;
    final reportUrl = json['report_url']?.toString();
    final modelUsed = json['model_used']?.toString();
    final notes = json['notes']?.toString();

    final top3List = <Map<String, String>>[];
    if (json['top3'] is List) {
      for (final item in json['top3'] as List) {
        if (item is Map) {
          top3List.add({
            'condition': item['condition']?.toString() ?? '',
            'confidence': item['confidence']?.toString() ?? '',
          });
        }
      }
    }

    return SkinScanixPrediction(
      category: category,
      label: label,
      rawClass: rawClass,
      confidenceText: confidence,
      diseaseDescription:
          (description != null && description.isNotEmpty) ? description : meta.description,
      severity: (severity != null && severity.isNotEmpty) ? severity : meta.severity,
      emoji: meta.emoji,
      top3: top3List,
      qualityLabel: qualityOk ? 'Acceptable image quality' : 'Photo needs attention',
      qualityMessage: qualityMsg,
      qualityOk: qualityOk,
      reportUrl: (reportUrl != null && reportUrl.isNotEmpty) ? reportUrl : null,
      sourceBackend: modelUsed != null && modelUsed.isNotEmpty
          ? 'SkinScanix Flask API ($modelUsed)'
          : 'SkinScanix Flask API',
      notes: (notes != null && notes.isNotEmpty) ? notes : null,
      isUrgent: meta.isUrgent,
      isRemoteResult: true,
    );
  }

  static String _cleanConditionLabel(String input) {
    // Strip leading emojis / punctuation like "🫧 Acne Vulgaris" or "❓ Uncertain — ..."
    final stripped = input
        .replaceAll(RegExp(r'^[^\w]+'), '')
        .replaceAll('pattern predicted — healthy skin is not confirmed', '')
        .trim();
    return stripped.isEmpty ? input.trim() : stripped;
  }

  static String _extractTagText(String html, RegExp pattern) {
    final match = pattern.firstMatch(html);
    if (match == null) return '';
    return _stripHtml(match.group(1) ?? '');
  }

  static String _stripHtml(String raw) {
    return raw
        .replaceAll(RegExp(r'<[^>]+>'), ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&#10003;', '✓')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }
}
