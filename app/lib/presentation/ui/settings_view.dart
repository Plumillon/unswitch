import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unswitch_core/unswitch_core.dart';

import '../notifiers/agents_notifier.dart';
import '../notifiers/app_tab_notifier.dart';
import '../notifiers/fatigue_notifier.dart';
import '../notifiers/settings_notifier.dart';
import 'agents_section.dart';
import 'fatigue_dialog.dart';
import 'fitted_page.dart';
import 'palette.dart';

enum _Page { main, agents, advanced, why }

/// A few switches up front; the agents, the limits and the studies behind
/// them one step further.
class SettingsView extends ConsumerStatefulWidget {
  const SettingsView({super.key});

  @override
  ConsumerState<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends ConsumerState<SettingsView> {
  _Page _page = _Page.main;
  String? _message;

  void _go(_Page page) => setState(() {
    _page = page;
    _message = null;
  });

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(settingsNotifierProvider);
    final load = state.load;
    if (load == null) return const Center(child: CircularProgressIndicator());
    return switch (_page) {
      _Page.main => _main(load),
      _Page.agents => _agents(load),
      _Page.advanced => _AdvancedPage(
        settings: load,
        onBack: () => _go(_Page.main),
        onWhy: () => _go(_Page.why),
      ),
      _Page.why => _WhyPage(onBack: () => _go(_Page.advanced)),
    };
  }

  Future<void> _save(LoadSettingsEntity settings) =>
      ref.read(settingsNotifierProvider.notifier).saveLoadSettings(settings);

  Widget _main(LoadSettingsEntity load) {
    final palette = UnswitchPalette.of(context);
    final state = ref.watch(settingsNotifierProvider);
    final notifier = ref.read(settingsNotifierProvider.notifier);
    final connected = ref
        .watch(agentsNotifierProvider)
        .connections
        .where((c) => c.connected)
        .length;
    return _Scroll(
      children: [
        SectionTitle('Warnings', first: true),
        SettingsCard(
          children: [
            SwitchRow(
              key: const ValueKey('warnings'),
              label: 'Warn me when overloaded',
              note: 'In my agent’s chat, at my next prompt',
              value: load.warningsEnabled,
              onChanged: (on) => _save(load.copyWith(warningsEnabled: on)),
            ),
            SwitchRow(
              key: const ValueKey('notifications'),
              label: 'Also as a Mac notification',
              value: load.systemNotifications,
              onChanged: load.warningsEnabled
                  ? (on) => _save(load.copyWith(systemNotifications: on))
                  : null,
            ),
            ActionRow(
              key: const ValueKey('test-warning'),
              label: 'Send a test warning to my next prompt',
              onTap: () async {
                final armed = await notifier.armTestWarning();
                setState(() {
                  _message = armed
                      ? 'Test ready for 10 minutes: every session where you '
                            'send a prompt shows it once.'
                      : 'The test could not be prepared.';
                });
              },
              last: true,
            ),
          ],
        ),
        if (_message != null) _Note(_message!),
        const SectionTitle('Agents'),
        SettingsCard(
          children: [
            LinkRow(
              key: const ValueKey('settings-agents'),
              label: 'Claude Code, Codex, Cursor',
              note: '$connected connected',
              onTap: () => _go(_Page.agents),
              last: true,
            ),
          ],
        ),
        const SectionTitle('Fatigue'),
        SettingsCard(
          children: [
            SwitchRow(
              key: const ValueKey('fatigue-check-in'),
              label: 'Ask how tired I feel',
              note: 'Once a day, from 17:00. Only on this Mac.',
              value: load.fatigueCheckIn,
              onChanged: (on) => _save(load.copyWith(fatigueCheckIn: on)),
            ),
            ActionRow(
              key: const ValueKey('record-fatigue'),
              label: 'Record fatigue for a day…',
              onTap: () {
                ref.read(fatigueNotifierProvider.notifier).load();
                FatigueDialog.show(context);
              },
              last: true,
            ),
          ],
        ),
        const SectionTitle('General'),
        SettingsCard(
          children: [
            if (state.launchAtLogin != null)
              SwitchRow(
                key: const ValueKey('open-at-login'),
                label: 'Open at login',
                value: state.launchAtLogin!,
                onChanged: (_) => notifier.toggleLaunchAtLogin(),
              ),
            LinkRow(
              key: const ValueKey('settings-advanced'),
              label: 'Advanced',
              note: 'Limits, time window',
              onTap: () => _go(_Page.advanced),
              last: true,
            ),
          ],
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            key: const ValueKey('settings-feedback'),
            onPressed: () =>
                ref.read(appTabNotifierProvider.notifier).show(AppTab.feedback),
            child: Text(
              'Send feedback…',
              style: unswitchText(14, weight: 600, color: palette.ink),
            ),
          ),
        ),
      ],
    );
  }

  Widget _agents(LoadSettingsEntity load) {
    final state = ref.watch(settingsNotifierProvider);
    return _Scroll(
      children: [
        BackLink(label: 'Settings', onTap: () => _go(_Page.main)),
        const AgentsSection(),
        if (state.warningAgents.isNotEmpty) ...[
          const SectionTitle('Warn in each chat'),
          SettingsCard(
            children: [
              for (final (i, MapEntry(key: agent, value: canWarn))
                  in state.warningAgents.entries.indexed)
                SwitchRow(
                  label: agent,
                  note: canWarn
                      ? null
                      : 'No message in its chat: notification only',
                  value: !load.warningsDisabledFor.contains(agent),
                  onChanged: !load.warningsEnabled
                      ? null
                      : (on) {
                          final disabled = {...load.warningsDisabledFor};
                          on ? disabled.remove(agent) : disabled.add(agent);
                          _save(load.copyWith(warningsDisabledFor: disabled));
                        },
                  last: i == state.warningAgents.length - 1,
                ),
            ],
          ),
        ],
      ],
    );
  }
}

