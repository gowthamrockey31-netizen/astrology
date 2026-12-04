// Non-web implementation delegates persistence to LocalDatabaseService app_state.
class AstrologyDetailsStorage {
  static String? loadWebData() => null;
  static void saveWebData(String data) {}
}
