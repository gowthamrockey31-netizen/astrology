// ignore_for_file: avoid_web_libraries_in_flutter
import 'dart:async';
import 'dart:html' as html;

/// Web implementation: picks an image via file input and returns a data URL.
Future<String?> pickOptimizedProfileImage() {
  final completer = Completer<String?>();
  final uploadInput = html.FileUploadInputElement()..accept = 'image/*';
  uploadInput.click();
  uploadInput.onChange.listen((_) {
    final files = uploadInput.files;
    if (files == null || files.isEmpty) {
      if (!completer.isCompleted) completer.complete(null);
      return;
    }
    final reader = html.FileReader();
    reader.readAsDataUrl(files.first);
    reader.onLoadEnd.listen((_) {
      if (!completer.isCompleted) {
        completer.complete(reader.result as String?);
      }
    });
    reader.onError.listen((_) {
      if (!completer.isCompleted) completer.complete(null);
    });
  });
  return completer.future;
}

/// Web implementation: opens `tel:` URI for device dialer.
Future<bool> launchPhoneDialer(String phoneNumber) async {
  final sanitized = phoneNumber.replaceAll(RegExp(r'[^0-9+]'), '');
  if (sanitized.isEmpty) return false;
  try {
    html.window.open('tel:$sanitized', '_self');
    return true;
  } catch (_) {
    return false;
  }
}
