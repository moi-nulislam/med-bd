// lib/app/app.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';

class MedBDApp extends StatelessWidget {
  final List<Override> providerOverrides;

  const MedBDApp({
    super.key,
    this.providerOverrides = const [],
  });

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      overrides: providerOverrides,
      child: MaterialApp.router(
        title: 'MedBD',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        routerConfig: appRouter,
      ),
    );
  }
}
