import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../../shared/providers/tracked_user_provider.dart';
import '../../../seed/firestore_seed_service.dart';

class FamilyManagementScreen extends ConsumerWidget {
  const FamilyManagementScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;
    if (user == null) return const SizedBox.shrink();

    final familyDoc = FirebaseFirestore.instance.collection('families').doc(user.familyId ?? '');
    final kidsStream = familyDoc.snapshots().map((snap) {
      if (!snap.exists) return <String>[];
      final data = snap.data() as Map<String, dynamic>;
      return List<String>.from(data['kidIds'] ?? []);
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('Family'),
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.black87,
      ),
      body: StreamBuilder<List<String>>(
        stream: kidsStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final kidIds = snapshot.data ?? [];
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your Kids',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: Colors.black87,
                      ),
                ),
                const SizedBox(height: 16),
                if (kidIds.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(32),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Column(
                      children: [
                        Icon(Icons.child_care_rounded, size: 48, color: Colors.grey.shade400),
                        const SizedBox(height: 12),
                        Text(
                          'No kids yet',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Colors.grey.shade600),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Add your first child to get started',
                          style: TextStyle(color: Colors.grey.shade500),
                        ),
                      ],
                    ),
                  )
                else
                  ...kidIds.map((kidId) => KidTile(kidId: kidId)),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => _showAddKidDialog(context, ref),
                    icon: const Icon(Icons.person_add_rounded),
                    label: const Text('Add Kid'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _createFamilyAndSeed(BuildContext context, WidgetRef ref, user) async {
    try {
      final family = await ref.read(authProvider.notifier).createFamily('Demo Family');
      if (family != null) {
        await FirestoreSeedService().seedForParent(parent: user);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Family created and demo data seeded.')),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed: $e')),
        );
      }
    }
  }

  void _showAddKidDialog(BuildContext context, WidgetRef ref) {
    final nameController = TextEditingController();
    final ageController = TextEditingController();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Add Kid'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ageController,
              decoration: const InputDecoration(labelText: 'Age'),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final name = nameController.text.trim();
              final age = int.tryParse(ageController.text);
              if (name.isNotEmpty && age != null) {
                await _addKidToFamily(context, ref, name, age);
                if (context.mounted) {
                  Navigator.of(dialogContext).pop();
                }
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  Future<void> _addKidToFamily(BuildContext context, WidgetRef ref, String name, int age) async {
    try {
      final user = ref.read(authProvider).user;
      if (user?.familyId == null) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No family found.')),
          );
        }
        return;
      }

      final kidId = FirebaseFirestore.instance.collection('users').doc().id;
      await FirebaseFirestore.instance.collection('users').doc(kidId).set({
        'id': kidId,
        'name': name,
        'age': age,
        'role': 'kid',
        'familyId': user!.familyId,
        'createdAt': Timestamp.now(),
      });

      await FirebaseFirestore.instance.collection('families').doc(user.familyId).update({
        'kidIds': FieldValue.arrayUnion([kidId]),
      });

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Kid added.')));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to add kid: $e')),
        );
      }
    }
  }
}

class KidTile extends ConsumerWidget {
  final String kidId;
  const KidTile({super.key, required this.kidId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeKidId = ref.watch(activeKidIdProvider);
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance.collection('users').doc(kidId).get(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || !snapshot.data!.exists) {
          return const SizedBox.shrink();
        }
        final data = snapshot.data!.data() as Map<String, dynamic>;
        final name = data['name'] as String? ?? 'Unnamed Kid';
        final age = data['age'] as int? ?? 8;

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: activeKidId == kidId ? Colors.blue.shade300 : Colors.grey.shade200),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.shade100,
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: activeKidId == kidId ? Colors.blue.shade200 : Colors.blue.shade100,
                child: Text(
                  name[0].toUpperCase(),
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: activeKidId == kidId ? Colors.blue.shade800 : Colors.blue.shade700,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Age $age',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  ],
                ),
              ),
              if (activeKidId == kidId)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Chip(
                    label: const Text('Active', style: TextStyle(fontSize: 12)),
                    backgroundColor: Colors.blue.shade50,
                    side: BorderSide(color: Colors.blue.shade300),
                  ),
                ),
              PopupMenuButton<String>(
                onSelected: (value) async {
                  if (value == 'activate') {
                    ref.read(activeKidIdProvider.notifier).state = kidId;
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('$name is now active')),
                      );
                    }
                  } else if (value == 'edit') {
                    await _showEditKidDialog(context, ref, kidId, name, age);
                  } else if (value == 'delete') {
                    await _confirmDeleteKid(context, ref, kidId);
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(value: 'activate', child: Text('Set Active')),
                  const PopupMenuItem(value: 'edit', child: Text('Edit')),
                  const PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
                child: Icon(Icons.more_vert, color: Colors.grey.shade400),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showEditKidDialog(BuildContext context, WidgetRef ref, String kidId, String currentName, int currentAge) async {
    final nameController = TextEditingController(text: currentName);
    final ageController = TextEditingController(text: currentAge.toString());

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit Kid'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ageController,
              decoration: const InputDecoration(labelText: 'Age'),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final name = nameController.text.trim();
              final age = int.tryParse(ageController.text);
              if (name.isNotEmpty && age != null) {
                try {
                  await FirebaseFirestore.instance.collection('users').doc(kidId).update({
                    'name': name,
                    'age': age,
                  });
                  if (context.mounted) {
                    Navigator.of(dialogContext).pop();
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Kid updated.')));
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Failed to update kid: $e')),
                    );
                  }
                }
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDeleteKid(BuildContext context, WidgetRef ref, String kidId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Kid'),
        content: const Text('Are you sure? This will also delete all associated habits and completions.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      final user = ref.read(authProvider).user;
      if (user?.familyId == null) return;

      // Remove kid from family
      await FirebaseFirestore.instance.collection('families').doc(user!.familyId).update({
        'kidIds': FieldValue.arrayRemove([kidId]),
      });

      // Delete kid doc and cascading data (habits, completions) via a batch
      final batch = FirebaseFirestore.instance.batch();
      batch.delete(FirebaseFirestore.instance.collection('users').doc(kidId));

      // Delete userHabits for this kid
      final userHabitsSnap = await FirebaseFirestore.instance
          .collection('userHabits')
          .where('userId', isEqualTo: kidId)
          .get();
      for (final doc in userHabitsSnap.docs) {
        batch.delete(doc.reference);
      }

      // Delete completions for this kid
      final userHabitIds = userHabitsSnap.docs.map((d) => d.id).toList();
      if (userHabitIds.isNotEmpty) {
        final completionsSnap = await FirebaseFirestore.instance
            .collection('completions')
            .where('userHabitId', whereIn: userHabitIds)
            .get();
        for (final doc in completionsSnap.docs) {
          batch.delete(doc.reference);
        }
      }

      await batch.commit();

      // If this was the active kid, clear activeKidId
      if (ref.read(activeKidIdProvider) == kidId) {
        ref.read(activeKidIdProvider.notifier).state = null;
      }

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Kid deleted.')));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to delete kid: $e')),
        );
      }
    }
  }
}
