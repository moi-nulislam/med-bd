// lib/core/utils/password_hasher.dart
import 'dart:convert';
import 'package:uuid/uuid.dart';

/// Lightweight salted password digest helper for the offline local account
/// store so credentials are never persisted in plaintext.
class PasswordHasher {
  PasswordHasher._();

  static const _uuid = Uuid();

  static String hashPassword(String password, {String? salt}) {
    final effectiveSalt = salt ?? _uuid.v4().replaceAll('-', '').substring(0, 16);
    final digest = _computeDigest('$effectiveSalt::$password');
    return '$effectiveSalt\$$digest';
  }

  static bool verifyPassword(String password, String storedHash) {
    final parts = storedHash.split('\$');
    if (parts.length != 2) return false;
    final salt = parts[0];
    final expected = hashPassword(password, salt: salt);
    return _constantTimeEquals(expected, storedHash);
  }

  static String _computeDigest(String input) {
    final bytes = utf8.encode(input);
    var stateA = 0x811c9dc5;
    var stateB = 0x9e3779b9;
    var stateC = 0x85ebca6b;
    var stateD = 0xc2b2ae35;

    for (var round = 0; round < 64; round++) {
      for (var i = 0; i < bytes.length; i++) {
        final b = bytes[i] ^ (round + i);
        stateA = ((stateA ^ b) * 0x01000193) & 0xFFFFFFFF;
        stateB = ((stateB + stateA + (b << 3)) ^ (stateB >> 7)) & 0xFFFFFFFF;
        stateC = ((stateC ^ stateB) * 0x45d9f3b) & 0xFFFFFFFF;
        stateD = ((stateD + stateC + round) ^ (stateA >> 5)) & 0xFFFFFFFF;
      }
      stateA = (stateA ^ (stateC << 4) ^ (stateD >> 3)) & 0xFFFFFFFF;
    }

    return [stateA, stateB, stateC, stateD]
        .map((v) => v.toRadixString(16).padLeft(8, '0'))
        .join();
  }

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }
}
