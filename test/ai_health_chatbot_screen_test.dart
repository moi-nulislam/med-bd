import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medbd/features/consultations/presentation/screens/ai_health_chatbot_screen.dart';

void main() {
  Widget buildTestApp() {
    return const MaterialApp(
      home: AiHealthChatbotScreen(),
    );
  }

  testWidgets('Gemini welcome canvas renders greeting, starter cards, and composer',
      (WidgetTester tester) async {
    await tester.pumpWidget(buildTestApp());

    expect(find.text('Hello, Rahim'), findsOneWidget);
    expect(find.text('How can I help your health today?'), findsOneWidget);
    expect(find.text('First aid steps for minor burns'), findsOneWidget);
    expect(find.text('Ask MedBD AI'), findsOneWidget);
  });

  testWidgets('Submitting a prompt displays Gemini response and resets on New Chat',
      (WidgetTester tester) async {
    await tester.pumpWidget(buildTestApp());

    await tester.enterText(find.byType(TextField), 'I have frequent headaches');
    await tester.pump();

    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pump();

    // Thinking shimmer appears while async service processes query
    expect(find.text('MedBD AI is thinking...'), findsOneWidget);

    // Wait for simulated 600ms delay in AiHealthAssistantService.processQuery
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump();

    expect(find.text('I have frequent headaches'), findsOneWidget);
    expect(find.text('MedBD AI'), findsWidgets);
    expect(find.text('Find Neurology Specialists'), findsOneWidget);
    expect(find.byTooltip('Copy response'), findsOneWidget);
    expect(find.byTooltip('Regenerate response'), findsOneWidget);

    // Tap New Chat button to return to welcome canvas
    await tester.tap(find.byTooltip('New chat'));
    await tester.pump();

    expect(find.text('Hello, Rahim'), findsOneWidget);
  });

  testWidgets('Instant Vision demo chip submits multimodal query',
      (WidgetTester tester) async {
    await tester.pumpWidget(buildTestApp());

    await tester.ensureVisible(find.text('📄 CBC Lab Report'));
    await tester.tap(find.text('📄 CBC Lab Report'));
    await tester.pump();

    expect(find.text('Analyzing medical image with Vision AI...'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1000));
    await tester.pump();

    expect(find.text('Medical Document & Lab Report (OCR)'), findsOneWidget);
    expect(find.text('Find General Practice Specialists'), findsOneWidget);
  });
}