/// The limits, each with what changing it does. Saved together.
class _AdvancedPage extends ConsumerStatefulWidget {
  final LoadSettingsEntity settings;
  final VoidCallback onBack;
  final VoidCallback onWhy;

  const _AdvancedPage({
    required this.settings,
    required this.onBack,
    required this.onWhy,
  });

  @override
  ConsumerState<_AdvancedPage> createState() => _AdvancedPageState();
}

class _Field {
  final String label;
  final String unit;
  final String guide;
  final int Function(LoadSettingsEntity) read;
  final LoadSettingsEntity Function(LoadSettingsEntity, int) write;

  const _Field(this.label, this.unit, this.guide, this.read, this.write);
}

final _limits = <_Field>[
  _Field(
    'Busy above',
    'switches an hour',
    'Each switch costs time to get back in.',
    (s) => s.stretchedSwitchesPerHour,
    (s, v) => s.copyWith(stretchedSwitchesPerHour: v),
  ),
  _Field(
    'Overloaded from',
    'switches an hour',
    'This often, you hardly settle in at all.',
    (s) => s.overloadedSwitchesPerHour,
    (s, v) => s.copyWith(overloadedSwitchesPerHour: v),
  ),
  _Field(
    'A break is at least',
    'minutes',
    'Without a prompt from you.',
    (s) => s.breakMinutes,
    (s, v) => s.copyWith(breakMinutes: v),
  ),
  _Field(
    'Busy above',
    'sessions open',
    'More than you can keep in mind.',
    (s) => s.maxOpenSessions,
    (s, v) => s.copyWith(maxOpenSessions: v),
  ),
];

final _time = <_Field>[
  _Field(
    'Look at the last',
    'minutes',
    'Every figure covers this time.',
    (s) => s.windowMinutes,
    (s, v) => s.copyWith(windowMinutes: v),
  ),
  _Field(
    'Stay quiet for the first',
    'minutes',
    'Of work, before saying anything.',
    (s) => s.minimumActiveMinutes,
    (s, v) => s.copyWith(minimumActiveMinutes: v),
  ),
  _Field(
    'Warn at most every',
    'minutes',
    'Only when overloaded.',
    (s) => s.warningCooldownMinutes,
    (s, v) => s.copyWith(warningCooldownMinutes: v),
  ),
];

class _AdvancedPageState extends ConsumerState<_AdvancedPage> {
  final _fields = [..._limits, ..._time];
  late final List<TextEditingController> _controllers = [
    for (final _ in _fields) TextEditingController(),
  ];
  String? _message;

