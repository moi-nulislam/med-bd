import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medbd/core/services/ai_health_assistant_service.dart';
import 'package:medbd/core/services/skinscanix_service.dart';

void main() {
  tearDown(() {
    SkinScanixService.backendMode = SkinScanixBackendMode.cloudGradio;
    SkinScanixService.customBaseUrl = SkinScanixService.defaultLocalFlaskUrl;
  });

  test('SkinScanixService parses Gradio upload, call, and SSE complete payload',
      () async {
    SkinScanixService.backendMode = SkinScanixBackendMode.cloudGradio;

    final mockClient = MockClient((request) async {
      if (request.url.path == '/gradio_api/upload') {
        return http.Response(
          jsonEncode(['/tmp/gradio/abc/rash.jpg']),
          200,
        );
      }
      if (request.url.path == '/gradio_api/call/analyze') {
        return http.Response(jsonEncode({'event_id': 'evt-123'}), 200);
      }
      if (request.url.path == '/gradio_api/call/analyze/evt-123') {
        const html = '''
<section class="result-card">
  <div class="status-pill review"><span>●</span> Potential skin condition</div>
  <h3 class="condition-name">🌡️ Eczema</h3>
  <div class="score-row"><span>Model confidence</span><strong>86.4%</strong></div>
  <div class="quality-section"><h4>Acceptable image quality</h4><p>Image quality is acceptable.</p>
    <div class="quality-grid"><div><span>Sharpness score</span><strong>145.2</strong></div>
    <div><span>Brightness</span><strong>132.0</strong></div></div>
  </div>
</section>''';
        final sse = 'event: generating\n'
            'data: ["<section>Loading</section>", null]\n\n'
            'event: complete\n'
            'data: ${jsonEncode([
              html,
              {
                'path': '/tmp/gradio/report.pdf',
                'url':
                    'https://ai-skin-disease-detection-system.onrender.com/gradio_api/file=/tmp/gradio/report.pdf',
              },
            ])}\n';
        return http.Response.bytes(utf8.encode(sse), 200);
      }
      return http.Response('Not found', 404);
    });

    final result = await SkinScanixService.analyzeSkinImage(
      imageBytes: Uint8List(512),
      fileName: 'rash.jpg',
      client: mockClient,
    );

    expect(result.category, 'lesion');
    expect(result.rawClass, 'Eczema');
    expect(result.confidenceText, '86.4%');
    expect(result.qualityOk, isTrue);
    expect(result.sharpnessScore, '145.2');
    expect(result.brightnessScore, '132.0');
    expect(
      result.reportUrl,
      'https://ai-skin-disease-detection-system.onrender.com/gradio_api/file=/tmp/gradio/report.pdf',
    );
  });

  test('SkinScanixService parses Flask /api/predict JSON with top3 predictions',
      () async {
    SkinScanixService.backendMode = SkinScanixBackendMode.localFlask;

    final mockClient = MockClient((request) async {
      expect(request.url.toString(), 'http://127.0.0.1:5000/api/predict');
      return http.Response.bytes(
        utf8.encode(
          jsonEncode({
            'status': 'success',
            'category': 'lesion',
            'label': '🫧 Acne Vulgaris',
            'raw_class': 'Acne Vulgaris',
            'confidence': '91.2%',
            'disease_description': 'Common acne test description.',
            'severity': 'Low to Moderate',
            'top3': [
              {'condition': 'Acne Vulgaris', 'confidence': '91.2%'},
              {'condition': 'Rosacea', 'confidence': '5.8%'},
              {'condition': 'Normal Skin', 'confidence': '3.0%'},
            ],
            'model_used': 'SCIN',
            'quality': 'Image quality is acceptable.',
            'quality_ok': true,
            'report_url': 'http://127.0.0.1:5000/reports/r1.pdf',
          }),
        ),
        200,
      );
    });

    final result = await SkinScanixService.analyzeSkinImage(
      imageBytes: Uint8List(512),
      fileName: 'face.jpg',
      client: mockClient,
    );

    expect(result.rawClass, 'Acne Vulgaris');
    expect(result.confidenceText, '91.2%');
    expect(result.top3.length, 3);
    expect(result.top3.first['condition'], 'Acne Vulgaris');
    expect(result.reportUrl, 'http://127.0.0.1:5000/reports/r1.pdf');
    expect(result.sourceBackend, 'SkinScanix Flask API (SCIN)');
  });

  test('AiHealthAssistantService routes skin image to SkinScanix and falls back cleanly',
      () async {
    SkinScanixService.backendMode = SkinScanixBackendMode.localFlask;

    final successClient = MockClient((request) async {
      return http.Response.bytes(
        utf8.encode(
          jsonEncode({
            'status': 'success',
            'category': 'lesion',
            'label': '🩹 Psoriasis',
            'raw_class': 'Psoriasis',
            'confidence': '78.5%',
            'disease_description': 'Autoimmune scaly patches.',
            'severity': 'Moderate — Requires dermatologist management',
            'top3': [
              {'condition': 'Psoriasis', 'confidence': '78.5%'},
              {'condition': 'Eczema', 'confidence': '15.0%'},
            ],
            'model_used': 'SCIN',
            'quality': 'Image quality is acceptable.',
            'quality_ok': true,
            'report_url': 'http://127.0.0.1:5000/reports/psoriasis.pdf',
          }),
        ),
        200,
      );
    });

    final msg = await AiHealthAssistantService.processImageQuery(
      imageBytes: Uint8List(512),
      fileName: 'arm.jpg',
      categoryHint: 'skin',
      httpClient: successClient,
    );

    expect(msg.confidenceScore, '78.5%');
    expect(msg.reportUrl, 'http://127.0.0.1:5000/reports/psoriasis.pdf');
    expect(msg.topPredictions.length, 2);
    expect(msg.suggestedSpecialization, 'Dermatology');
    expect(msg.recommendedDoctors, isNotEmpty);

    // Verify graceful fallback when backend returns 500
    final failingClient = MockClient((_) async => http.Response('err', 500));
    final fallbackMsg = await AiHealthAssistantService.processImageQuery(
      imageBytes: Uint8List(512),
      fileName: 'arm.jpg',
      categoryHint: 'skin',
      httpClient: failingClient,
    );

    expect(fallbackMsg.detectedCategory, 'SkinScanix Screening (Offline Fallback)');
    expect(fallbackMsg.suggestedSpecialization, 'Dermatology');
  });

  test('AiHealthAssistantService text queries leverage SkinScanix disease taxonomy',
      () async {
    final msg = await AiHealthAssistantService.processQuery(
      'I have itchy scaly patches that look like eczema',
    );
    expect(msg.text, contains('Eczema'));
    expect(msg.text, contains('SkinScanix Clinical Reference'));
    expect(msg.suggestedSpecialization, 'Dermatology');

    final urgentMsg = await AiHealthAssistantService.processQuery(
      'Could this dark changing mole be melanoma?',
    );
    expect(urgentMsg.isEmergency, isTrue);
    expect(urgentMsg.emergencyHotline, '999');
  });
}
