import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../habit/presentation/providers/habit_provider.dart';
import '../../../../shared/providers/tracked_user_provider.dart';

final kidsForFamilyProvider = FutureProvider<List<Map<String, String>>>((ref) async {
  final user = ref.watch(authProvider).user;
  if (user == null) return [];
  if (user.familyId == null) return [];

  final familyDoc = await FirebaseFirestore.instance.collection('families').doc(user.familyId).get();
  if (!familyDoc.exists) return [];

  final data = familyDoc.data() as Map<String, dynamic>;
  final kidIds = List<String>.from(data['kidIds'] ?? []);

  final kids = <Map<String, String>>[];
  for (final kidId in kidIds) {
    final kidDoc = await FirebaseFirestore.instance.collection('users').doc(kidId).get();
    if (kidDoc.exists) {
      final kidData = kidDoc.data() as Map<String, dynamic>;
      kids.add({
        'id': kidId,
        'name': kidData['name'] as String? ?? 'Unnamed',
      });
    }
  }
  return kids;
});

class ParentDashboardScreen extends ConsumerWidget {
  const ParentDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;
    final weeklySummaryAsync = ref.watch(weeklySummaryProvider);
    final activeKidId = ref.watch(activeKidIdProvider);

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Please log in.')),
      );
    }

    final kidsAsync = ref.watch(kidsForFamilyProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFB),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        title: const Text(
          'Dashboard',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1A1A1A),
          ),
        ),
        actions: [
          IconButton(
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Icon(Icons.logout_rounded, size: 20, color: Color(0xFF6B7280)),
            ),
            onPressed: () async {
              await ref.read(authProvider.notifier).signOut();
              if (context.mounted) {
                GoRouter.of(context).go('/auth');
              }
            },
          ),
        ],
      ),
      body: kidsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const Center(child: Text('Failed to load kids.')),
        data: (kids) {
          if (kids.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color: const Color(0xFF4CAF50).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(60),
                    ),
                    child: const Icon(
                      Icons.family_restroom_rounded,
                      size: 60,
                      color: Color(0xFF4CAF50),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'No kids yet',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1A1A1A),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Add your first child to get started',
                    style: TextStyle(
                      fontSize: 16,
                      color: Color(0xFF6B7280),
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: () => GoRouter.of(context).go('/parent/family'),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Add Kid'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4CAF50),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          final selected = activeKidId ?? (kids.isNotEmpty ? kids.first['id'] : null);
          if (activeKidId == null && selected != null) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              ref.read(activeKidIdProvider.notifier).state = selected;
            });
          }

          return LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 900;
              final statsCrossAxisCount = isWide ? 4 : 2;
              final actionsCrossAxisCount = isWide ? 4 : 2;

              return SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                // Kid Selector
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 20,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Active Child',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1A1A1A),
                        ),
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        value: activeKidId,
                        hint: const Text('Select child'),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: const Color(0xFFF8FAFB),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        ),
                        items: kids.map((kid) {
                          return DropdownMenuItem<String>(
                            value: kid['id'],
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 16,
                                  backgroundColor: const Color(0xFF4CAF50).withOpacity(0.1),
                                  child: Text(
                                    (kid['name'] ?? 'K')[0].toUpperCase(),
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF4CAF50),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  kid['name'] ?? 'Kid',
                                  style: const TextStyle(fontWeight: FontWeight.w500),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                        onChanged: (value) {
                          ref.read(activeKidIdProvider.notifier).state = value;
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Stats Cards
                weeklySummaryAsync.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (_, __) => const Center(child: Text('Failed to load summary.')),
                  data: (summary) {
                    final cards = <Widget>[
                      _StatCard(
                        title: 'Active Habits',
                        value: '${summary.totalActiveHabits}',
                        icon: Icons.check_circle_rounded,
                        color: const Color(0xFF10B981),
                      ),
                      _StatCard(
                        title: 'Done Today',
                        value: '${summary.completedToday}',
                        icon: Icons.today_rounded,
                        color: const Color(0xFF3B82F6),
                      ),
                      _StatCard(
                        title: '7-Day Streak',
                        value: '${summary.completionsLast7Days}',
                        icon: Icons.local_fire_department_rounded,
                        color: const Color(0xFFF59E0B),
                      ),
                      _StatCard(
                        title: 'Best Streak',
                        value: '${summary.bestStreak}d',
                        icon: Icons.emoji_events_rounded,
                        color: const Color(0xFF8B5CF6),
                      ),
                    ];

                    return GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: statsCrossAxisCount,
                        mainAxisSpacing: 16,
                        crossAxisSpacing: 16,
                        mainAxisExtent: isWide ? 140 : 150,
                      ),
                      itemCount: cards.length,
                      itemBuilder: (context, index) => cards[index],
                    );
                  },
                ),
                const SizedBox(height: 32),

                // Quick Actions
                const Text(
                  'Quick Actions',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
                const SizedBox(height: 16),
                Builder(
                  builder: (context) {
                    final cards = <Widget>[
                      _ActionCard(
                        title: 'Family',
                        subtitle: 'Manage kids',
                        icon: Icons.family_restroom_rounded,
                        color: const Color(0xFF6366F1),
                        onTap: () => GoRouter.of(context).go('/parent/family'),
                      ),
                      _ActionCard(
                        title: 'Insights',
                        subtitle: 'View progress',
                        icon: Icons.insights_rounded,
                        color: const Color(0xFF10B981),
                        onTap: () => GoRouter.of(context).go('/parent/insights'),
                      ),
                      _ActionCard(
                        title: 'Reminders',
                        subtitle: 'Set schedules',
                        icon: Icons.alarm_rounded,
                        color: const Color(0xFFF59E0B),
                        onTap: () => GoRouter.of(context).go('/parent/reminders'),
                      ),
                      _ActionCard(
                        title: 'Habits',
                        subtitle: 'Choose tasks',
                        icon: Icons.tune_rounded,
                        color: const Color(0xFFEC4899),
                        onTap: () => GoRouter.of(context).go('/habits'),
                      ),
                    ];

                    return GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: actionsCrossAxisCount,
                        mainAxisSpacing: 16,
                        crossAxisSpacing: 16,
                        mainAxisExtent: isWide ? 170 : 180,
                      ),
                      itemCount: cards.length,
                      itemBuilder: (context, index) => cards[index],
                    );
                  },
                ),
              ],
            ),
          );
            },
          );
        },
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({required this.title, required this.value, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 900;
    return Container(
      padding: EdgeInsets.all(isWide ? 16 : 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: color),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1A1A1A),
            ),
          ),
          const SizedBox(height: 4),
          Flexible(
            child: Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF6B7280),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ActionCard({required this.title, required this.subtitle, required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 900;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.all(isWide ? 16 : 20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 20,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, size: 24, color: color),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1A1A1A),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Flexible(
                child: Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF6B7280),
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
