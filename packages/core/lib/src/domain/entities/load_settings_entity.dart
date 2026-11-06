/// The person's own rules for the live load indicator. Defaults are informed
/// by published studies (see .agents/PRODUCT.md, section 3), not validated
/// thresholds: everything here is editable.
class LoadSettingsEntity {
  /// Last N minutes the indicator looks at.
  final int windowMinutes;

  /// Activity needed before saying anything: after only 20 minutes of
  /// frequent interruptions, people reported more stress (Mark, Gudith,
  /// Klocke, CHI 2008).
  final int minimumActiveMinutes;

  /// Above this, each task gets less time than resuming one takes: 11 to 17
  /// min on average after an alert (Iqbal and Horvitz, CHI 2007).
  final int stretchedSwitchesPerHour;

  /// An interruption every 2 minutes raised stress, frustration and workload
  /// (Mark, Gudith, Klocke, CHI 2008).
  final int overloadedSwitchesPerHour;

  /// A gap this long counts as a break: HSE advises short, frequent breaks,
  /// for example 5 to 10 min every hour; micro-breaks slightly reduce fatigue
  /// (Albulescu et al. 2022).
  final int breakMinutes;

  /// Above this, more sessions than short-term memory holds, about 4 chunks
  /// (Cowan 2001).
  final int maxOpenSessions;

  final bool warningsEnabled;

  /// Also show each chat warning as a system notification, so it cannot be
  /// missed (decided 2026-10-27: the chat line alone was too discreet).
  final bool systemNotifications;

  /// At most one chat warning per this many minutes.
  final int warningCooldownMinutes;

  /// Agents the person turned chat warnings off for.
  final Set<String> warningsDisabledFor;

  /// Ask once a day how tired the person feels.
  final bool fatigueCheckIn;

  const LoadSettingsEntity({
    this.windowMinutes = 60,
    this.minimumActiveMinutes = 20,
    this.stretchedSwitchesPerHour = 6,
    this.overloadedSwitchesPerHour = 30,
    this.breakMinutes = 5,
    this.maxOpenSessions = 4,
    this.warningsEnabled = true,
    this.systemNotifications = true,
    this.warningCooldownMinutes = 60,
    this.warningsDisabledFor = const {},
    this.fatigueCheckIn = true,
  });

  /// The values a person can always return to.
  static const LoadSettingsEntity studyDefaults = LoadSettingsEntity();

  /// Every number positive, overloaded above stretched, the minimum within the
  /// window.
  bool get isValid =>
      windowMinutes > 0 &&
      minimumActiveMinutes > 0 &&
      minimumActiveMinutes <= windowMinutes &&
      stretchedSwitchesPerHour > 0 &&
      overloadedSwitchesPerHour > stretchedSwitchesPerHour &&
      breakMinutes > 0 &&
      breakMinutes < windowMinutes &&
      maxOpenSessions > 0 &&
      warningCooldownMinutes > 0;

  LoadSettingsEntity copyWith({
    int? windowMinutes,
    int? minimumActiveMinutes,
    int? stretchedSwitchesPerHour,
    int? overloadedSwitchesPerHour,
    int? breakMinutes,
    int? maxOpenSessions,
    bool? warningsEnabled,
    bool? systemNotifications,
    int? warningCooldownMinutes,
    Set<String>? warningsDisabledFor,
    bool? fatigueCheckIn,
  }) => LoadSettingsEntity(
    windowMinutes: windowMinutes ?? this.windowMinutes,
    minimumActiveMinutes: minimumActiveMinutes ?? this.minimumActiveMinutes,
    stretchedSwitchesPerHour:
        stretchedSwitchesPerHour ?? this.stretchedSwitchesPerHour,
    overloadedSwitchesPerHour:
        overloadedSwitchesPerHour ?? this.overloadedSwitchesPerHour,
    breakMinutes: breakMinutes ?? this.breakMinutes,
    maxOpenSessions: maxOpenSessions ?? this.maxOpenSessions,
    warningsEnabled: warningsEnabled ?? this.warningsEnabled,
    systemNotifications: systemNotifications ?? this.systemNotifications,
    warningCooldownMinutes:
        warningCooldownMinutes ?? this.warningCooldownMinutes,
    warningsDisabledFor: warningsDisabledFor ?? this.warningsDisabledFor,
    fatigueCheckIn: fatigueCheckIn ?? this.fatigueCheckIn,
  );

  @override
  bool operator ==(Object other) =>
      other is LoadSettingsEntity &&
      other.windowMinutes == windowMinutes &&
      other.minimumActiveMinutes == minimumActiveMinutes &&
      other.stretchedSwitchesPerHour == stretchedSwitchesPerHour &&
      other.overloadedSwitchesPerHour == overloadedSwitchesPerHour &&
      other.breakMinutes == breakMinutes &&
      other.maxOpenSessions == maxOpenSessions &&
      other.warningsEnabled == warningsEnabled &&
      other.systemNotifications == systemNotifications &&
      other.warningCooldownMinutes == warningCooldownMinutes &&
      other.warningsDisabledFor.length == warningsDisabledFor.length &&
      other.warningsDisabledFor.containsAll(warningsDisabledFor) &&
      other.fatigueCheckIn == fatigueCheckIn;

  @override
  int get hashCode => Object.hash(
    windowMinutes,
    minimumActiveMinutes,
    stretchedSwitchesPerHour,
    overloadedSwitchesPerHour,
    breakMinutes,
    maxOpenSessions,
    warningsEnabled,
    systemNotifications,
    warningCooldownMinutes,
    Object.hashAllUnordered(warningsDisabledFor),
    fatigueCheckIn,
  );
}
