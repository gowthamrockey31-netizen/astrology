// ignore_for_file: avoid_web_libraries_in_flutter
import 'dart:html' as html;

class AstrologyDetailsStorage {
  static const String _key = 'astrology_details_table_v1';

  static String? loadWebData() {
    try {
      return html.window.localStorage[_key];
    } catch (_) {
      return null;
    }
  }

  static void saveWebData(String data) {
    try {
      html.window.localStorage[_key] = data;
    } catch (_) {}
  }
}
