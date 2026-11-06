import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unswitch_core/unswitch_core.dart';

import '../notifiers/fatigue_notifier.dart';
import '../notifiers/settings_notifier.dart';
import 'agents_section.dart';
import 'fatigue_dialog.dart';
import 'palette.dart';

/// The person's rules, each with the study that suggested its default.
class SettingsView extends ConsumerStatefulWidget {
  const SettingsView({super.key});

  @override
  ConsumerState<SettingsView> createState() => _SettingsViewState();
}

class _Field {
  final String label;
  final String unit;
  final String source;
  final int Function(LoadSettingsEntity) read;
  final LoadSettingsEntity Function(LoadSettingsEntity, int) write;

  const _Field(this.label, this.unit, this.source, this.read, this.write);
}

final _fields = <_Field>[
  _Field(
    'Stretched above',
    'switches an hour',
    'Getting back into a task takes 10 to 15 min (Parnin and Rugaber 2011; '
        'Iqbal and Horvitz 2007).',
    (s) => s.stretchedSwitchesPerHour,
    (s, v) => s.copyWith(stretchedSwitchesPerHour: v),
  ),
  _Field(
    'Overloaded from',
    'switches an hour',
    'An interruption every 2 min raised stress within 20 min (Mark, Gudith, '
        'Klocke, CHI 2008).',
    (s) => s.overloadedSwitchesPerHour,
    (s, v) => s.copyWith(overloadedSwitchesPerHour: v),
  ),
  _Field(
    'A break is a gap of',
    'min',
    '5 to 10 min of break per hour of screen work (UK HSE); micro-breaks '
        'reduce fatigue (Albulescu et al. 2022).',
    (s) => s.breakMinutes,
    (s, v) => s.copyWith(breakMinutes: v),
  ),
  _Field(
    'Stretched above',
    'sessions open',
    'Working memory holds about 4 items (Cowan 2001).',
    (s) => s.maxOpenSessions,
    (s, v) => s.copyWith(maxOpenSessions: v),
  ),
  _Field(
    'Look at the last',
    'min',
    'The window every figure above is measured over.',
    (s) => s.windowMinutes,
    (s, v) => s.copyWith(windowMinutes: v),
  ),
  _Field(
    'Say nothing before',
    'min of activity',
    'Stress rose after 20 min of frequent interruptions (Mark et al. 2008).',
    (s) => s.minimumActiveMinutes,
    (s, v) => s.copyWith(minimumActiveMinutes: v),
  ),
  _Field(
    'Warn at most every',
    'min',
    'Warnings come only when overloaded, as you send a prompt.',
    (s) => s.warningCooldownMinutes,
    (s, v) => s.copyWith(warningCooldownMinutes: v),
  ),
];

class _SettingsViewState extends ConsumerState<SettingsView> {
  final List<TextEditingController> _controllers = [
    for (final _ in _fields) TextEditingController(),
  ];
  LoadSettingsEntity? _draft;
  String? _message;

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _fill(LoadSettingsEntity settings) {
    _draft = settings;
    for (var i = 0; i < _fields.length; i++) {
      _controllers[i].text = '${_fields[i].read(settings)}';
    }
  }

  LoadSettingsEntity? _fromFields() {
    var settings = _draft;
    if (settings == null) return null;
    for (var i = 0; i < _fields.length; i++) {
      final value = int.tryParse(_controllers[i].text);
      if (value == null) return null;
      settings = _fields[i].write(settings!, value);
    }
    return settings;
  }

