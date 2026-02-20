import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

enum PrivacyField {
  completionStreaks('Completion Streaks', true),
  weeklySummaries('Weekly Summaries', true),
  dailyJournal('Daily Journal Entries', false),
  missedHabits('Missed Habit Notifications', true);

  const PrivacyField(this.label, this.defaultValue);
  final String label;
  final bool defaultValue;
}

class PrivacySettings {
  final Map<PrivacyField, bool> settings;
  final String kidId;

  const PrivacySettings({
    required this.kidId,
    required this.settings,
  });

  factory PrivacySettings.defaultSettings(String kidId) {
    return PrivacySettings(
      kidId: kidId,
      settings: {
        for (final field in PrivacyField.values) field: field.defaultValue,
      },
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'kidId': kidId,
      'settings': {
        for (final field in PrivacyField.values) field.name: settings[field],
      },
      'updatedAt': Timestamp.now(),
    };
  }

  factory PrivacySettings.fromMap(Map<String, dynamic> map, String kidId) {
    final settingsMap = <PrivacyField, bool>{};
    final settingsData = map['settings'] as Map<String, dynamic>? ?? {};
    for (final field in PrivacyField.values) {
      settingsMap[field] = settingsData[field.name] ?? field.defaultValue;
    }
    return PrivacySettings(
      kidId: kidId,
      settings: settingsMap,
    );
  }
}

class PrivacySettingsNotifier extends StateNotifier<AsyncValue<PrivacySettings>> {
  final String kidId;
  final FirebaseFirestore _firestore;

  PrivacySettingsNotifier(this.kidId, this._firestore) : super(const AsyncValue.loading()) {
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      final doc = await _firestore.collection('privacySettings').doc(kidId).get();
      final settings = doc.exists
          ? PrivacySettings.fromMap(doc.data()!, kidId)
          : PrivacySettings.defaultSettings(kidId);
      state = AsyncValue.data(settings);
    } catch (e) {
      state = AsyncValue.error(e, StackTrace.current);
    }
  }

  Future<void> updateSetting(PrivacyField field, bool value) async {
    final current = state.value;
    if (current == null) return;

    final updated = PrivacySettings(
      kidId: current.kidId,
      settings: {...current.settings, field: value},
    );

    state = AsyncValue.data(updated);

    try {
      await _firestore.collection('privacySettings').doc(kidId).set(updated.toMap());
    } catch (e) {
      // Revert on error
      state = AsyncValue.data(current);
    }
  }
}

final privacySettingsProvider = StateNotifierProvider.family<PrivacySettingsNotifier, AsyncValue<PrivacySettings>, String>(
  (ref, kidId) {
    return PrivacySettingsNotifier(kidId, FirebaseFirestore.instance);
  },
);

class PrivacySettingsScreen extends ConsumerWidget {
  const PrivacySettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeKidId = ref.watch(activeKidIdProvider);
    if (activeKidId == null) {
      return const Scaffold(
        body: Center(child: Text('No active kid selected.')),
      );
    }

    final privacyAsync = ref.watch(privacySettingsProvider(activeKidId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Privacy Settings'),
      ),
      body: privacyAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
        data: (privacy) => Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Privacy Controls',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                'These settings let you control what information is shared with parents. You can change these at any time.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.grey.shade600,
                ),
              ),
              const SizedBox(height: 24),
              ...PrivacyField.values.map((field) => _PrivacyToggle(
                field: field,
                value: privacy.settings[field] ?? field.defaultValue,
                onChanged: (value) {
                  ref.read(privacySettingsProvider(activeKidId).notifier).updateSetting(field, value);
                },
              )),
            ],
          ),
        ),
      ),
    );
  }
}

class _PrivacyToggle extends StatelessWidget {
  final PrivacyField field;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _PrivacyToggle({
    required this.field,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  field.label,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _getDescription(field),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  String _getDescription(PrivacyField field) {
    switch (field) {
      case PrivacyField.completionStreaks:
        return 'Share your habit streaks and progress milestones';
      case PrivacyField.weeklySummaries:
        return 'Share weekly completion summaries and trends';
      case PrivacyField.dailyJournal:
        return 'Share daily journal entries and reflections';
      case PrivacyField.missedHabits:
        return 'Send notifications if you miss habits for 2 days';
    }
  }
}

// Import activeKidIdProvider (assuming it's defined elsewhere)
// This would typically be in your tracked_user_provider.dart
final activeKidIdProvider = StateProvider<String?>((ref) => null);
