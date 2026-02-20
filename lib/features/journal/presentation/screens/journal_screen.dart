import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

enum Mood {
  happy('😊', 'Happy'),
  calm('😌', 'Calm'),
  focused('🎯', 'Focused'),
  tired('😴', 'Tired'),
  frustrated('😤', 'Frustrated'),
  sad('😢', 'Sad');

  const Mood(this.emoji, this.label);
  final String emoji;
  final String label;
}

class JournalEntry {
  final String id;
  final String userId;
  final DateTime date;
  final Mood? mood;
  final String? text;
  final String? voiceNoteUrl;
  final bool sharedWithParent;
  final DateTime createdAt;

  const JournalEntry({
    required this.id,
    required this.userId,
    required this.date,
    this.mood,
    this.text,
    this.voiceNoteUrl,
    required this.sharedWithParent,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'date': Timestamp.fromDate(date),
      'mood': mood?.name,
      'text': text,
      'voiceNoteUrl': voiceNoteUrl,
      'sharedWithParent': sharedWithParent,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory JournalEntry.fromMap(Map<String, dynamic> map) {
    return JournalEntry(
      id: map['id'] as String,
      userId: map['userId'] as String,
      date: (map['date'] as Timestamp).toDate(),
      mood: map['mood'] != null ? Mood.values.firstWhere((m) => m.name == map['mood']) : null,
      text: map['text'] as String?,
      voiceNoteUrl: map['voiceNoteUrl'] as String?,
      sharedWithParent: map['sharedWithParent'] as bool? ?? false,
      createdAt: (map['createdAt'] as Timestamp).toDate(),
    );
  }
}

class JournalNotifier extends StateNotifier<AsyncValue<List<JournalEntry>>> {
  final String userId;
  final FirebaseFirestore _firestore;

  JournalNotifier(this.userId, this._firestore) : super(const AsyncValue.loading()) {
    _loadEntries();
  }

  Future<void> _loadEntries() async {
    try {
      final snapshot = await _firestore
          .collection('journals')
          .where('userId', isEqualTo: userId)
          .orderBy('date', descending: true)
          .limit(30)
          .get();

      final entries = snapshot.docs
          .map((doc) => JournalEntry.fromMap(doc.data()))
          .toList();

      state = AsyncValue.data(entries);
    } catch (e) {
      state = AsyncValue.error(e, StackTrace.current);
    }
  }

  Future<void> addEntry({
    required Mood mood,
    String? text,
    String? voiceNoteUrl,
    bool shareWithParent = false,
  }) async {
    try {
      final entry = JournalEntry(
        id: _firestore.collection('journals').doc().id,
        userId: userId,
        date: DateTime.now(),
        mood: mood,
        text: text,
        voiceNoteUrl: voiceNoteUrl,
        sharedWithParent: shareWithParent,
        createdAt: DateTime.now(),
      );

      await _firestore.collection('journals').doc(entry.id).set(entry.toMap());

      final current = state.value ?? [];
      state = AsyncValue.data([entry, ...current]);
    } catch (e) {
      // Handle error
    }
  }

  Future<void> toggleShareWithParent(String entryId, bool share) async {
    try {
      await _firestore.collection('journals').doc(entryId).update({
        'sharedWithParent': share,
      });

      final current = state.value ?? [];
      final updated = current.map((entry) {
        if (entry.id == entryId) {
          return JournalEntry(
            id: entry.id,
            userId: entry.userId,
            date: entry.date,
            mood: entry.mood,
            text: entry.text,
            voiceNoteUrl: entry.voiceNoteUrl,
            sharedWithParent: share,
            createdAt: entry.createdAt,
          );
        }
        return entry;
      }).toList();

      state = AsyncValue.data(updated);
    } catch (e) {
      // Handle error
    }
  }
}

final journalProvider = StateNotifierProvider.family<JournalNotifier, AsyncValue<List<JournalEntry>>, String>(
  (ref, userId) {
    return JournalNotifier(userId, FirebaseFirestore.instance);
  },
);

class JournalScreen extends ConsumerStatefulWidget {
  const JournalScreen({super.key});

  @override
  ConsumerState<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends ConsumerState<JournalScreen> {
  Mood? _selectedMood;
  final _textController = TextEditingController();

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = FirebaseAuth.instance.currentUser;
    if (auth == null) return const Scaffold(body: Center(child: Text('Not authenticated')));

    final journalAsync = ref.watch(journalProvider(auth.uid));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daily Journal'),
      ),
      body: Column(
        children: [
          // Mood selector
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'How are you feeling?',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: Mood.values.map((mood) => _MoodButton(
                    mood: mood,
                    isSelected: _selectedMood == mood,
                    onTap: () => setState(() => _selectedMood = mood),
                  )).toList(),
                ),
              ],
            ),
          ),

          // Text input
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _textController,
              decoration: const InputDecoration(
                labelText: 'What\'s on your mind?',
                hintText: 'Share your thoughts...',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
          ),

          const SizedBox(height: 16),

          // Save button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _selectedMood != null ? _saveEntry : null,
                child: const Text('Save Entry'),
              ),
            ),
          ),

          const Divider(height: 32),

          // Previous entries
          Expanded(
            child: journalAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, stack) => Center(child: Text('Error: $err')),
              data: (entries) => entries.isEmpty
                  ? const Center(child: Text('No entries yet. Start journaling!'))
                  : ListView.builder(
                      itemCount: entries.length,
                      itemBuilder: (context, index) {
                        final entry = entries[index];
                        return _JournalEntryTile(entry: entry);
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _saveEntry() async {
    if (_selectedMood == null) return;

    final auth = FirebaseAuth.instance.currentUser;
    if (auth == null) return;

    await ref.read(journalProvider(auth.uid).notifier).addEntry(
          mood: _selectedMood!,
          text: _textController.text.trim().isEmpty ? null : _textController.text.trim(),
        );

    setState(() {
      _selectedMood = null;
      _textController.clear();
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Journal entry saved!')),
    );
  }
}

class _MoodButton extends StatelessWidget {
  final Mood mood;
  final bool isSelected;
  final VoidCallback onTap;

  const _MoodButton({
    required this.mood,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected ? Colors.blue.shade100 : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? Colors.blue : Colors.grey.shade300,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Text(
              mood.emoji,
              style: const TextStyle(fontSize: 32),
            ),
            const SizedBox(height: 4),
            Text(
              mood.label,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _JournalEntryTile extends StatelessWidget {
  final JournalEntry entry;

  const _JournalEntryTile({required this.entry});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        leading: CircleAvatar(
          child: Text(entry.mood?.emoji ?? '📝'),
        ),
        title: Text(entry.mood?.label ?? 'No mood'),
        subtitle: Text(
          entry.text ?? 'No notes',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (entry.sharedWithParent)
              const Icon(Icons.visibility, size: 16, color: Colors.green),
            IconButton(
              icon: Icon(
                entry.sharedWithParent ? Icons.visibility_off : Icons.visibility,
                size: 16,
              ),
              onPressed: () {
                // Toggle share with parent
              },
            ),
          ],
        ),
      ),
    );
  }
}
