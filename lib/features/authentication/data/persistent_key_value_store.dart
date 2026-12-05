// lib/features/authentication/data/persistent_key_value_store.dart
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';

/// Storage abstraction for persisting encrypted credentials and local
/// account records across app restarts.
abstract class KeyValueStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

/// Production key-value store backed by [FlutterSecureStorage] with a local
/// application-documents file fallback when secure storage is unavailable
/// (e.g., certain desktop environments or headless widget tests).
class SecureKeyValueStore implements KeyValueStore {
  final FlutterSecureStorage _secureStorage;
  final Map<String, String> _memoryFallback = {};

  SecureKeyValueStore({FlutterSecureStorage? secureStorage})
      : _secureStorage = secureStorage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  @override
  Future<String?> read(String key) async {
    try {
      final value = await _secureStorage.read(key: key);
      if (value != null) return value;
    } on MissingPluginException {
      // Fallback handled below
    } on PlatformException {
      // Fallback handled below
    } catch (_) {
      // Fallback handled below
    }

    if (!kIsWeb) {
      try {
        final file = await _fallbackFile(key);
        if (await file.exists()) {
          return await file.readAsString();
        }
      } catch (_) {}
    }

    return _memoryFallback[key];
  }

  @override
  Future<void> write(String key, String value) async {
    _memoryFallback[key] = value;

    var persistedToSecure = false;
    try {
      await _secureStorage.write(key: key, value: value);
      persistedToSecure = true;
    } on MissingPluginException {
      persistedToSecure = false;
    } on PlatformException {
      persistedToSecure = false;
    } catch (_) {
      persistedToSecure = false;
    }

    if (!persistedToSecure && !kIsWeb) {
      try {
        final file = await _fallbackFile(key);
        await file.writeAsString(value, flush: true);
      } catch (_) {}
    }
  }

  @override
  Future<void> delete(String key) async {
    _memoryFallback.remove(key);

    try {
      await _secureStorage.delete(key: key);
    } catch (_) {}

    if (!kIsWeb) {
      try {
        final file = await _fallbackFile(key);
        if (await file.exists()) {
          await file.delete();
        }
      } catch (_) {}
    }
  }

  Future<File> _fallbackFile(String key) async {
    final dir = await getApplicationDocumentsDirectory();
    final safeKey = key.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    return File('${dir.path}${Platform.pathSeparator}medbd_$safeKey.json');
  }
}

/// Deterministic in-memory store for unit and widget tests.
class InMemoryKeyValueStore implements KeyValueStore {
  final Map<String, String> _data = {};

  @override
  Future<String?> read(String key) async => _data[key];

  @override
  Future<void> write(String key, String value) async {
    _data[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _data.remove(key);
  }
}
