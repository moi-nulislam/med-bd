import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medbd/features/consultations/presentation/screens/ai_health_chatbot_screen.dart';
import 'package:medbd/features/consultations/presentation/widgets/med_ai_widgets.dart';

void main() {
  Widget buildTestApp() {
    return const MaterialApp(
      home: AiHealthChatbotScreen(),
    );
  }

  testWidgets('CareAI welcome hub renders clinical banner, topic tiles, and composer',
      (WidgetTester tester) async {
    await tester.pumpWidget(buildTestApp());

    expect(find.text('MedBD CareAI'), findsOneWidget);
    expect(find.text('Hi Rahim, how are you feeling?'), findsOneWidget);
    expect(find.text('First aid steps for minor burns'), findsOneWidget);
    expect(find.text('Ask MedBD CareAI'), findsOneWidget);
    expect(find.textContaining('Gemini', findRichText: true), findsNothing);
  });

  testWidgets('Submitting a prompt displays skeleton while loading and resets on New Chat',
      (WidgetTester tester) async {
    await tester.pumpWidget(buildTestApp());

    await tester.enterText(find.byType(TextField), 'I have frequent headaches');
    await tester.pump();

    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pump();

    // Skeleton card appears while async service processes query
    expect(find.byType(MedAiLoadingSkeleton), findsOneWidget);
    expect(find.text('CareAI is preparing clinical guidance...'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump();

    expect(find.byType(MedAiLoadingSkeleton), findsNothing);
    expect(find.text('I have frequent headaches'), findsOneWidget);
    expect(find.text('MedBD CareAI'), findsWidgets);
    expect(find.text('Find Neurology Specialists'), findsOneWidget);
    expect(find.byTooltip('Copy response'), findsOneWidget);
    expect(find.byTooltip('Regenerate response'), findsOneWidget);

    // Tap New Chat button to return to welcome hub
    await tester.tap(find.byTooltip('New chat'));
    await tester.pump();

    expect(find.text('Hi Rahim, how are you feeling?'), findsOneWidget);
  });

  testWidgets('Instant Vision demo chip shows skeleton and submits multimodal query',
      (WidgetTester tester) async {
    await tester.pumpWidget(buildTestApp());

    await tester.ensureVisible(find.text('📄 CBC Lab Report'));
    await tester.tap(find.text('📄 CBC Lab Report'));
    await tester.pump();

    expect(find.byType(MedAiLoadingSkeleton), findsOneWidget);
    expect(
      find.text('Analyzing photo with SkinScanix & Vision AI...'),
      findsOneWidget,
    );

    await tester.pump(const Duration(milliseconds: 1000));
    await tester.pump();

    expect(find.byType(MedAiLoadingSkeleton), findsNothing);
    expect(find.text('Medical Document & Lab Report (OCR)'), findsOneWidget);
    expect(find.text('Find General Practice Specialists'), findsOneWidget);
  });
}