  Future<void> _save() async {
    final settings = _fromFields();
    final saved =
        settings != null &&
        await ref
            .read(settingsNotifierProvider.notifier)
            .saveLoadSettings(settings);
    setState(() {
      _message = saved
          ? 'Saved. It applies right away, in the menu and in your chats.'
          : 'Not saved: every value must be above 0, overloaded above '
                'stretched, the break and the minimum within the window.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(settingsNotifierProvider);
    final palette = UnswitchPalette.of(context);
    final load = state.load;
    if (load == null) return const Center(child: CircularProgressIndicator());
    if (_draft == null) _fill(load);
    final draft = _draft!;
    final secondary = TextStyle(color: palette.secondaryInk, fontSize: 12);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const AgentsSection(),
        const SizedBox(height: 16),
        const Divider(),
        const SizedBox(height: 8),
        Text(
          'The defaults come from studies, but none of them is a validated '
          'limit: adjust them to how you work.',
          style: secondary,
        ),
        const SizedBox(height: 16),
        for (var i = 0; i < _fields.length; i++) ...[
          Row(
            children: [
              Expanded(child: Text(_fields[i].label)),
              SizedBox(
                width: 64,
                child: TextField(
                  key: ValueKey('rule-$i'),
                  controller: _controllers[i],
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  textAlign: TextAlign.end,
                  decoration: const InputDecoration(isDense: true),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 120,
                child: Text(_fields[i].unit, style: secondary),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 14),
            child: Text(
              _fields[i].source,
              style: TextStyle(color: palette.mutedInk, fontSize: 11),
            ),
          ),
        ],
        const Divider(),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Warn me when overloaded'),
          subtitle: const Text(
            'In the chat where the agent allows it, at your next prompt',
          ),
          value: draft.warningsEnabled,
          onChanged: (on) =>
              setState(() => _draft = draft.copyWith(warningsEnabled: on)),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Also show a macOS notification'),
          subtitle: const Text('So a warning cannot be missed'),
          value: draft.systemNotifications,
          onChanged: draft.warningsEnabled
              ? (on) => setState(
                  () => _draft = draft.copyWith(systemNotifications: on),
                )
              : null,
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            key: const ValueKey('test-warning'),
            onPressed: () async {
              final armed = await ref
                  .read(settingsNotifierProvider.notifier)
                  .armTestWarning();
              setState(() {
                _message = armed
                    ? 'Test ready for 10 min: every session where you send a '
                          'prompt shows it once.'
                    : 'The test could not be prepared.';
              });
            },
            child: const Text('Send a test warning to my next prompt'),
          ),
        ),
        SwitchListTile(
          key: const ValueKey('fatigue-check-in'),
          contentPadding: EdgeInsets.zero,
          title: const Text('Ask how tired I feel'),
          subtitle: const Text('Once a day, from 17:00. Only on this Mac.'),
          value: draft.fatigueCheckIn,
          onChanged: (on) =>
              setState(() => _draft = draft.copyWith(fatigueCheckIn: on)),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            key: const ValueKey('record-fatigue'),
            onPressed: () {
              ref.read(fatigueNotifierProvider.notifier).load();
              FatigueDialog.show(context);
            },
            child: const Text('Record fatigue, today or a past day…'),
          ),
        ),
        for (final MapEntry(key: agent, value: canWarn)
            in state.warningAgents.entries)
          CheckboxListTile(
            contentPadding: const EdgeInsets.only(left: 16),
            dense: true,
            title: Text(agent),
            subtitle: canWarn
                ? null
                : const Text('No message in its chat: notification only'),
            value: !draft.warningsDisabledFor.contains(agent),
            onChanged: !draft.warningsEnabled
                ? null
                : (on) => setState(() {
                    final disabled = {...draft.warningsDisabledFor};
                    on == true ? disabled.remove(agent) : disabled.add(agent);
                    _draft = draft.copyWith(warningsDisabledFor: disabled);
                  }),
          ),
        const SizedBox(height: 16),
        Row(
          children: [
            FilledButton(onPressed: _save, child: const Text('Save')),
            const SizedBox(width: 12),
            TextButton(
              onPressed: () => setState(() {
                _fill(LoadSettingsEntity.studyDefaults);
                _message = 'Study defaults restored: Save to apply them.';
              }),
              child: const Text('Restore study defaults'),
            ),
          ],
        ),
        if (_message != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(_message!, style: secondary),
          ),
      ],
    );
  }
}
