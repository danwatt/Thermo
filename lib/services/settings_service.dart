import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';

class SettingsService extends ChangeNotifier {
  static const String _urlKey = 'ha_url';
  static const String _tokenKey = 'ha_token';
  static const String _hiddenKey = 'ha_hidden_thermos';

  String? _url;
  String? _token;
  List<String> _hiddenThermostats = [];

  String? get url => _url;
  String? get token => _token;
  List<String> get hiddenThermostats => List.unmodifiable(_hiddenThermostats);

  bool get isConfigured => _url != null && _url!.isNotEmpty && _token != null && _token!.isNotEmpty;

  SettingsService();

  Future<void> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _url = prefs.getString(_urlKey);
    _token = prefs.getString(_tokenKey);
    _hiddenThermostats = prefs.getStringList(_hiddenKey) ?? [];
    notifyListeners();
  }

  Future<void> saveSettings(String url, String token) async {
    final prefs = await SharedPreferences.getInstance();
    
    // Clean up URL
    String cleanUrl = url.trim();
    if (cleanUrl.endsWith('/')) {
      cleanUrl = cleanUrl.substring(0, cleanUrl.length - 1);
    }
    
    await prefs.setString(_urlKey, cleanUrl);
    await prefs.setString(_tokenKey, token.trim());
    
    _url = cleanUrl;
    _token = token.trim();
    notifyListeners();
  }

  Future<void> clearSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_urlKey);
    await prefs.remove(_tokenKey);
    await prefs.remove(_hiddenKey);
    _url = null;
    _token = null;
    _hiddenThermostats.clear();
    notifyListeners();
  }

  bool isHidden(String entityId) {
    return _hiddenThermostats.contains(entityId);
  }

  Future<void> toggleHidden(String entityId) async {
    if (_hiddenThermostats.contains(entityId)) {
      _hiddenThermostats.remove(entityId);
    } else {
      _hiddenThermostats.add(entityId);
    }
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_hiddenKey, _hiddenThermostats);
    notifyListeners();
  }
}
