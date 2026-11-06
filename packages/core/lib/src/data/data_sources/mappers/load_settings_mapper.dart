import 'dart:convert';

import '../../../core/mappers/mapper.dart';
import '../../../domain/entities/load_settings_entity.dart';

/// `settings.json` ↔ settings. A missing key keeps its study default, so the
/// file can hold only what the person changed.
class LoadSettingsMapper implements Mapper<String, LoadSettingsEntity> {
  static const int schemaVersion = 1;

  const LoadSettingsMapper();

  /// Throws [FormatException] on a file it cannot read.
  @override
  LoadSettingsEntity mapFrom(String from) {
    final json = jsonDecode(from);
    if (json is! Map<String, Object?>) {
      throw const FormatException('Settings are not a JSON object');
    }
    const d = LoadSettingsEntity.studyDefaults;
    int number(String key, int fallback) {
      final value = json[key];
      if (value == null) return fallback;
      if (value is! num) throw FormatException('$key is not a number');
      return value.toInt();
    }

    final disabled = json['warnings_disabled_for'];
    return LoadSettingsEntity(
      windowMinutes: number('window_minutes', d.windowMinutes),
      minimumActiveMinutes: number(
        'minimum_active_minutes',
        d.minimumActiveMinutes,
      ),
      stretchedSwitchesPerHour: number(
        'stretched_switches_per_hour',
        d.stretchedSwitchesPerHour,
      ),
      overloadedSwitchesPerHour: number(
        'overloaded_switches_per_hour',
        d.overloadedSwitchesPerHour,
      ),
      breakMinutes: number('break_minutes', d.breakMinutes),
      maxOpenSessions: number('max_open_sessions', d.maxOpenSessions),
      warningsEnabled: json['warnings_enabled'] is bool
          ? json['warnings_enabled'] as bool
          : d.warningsEnabled,
      systemNotifications: json['system_notifications'] is bool
          ? json['system_notifications'] as bool
          : d.systemNotifications,
      warningCooldownMinutes: number(
        'warning_cooldown_minutes',
        d.warningCooldownMinutes,
      ),
      warningsDisabledFor: disabled is List
          ? {
              for (final agent in disabled)
                if (agent is String) agent,
            }
          : d.warningsDisabledFor,
      fatigueCheckIn: json['fatigue_check_in'] is bool
          ? json['fatigue_check_in'] as bool
          : d.fatigueCheckIn,
    );
  }

  @override
  String mapTo(LoadSettingsEntity to) {
    final json = {
      'schema_version': schemaVersion,
      'window_minutes': to.windowMinutes,
      'minimum_active_minutes': to.minimumActiveMinutes,
      'stretched_switches_per_hour': to.stretchedSwitchesPerHour,
      'overloaded_switches_per_hour': to.overloadedSwitchesPerHour,
      'break_minutes': to.breakMinutes,
      'max_open_sessions': to.maxOpenSessions,
      'warnings_enabled': to.warningsEnabled,
      'system_notifications': to.systemNotifications,
      'warning_cooldown_minutes': to.warningCooldownMinutes,
      'warnings_disabled_for': to.warningsDisabledFor.toList()..sort(),
      'fatigue_check_in': to.fatigueCheckIn,
    };
    return '${const JsonEncoder.withIndent('  ').convert(json)}\n';
  }
}
