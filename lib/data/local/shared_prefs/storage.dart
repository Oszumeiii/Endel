import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:rx_shared_preferences/rx_shared_preferences.dart';
import 'package:uuid/uuid.dart';

class _Keys {
  static const lang = 'lang';
  static const user = 'user';
  static const accessToken = 'access_token';
  static const refreshToken = 'refresh_token';
  static const deviceId = 'device_id';
  static const pushToken = 'push_token';
  static const apnsToken = 'apns_token';
  static const rememberMe = 'remember_me';
  static const themeMode = 'theme_mode';
  static const notificationManualDisabled = 'notification_manual_disabled';
  static const appLaunchCount = 'app_launch_count';
  static const deviceName = 'device_name';
  static const userDefault = 'user_default';
  static const soundscapeCategory = 'soundscape_category';
  static const soundscapeTrackPrefix = 'soundscape_track_';
  static const soundscapeWaveStyle = 'soundscape_wave_style';
  static const soundscapeTuneXPrefix = 'soundscape_tune_x_';
  static const soundscapeTuneYPrefix = 'soundscape_tune_y_';
  static const onboardingPreferences = 'onboarding_preferences_v1';
  static const hasSeenOnboarding = 'has_seen_onboarding';
}

class Storage {
  static late final SharedPreferences _preferences;

  static late final RxSharedPreferences _rxPreferences;

  static const _storage = FlutterSecureStorage();

  static Future<void> setup() async {
    _preferences = await SharedPreferences.getInstance();

    _rxPreferences = RxSharedPreferences(
      _preferences,

      kReleaseMode ? null : const RxSharedPreferencesDefaultLogger(),
    );
  }

  static T? _get<T>(String key) => _preferences.get(key) as T?;

  static Future<void> _set<T>(String key, T? val, {bool notify = false}) {
    if (val == null) {
      return notify ? _rxPreferences.remove(key) : _preferences.remove(key);
    }
    if (val is bool) {
      return notify
          ? _rxPreferences.setBool(key, val)
          : _preferences.setBool(key, val);
    }
    if (val is double) {
      return notify
          ? _rxPreferences.setDouble(key, val)
          : _preferences.setDouble(key, val);
    }
    if (val is int) {
      return notify
          ? _rxPreferences.setInt(key, val)
          : _preferences.setInt(key, val);
    }
    if (val is String) {
      return notify
          ? _rxPreferences.setString(key, val)
          : _preferences.setString(key, val);
    }
    if (val is List<String>) {
      notify
          ? _rxPreferences.setStringList(key, val)
          : _preferences.setStringList(key, val);
    }
    throw Exception('Type not supported!');
  }

  static Future<String?> _getSecure(String key) => _storage.read(key: key);

  static Future<void> _setSecure(String key, String? val) =>
      _storage.write(key: key, value: val);

  static Future<void> setAccessToken(String? accessToken) async {
    await _setSecure(_Keys.accessToken, accessToken);
  }

  static Future<String?> getAccessToken() async {
    return _getSecure(_Keys.accessToken);
  }

  static Future<void> setRefreshToken(String? refreshToken) async {
    await _setSecure(_Keys.refreshToken, refreshToken);
  }

  static Future<String?> getRefreshToken() async {
    return _getSecure(_Keys.refreshToken);
  }

  static String? get lang => _get(_Keys.lang);

  static Future setLang(String? val) => _set(_Keys.lang, val);

  static String get deviceId {
    String? deviceId = _get(_Keys.deviceId);
    if (deviceId == null) {
      deviceId = const Uuid().v4();
      setDeviceId(deviceId);
    }
    return deviceId;
  }

  static Future setDeviceId(String? val) => _set(_Keys.deviceId, val);

  static String? get pushToken => _get(_Keys.pushToken);

  static Future setPushToken(String? val) => _set(_Keys.pushToken, val);

  static String? get apnsToken => _get(_Keys.apnsToken);

  static Future setApnsToken(String? val) => _set(_Keys.apnsToken, val);

  static Future<void> setRememberMe(bool rememberMe) async {
    await _set(_Keys.rememberMe, rememberMe);
  }

  static bool get rememberMe => _get<bool>(_Keys.rememberMe) ?? false;

  static Future<void> setThemeMode(int themeMode) async {
    await _set(_Keys.themeMode, themeMode);
  }

  static int get themeMode => _get<int>(_Keys.themeMode) ?? 1;

