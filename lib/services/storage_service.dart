import 'package:shared_preferences/shared_preferences.dart';

import '../models/inspection_form_model.dart';

class StorageService {
  static const String _key = 'inspection_form_data';
  static const String _statusKey = 'inspection_form_status';

  static Future<void> save(InspectionFormData data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, data.toJsonString());
    await prefs.setString(_statusKey, 'draft');
  }

  static Future<InspectionFormData?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString(_key);
    if (json == null || json.isEmpty) return null;
    try {
      return InspectionFormData.fromJsonString(json);
    } catch (_) {
      return null;
    }
  }

  static Future<void> markSubmitted() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_statusKey, 'submitted');
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
    await prefs.remove(_statusKey);
  }

  static Future<bool> hasDraft() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_key) != null &&
        prefs.getString(_statusKey) == 'draft';
  }
}
