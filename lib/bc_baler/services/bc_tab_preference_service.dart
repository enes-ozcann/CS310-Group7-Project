import 'package:shared_preferences/shared_preferences.dart';

class BcTabPreferenceService {
  static String _keyForUser(String userId) => 'bc_selected_tab_$userId';

  static Future<int?> getSelectedTab(String userId) async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getInt(_keyForUser(userId));
  }

  static Future<void> saveSelectedTab(String userId, int index) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setInt(_keyForUser(userId), index);
  }

  static Future<void> resetSelectedTab(String userId) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_keyForUser(userId));
  }
}