  static Future<void> setNotificationManualDisabled(bool val) async {
    await _set(_Keys.notificationManualDisabled, val);
  }

  static bool get notificationManualDisabled =>
      _get<bool>(_Keys.notificationManualDisabled) ?? false;

  // App launch counter getters and setters
  static int get appLaunchCount => _get<int>(_Keys.appLaunchCount) ?? 0;

  static Future<void> setAppLaunchCount(int val) =>
      _set(_Keys.appLaunchCount, val);

  static Future<void> incrementAppLaunchCount() async {
    int currentCount = appLaunchCount;
    await setAppLaunchCount(currentCount + 1);
  }

  static bool get isSecondLaunch => appLaunchCount == 2;

  static String? get soundscapeCategoryId =>
      _get<String>(_Keys.soundscapeCategory);

  static Future<void> setSoundscapeCategoryId(String? categoryId) =>
      _set(_Keys.soundscapeCategory, categoryId);

  static String? soundscapeTrackId(String categoryId) =>
      _get<String>('${_Keys.soundscapeTrackPrefix}$categoryId');

  static Future<void> setSoundscapeTrackId(
    String categoryId,
    String? soundscapeId,
  ) => _set('${_Keys.soundscapeTrackPrefix}$categoryId', soundscapeId);

  static String? get soundscapeWaveStyleId =>
      _get<String>(_Keys.soundscapeWaveStyle);

  static Future<void> setSoundscapeWaveStyleId(String? waveStyleId) =>
      _set(_Keys.soundscapeWaveStyle, waveStyleId);

  static double? soundscapeTuneX(String categoryId) =>
      _get<double>('${_Keys.soundscapeTuneXPrefix}$categoryId');

  static double? soundscapeTuneY(String categoryId) =>
      _get<double>('${_Keys.soundscapeTuneYPrefix}$categoryId');

  static Future<void> setSoundscapeTunePosition(
    String categoryId,
    double x,
    double y,
  ) async {
    await _set('${_Keys.soundscapeTuneXPrefix}$categoryId', x);
    await _set('${_Keys.soundscapeTuneYPrefix}$categoryId', y);
  }

  static String? get deviceName => _get(_Keys.deviceName);

  static Future<void> setDeviceName(String? val) => _set(_Keys.deviceName, val);

  /// Optional onboarding answers, stored only on this device.
  static Map<String, dynamic> get onboardingPreferences {
    final raw = _get<String>(_Keys.onboardingPreferences);
    if (raw == null) return {};
    try {
      return Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } on FormatException {
      return {};
    } on TypeError {
      return {};
    }
  }

  static int? get onboardingSessionMinutes {
    final value = onboardingPreferences['sessionMinutes'];
    return value is int && const [15, 25, 45, 60].contains(value)
        ? value
        : null;
  }

  static Future<void> setOnboardingPreferences({
    required String? goal,
    required List<String> listeningTimes,
    required int? sessionMinutes,
  }) async {
    final answers = {
      'version': 1,
      'goal': goal,
      'listeningTimes': listeningTimes,
      'sessionMinutes': sessionMinutes,
    };
    await _set(_Keys.onboardingPreferences, jsonEncode(answers));
    if (appSettings.isNotEmpty) {
      await setAppSettings({...appSettings, ...answers});
    }
  }

  static Map<String, dynamic> get appSettings {
    try {
      return Map<String, dynamic>.from(
        jsonDecode(_get<String>('app_settings_v1') ?? '{}') as Map,
      );
    } catch (_) {
      return {};
    }
  }

  static Future<void> setAppSettings(Map<String, dynamic> value) =>
      _set('app_settings_v1', jsonEncode(value));

  static Map<String, int> get listeningHistory {
    try {
      final decoded =
          jsonDecode(_get<String>('listening_history_v1') ?? '{}') as Map;
      return {
        for (final entry in decoded.entries)
          if (entry.key is String && entry.value is int && entry.value >= 0)
            entry.key as String: entry.value as int,
      };
    } catch (_) {
      return {};
    }
  }

  static Future<void> setListeningHistory(Map<String, int> history) =>
      _set('listening_history_v1', jsonEncode(history));

  static bool get hasSeenOnboarding =>
      _get<bool>(_Keys.hasSeenOnboarding) ?? false;

  static Future<void> setHasSeenOnboarding(bool val) =>
      _set(_Keys.hasSeenOnboarding, val);
}
