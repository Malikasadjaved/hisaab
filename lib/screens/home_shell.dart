import 'package:flutter/material.dart';

import '../data/hisaab_repository.dart';
import '../l10n/strings.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'committees_screen.dart';
import 'create_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import 'score_screen.dart';

/// Bottom-nav shell from the kit: four tabs with a raised circular action
/// in the middle.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  Profile? _profile;
  String? _error;

  /// Bumped after any write so the visible tab refetches.
  int _revision = 0;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      // Retries because this screen can mount the instant a signUp session
      // lands, a moment before the profile row is readable.
      final p = await HisaabRepository.instance.myProfile(retries: 4);
      if (mounted) setState(() => _profile = p);
    } catch (e) {
      if (mounted) setState(() => _error = t('error_generic'));
    }
  }

  void _refresh() => setState(() => _revision++);

  Future<void> _openCreate() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const CreateScreen()),
    );
    if (created == true) {
      setState(() {
        _index = 1;
        _revision++;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ErrorNote(_error!),
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: () {
                    setState(() => _error = null);
                    _loadProfile();
                  },
                  child: Text(t('retry')),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => HisaabRepository.instance.signOut(),
                  child: Text(t('logout')),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final profile = _profile;
    if (profile == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: AppColors.primary)),
      );
    }

    final tabs = [
      HomeScreen(profile: profile, revision: _revision, onChanged: _refresh),
      CommitteesScreen(
          profile: profile, revision: _revision, onChanged: _refresh),
      ScoreScreen(profile: profile, revision: _revision),
      ProfileScreen(profile: profile, onChanged: _refresh),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: tabs),
      floatingActionButton: FloatingActionButton(
        onPressed: _openCreate,
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.white,
        elevation: 3,
        shape: const CircleBorder(),
        child: const Icon(Icons.add, size: 28),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomAppBar(
        color: AppColors.white,
        elevation: 0,
        height: 64,
        padding: EdgeInsets.zero,
        shape: const CircularNotchedRectangle(),
        notchMargin: 7,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _navItem(0, Icons.home_rounded, t('nav_home')),
            _navItem(1, Icons.groups_rounded, t('nav_committees')),
            const SizedBox(width: 52), // notch
            _navItem(2, Icons.verified_rounded, t('nav_score')),
            _navItem(3, Icons.person_rounded, t('nav_profile')),
          ],
        ),
      ),
    );
  }

  Widget _navItem(int i, IconData icon, String label) {
    final active = _index == i;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _index = i),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                size: 22,
                color: active ? AppColors.primary : AppColors.text),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.mulish(9.5, active ? FontWeight.w700 : FontWeight.w500,
                  color: active ? AppColors.primary : AppColors.text),
            ),
          ],
        ),
      ),
    );
  }
}