  @override
  void initState() {
    super.initState();
    _fill(widget.settings);
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _fill(LoadSettingsEntity settings) {
    for (var i = 0; i < _fields.length; i++) {
      _controllers[i].text = '${_fields[i].read(settings)}';
    }
  }

  Future<void> _save() async {
    LoadSettingsEntity? settings = widget.settings;
    for (var i = 0; i < _fields.length; i++) {
      final value = int.tryParse(_controllers[i].text);
      settings = value == null ? null : _fields[i].write(settings!, value);
      if (settings == null) break;
    }
    final saved =
        settings != null &&
        await ref
            .read(settingsNotifierProvider.notifier)
            .saveLoadSettings(settings);
    setState(() {
      _message = saved
          ? 'Saved. It applies right away, in the menu bar and in your chats.'
          : 'Not saved: every number must be above 0, overloaded above busy, '
                'the break and the quiet start within the time looked at.';
    });
  }

  Widget _row(int i, {required bool last}) {
    final palette = UnswitchPalette.of(context);
    final field = _fields[i];
    return Container(
      constraints: const BoxConstraints(minHeight: 60),
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: last
            ? null
            : Border(bottom: BorderSide(color: palette.gridline)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(field.label, style: unswitchText(15, color: palette.ink)),
                Text(
                  field.guide,
                  style: unswitchText(12, color: palette.secondaryInk),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 56,
            child: TextField(
              key: ValueKey('rule-$i'),
              controller: _controllers[i],
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              textAlign: TextAlign.end,
              style: unswitchText(15, weight: 600, color: palette.ink),
              decoration: InputDecoration(
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 9,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 104,
            child: Text(
              field.unit,
              style: unswitchText(13, color: palette.secondaryInk),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = UnswitchPalette.of(context);
    final limits = _limits.length;
    return _Scroll(
      children: [
        BackLink(label: 'Settings', onTap: widget.onBack),
        Text(
          'Change these only if the level often feels wrong. Lower a number '
          'to hear sooner, raise it to hear later.',
          style: unswitchText(14, height: 1.5, color: palette.ink),
        ),
        const SectionTitle('Busy and overloaded'),
        SettingsCard(
          children: [
            for (var i = 0; i < limits; i++) _row(i, last: i == limits - 1),
          ],
        ),
        const SectionTitle('Time'),
        SettingsCard(
          children: [
            for (var i = limits; i < _fields.length; i++)
              _row(i, last: i == _fields.length - 1),
          ],
        ),
        const SizedBox(height: 12),
        SettingsCard(
          children: [
            LinkRow(
              key: const ValueKey('settings-why'),
              label: 'Why these numbers',
              onTap: widget.onWhy,
              last: true,
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            OutlinedButton(
              key: const ValueKey('restore-defaults'),
              onPressed: () => setState(() {
                _fill(LoadSettingsEntity.studyDefaults);
                _message = 'Defaults restored: Save to apply them.';
              }),
              child: const Text('Restore defaults'),
            ),
            const Spacer(),
            FilledButton(onPressed: _save, child: const Text('Save')),
          ],
        ),
        if (_message != null) _Note(_message!),
      ],
    );
  }
}

/// The studies behind the defaults, for whoever wants them. Each sentence
/// was checked against its source (2026-11-06).
class _WhyPage extends StatelessWidget {
  final VoidCallback onBack;

  const _WhyPage({required this.onBack});

  static const _entries = [
    (
      'Switches',
      'Getting back into a task is slow. After answering an email or chat '
          'alert, people took 11 to 17 minutes on average to get back to '
          'where they were.',
      'Iqbal and Horvitz, CHI 2007',
    ),
    (
      'Overloaded',
      'After only 20 minutes of work interrupted every 2 minutes, people '
          'worked faster but reported more stress, frustration and workload.',
      'Mark, Gudith and Klocke, CHI 2008',
    ),
    (
      'Breaks',
      'Take short breaks often rather than long ones rarely: for example 5 '
          'to 10 minutes every hour.',
      'UK Health and Safety Executive, screen work guidance',
    ),
    (
      'Sessions',
      'Short-term memory holds about 4 things at once (3 to 5).',
      'Cowan, 2001',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final palette = UnswitchPalette.of(context);
    return _Scroll(
      children: [
        BackLink(label: 'Advanced', onTap: onBack),
        Text(
          'Why these numbers',
          style: unswitchText(22, weight: 800, color: palette.ink),
        ),
        const SizedBox(height: 4),
        Text(
          'Starting points, not proven limits. Studies give the direction, '
          'you set the line.',
          style: unswitchText(14, height: 1.5, color: palette.secondaryInk),
        ),
        const SizedBox(height: 12),
        SettingsCard(
          children: [
            for (final (i, (title, body, source)) in _entries.indexed)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  border: i == _entries.length - 1
                      ? null
                      : Border(bottom: BorderSide(color: palette.gridline)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: unswitchText(15, weight: 600, color: palette.ink),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      body,
                      style: unswitchText(14, height: 1.5, color: palette.ink),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      source,
                      style: unswitchText(12, color: palette.secondaryInk),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

// Building blocks shared by the settings, feedback and walkthrough pages.

class _Scroll extends StatelessWidget {
  final List<Widget> children;

  const _Scroll({required this.children});

  @override
  Widget build(BuildContext context) => FittedPage(
    padding: const EdgeInsets.fromLTRB(36, 20, 36, 28),
    children: children,
  );
}

class _Note extends StatelessWidget {
  final String text;

  const _Note(this.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 10, 4, 0),
    child: Text(
      text,
      style: unswitchText(13, color: UnswitchPalette.of(context).secondaryInk),
    ),
  );
}

class SectionTitle extends StatelessWidget {
  final String text;
  final bool first;

  const SectionTitle(this.text, {super.key, this.first = false});

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(4, first ? 0 : 20, 4, 8),
    child: Text(
      text.toUpperCase(),
      style: unswitchText(
        12,
        weight: 600,
        letterSpacing: 0.4,
        color: UnswitchPalette.of(context).secondaryInk,
      ),
    ),
  );
}

class SettingsCard extends StatelessWidget {
  final List<Widget> children;

  const SettingsCard({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    final palette = UnswitchPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.gridline),
      ),
      child: Column(children: children),
    );
  }
}

/// A whole-row switch: the label is part of the control.
class SwitchRow extends StatelessWidget {
  final String label;
  final String? note;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final bool last;

  const SwitchRow({
    super.key,
    required this.label,
    this.note,
    required this.value,
    required this.onChanged,
    this.last = false,
  });

  @override
  Widget build(BuildContext context) {
    final palette = UnswitchPalette.of(context);
    final enabled = onChanged != null;
    return MergeSemantics(
      child: InkWell(
        onTap: enabled ? () => onChanged!(!value) : null,
        child: Container(
          constraints: BoxConstraints(minHeight: note == null ? 50 : 60),
          decoration: BoxDecoration(
            border: last
                ? null
                : Border(bottom: BorderSide(color: palette.gridline)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: unswitchText(
                        15,
                        color: enabled ? palette.ink : palette.secondaryInk,
                      ),
                    ),
                    if (note != null)
                      Text(
                        note!,
                        style: unswitchText(13, color: palette.secondaryInk),
                      ),
                  ],
                ),
              ),
              Switch(value: value, onChanged: onChanged),
            ],
          ),
        ),
      ),
    );
  }
}

/// A row that leads to another page.
class LinkRow extends StatelessWidget {
  final String label;
  final String? note;
  final VoidCallback onTap;
  final bool last;

  const LinkRow({
    super.key,
    required this.label,
    this.note,
    required this.onTap,
    this.last = false,
  });

  @override
  Widget build(BuildContext context) {
    final palette = UnswitchPalette.of(context);
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        decoration: BoxDecoration(
          border: last
              ? null
              : Border(bottom: BorderSide(color: palette.gridline)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(label, style: unswitchText(15, color: palette.ink)),
            ),
            if (note != null)
              Text(note!, style: unswitchText(13, color: palette.secondaryInk)),
            const SizedBox(width: 6),
            Icon(Icons.chevron_right, size: 18, color: palette.secondaryInk),
          ],
        ),
      ),
    );
  }
}

/// A row that does something at once.
class ActionRow extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool last;

  const ActionRow({
    super.key,
    required this.label,
    required this.onTap,
    this.last = false,
  });

  @override
  Widget build(BuildContext context) {
    final palette = UnswitchPalette.of(context);
    return InkWell(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 48),
        alignment: Alignment.centerLeft,
        decoration: BoxDecoration(
          border: last
              ? null
              : Border(bottom: BorderSide(color: palette.gridline)),
        ),
        child: Text(
          label,
          style: unswitchText(15, weight: 600, color: palette.accent),
        ),
      ),
    );
  }
}

class BackLink extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const BackLink({super.key, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final palette = UnswitchPalette.of(context);
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: TextButton.icon(
          key: ValueKey('back-$label'),
          onPressed: onTap,
          style: TextButton.styleFrom(padding: EdgeInsets.zero),
          icon: Icon(Icons.chevron_left, size: 18, color: palette.secondaryInk),
          label: Text(
            label,
            style: unswitchText(13, color: palette.secondaryInk),
          ),
        ),
      ),
    );
  }
}
