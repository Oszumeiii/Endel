import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/foundation.dart';
import '../../data/local/shared_prefs/storage.dart';
import 'settings_data.dart';
import 'reminder_service.dart';

class SettingsCubit extends Cubit<SettingsData> {
  SettingsCubit({ReminderService? reminders})
    : reminders = reminders ?? ReminderService(),
      super(SettingsData.load());
  final ReminderService reminders;

  void reload() => emit(SettingsData.load());

  Future<void> restoreReminders({bool vietnamese = false}) async {
    if (!state.reminder) return;
    try {
      await reminders.sync(state, vietnamese: vietnamese);
    } catch (error) {
      debugPrint('Unable to restore reminders: $error');
    }
  }

  Future<void> save(SettingsData value, {bool vietnamese = false}) async {
    if (value.reminder && value.days.isEmpty) {
      throw ArgumentError('Choose a day');
    }
    final old = state;
    if (value.reminder &&
        !old.reminder &&
        !await reminders.requestPermission()) {
      throw ReminderPermissionDenied();
    }
    try {
      if (value.reminder || old.reminder) {
        await reminders.sync(value, vietnamese: vietnamese);
      }
      await Storage.setAppSettings(value.toJson());
      emit(value);
    } catch (_) {
      try {
        if (value.reminder || old.reminder) {
          await reminders.sync(old, vietnamese: vietnamese);
        }
      } catch (_) {}
      rethrow;
    }
  }
}
