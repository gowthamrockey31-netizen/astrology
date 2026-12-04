import 'package:flutter/services.dart';

const MethodChannel _channel = MethodChannel('com.astrocall.astrocall/directory_platform');

/// Picks an image from the Android/iOS gallery and returns an optimized
/// mobile JPEG data URL (`data:image/jpeg;base64,...`).
Future<String?> pickOptimizedProfileImage() async {
  try {
    final result = await _channel.invokeMethod<String>('pickOptimizedImage');
    return result;
  } catch (_) {
    return null;
  }
}

/// Launches the native device phone dialer pre-filled with [phoneNumber].
Future<bool> launchPhoneDialer(String phoneNumber) async {
  final sanitized = phoneNumber.replaceAll(RegExp(r'[^0-9+]'), '');
  if (sanitized.isEmpty) return false;
  try {
    final ok = await _channel.invokeMethod<bool>('dialPhone', {'phone': sanitized});
    return ok ?? false;
  } catch (_) {
    return false;
  }
}
