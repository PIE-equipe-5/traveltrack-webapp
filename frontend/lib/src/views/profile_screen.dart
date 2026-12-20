import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:traveltrack/src/constants/app_colors.dart';
import 'package:traveltrack/src/constants/app_strings.dart';
import 'package:traveltrack/src/models/finished_quest.dart';
import 'package:traveltrack/src/models/quest.dart';
import 'package:traveltrack/src/navigation/app_router.dart';
import 'package:traveltrack/src/viewmodels/analytics_consent_viewmodel.dart';
import 'package:traveltrack/src/viewmodels/auth_viewmodel.dart';
import 'package:traveltrack/src/viewmodels/quest_history_viewmodel.dart';
import 'package:traveltrack/src/widgets/analytics_consent_tile.dart';
import 'package:traveltrack/src/widgets/quest_image.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, this.auth, this.questHistory});

  final AuthViewModel? auth;

  /// Quêtes réussies ; le singleton de l'app par défaut.
  final QuestHistoryViewModel? questHistory;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  static const _tabContentHeight = 320.0;

  late final TabController _tabController;
  late final Stream<User?> _userChanges;
  late final AuthViewModel _auth;
  late final QuestHistoryViewModel _questHistory;
  bool _isSigningOut = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _auth = widget.auth ?? authViewModel;
    _questHistory = widget.questHistory ?? questHistoryViewModel;
    // Rafraîchit à l'ouverture du profil (une quête a pu être réussie ailleurs).
    if (_questHistory.hasLoaded) unawaited(_questHistory.refresh());
    _userChanges = _auth.authStateChanges.map((state) => state.session?.user);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _signOut() async {
    setState(() => _isSigningOut = true);
    try {
      await _auth.signOut();
    } catch (error, stackTrace) {
      debugPrint('Impossible de se déconnecter : $error\n$stackTrace');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Impossible de se déconnecter. Réessaie.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSigningOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Se déconnecter',
            onPressed: _isSigningOut ? null : _signOut,
          ),
        ],
      ),
      body: StreamBuilder<User?>(
        stream: _userChanges,
        initialData: _auth.currentUser,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Impossible de charger le profil du compte.'),
            );
          }
          final user = snapshot.data;
          if (user == null) {
            return const Center(child: Text('Aucun compte connecté.'));
          }

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: _ProfileHeader(user: user)),
              SliverToBoxAdapter(
                child: ListenableBuilder(
                  listenable: _questHistory,
                  builder: (context, _) =>
                      _StatsSection(questHistory: _questHistory),
                ),
              ),
              const SliverToBoxAdapter(
                child: _UnavailableSection(title: 'Progression par pays'),
              ),
              const SliverToBoxAdapter(
                child: _UnavailableSection(title: 'Mes badges'),
              ),
              if (analyticsConsentViewModel.isAnalyticsAvailable)
                const SliverToBoxAdapter(child: AnalyticsConsentTile()),
              SliverPersistentHeader(
                pinned: true,
                delegate: _TabBarDelegate(tabController: _tabController),
              ),
              // Hauteur fixe : SliverFillRemaining ne donne que l'espace
              // restant du premier écran, trop petit une fois le profil rempli.
              SliverToBoxAdapter(
                child: SizedBox(
                  height: _tabContentHeight,
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      ListenableBuilder(
                        listenable: _questHistory,
                        builder: (context, _) =>
                            _FinishedQuestsTab(questHistory: _questHistory),
                      ),
                      const _UnavailableTab(
                        icon: Icons.photo_library_outlined,
                        message: AppStrings.profilePhotosUnavailable,
                      ),
                    ],
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: _LegalLinksSection()),
            ],
          );
        },
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.user});

  final User user;

  String? _metadataString(String key) {
    final value = user.userMetadata?[key];
    if (value is! String || value.trim().isEmpty) return null;
    return value.trim();
  }

  @override
  Widget build(BuildContext context) {
    final firstName = _metadataString('first_name');
    final lastName = _metadataString('last_name');
    final registeredName = [firstName, lastName].whereType<String>().join(' ');
    final name = registeredName.isNotEmpty
        ? registeredName
        : _metadataString('full_name') ??
              _metadataString('name') ??
              'Mon profil';
    final email = user.email?.trim();
    final avatar = _metadataString('avatar_url') ?? _metadataString('picture');
    final avatarUri = avatar == null ? null : Uri.tryParse(avatar);
    final hasAvatar =
        avatarUri != null &&
        (avatarUri.scheme == 'https' || avatarUri.scheme == 'http') &&
        avatarUri.host.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          CircleAvatar(
            radius: 50,
            backgroundColor: AppColors.orange.withValues(alpha: 0.1),
            child: ClipOval(
              child: hasAvatar && avatar != null
                  ? Image.network(
                      avatar,
                      width: 100,
                      height: 100,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          const _DefaultAvatar(),
                    )
                  : const _DefaultAvatar(),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            name,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          if (email != null && email.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              email,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            ),
          ],
        ],
      ),
    );
  }
}

class _DefaultAvatar extends StatelessWidget {
  const _DefaultAvatar();

  @override
  Widget build(BuildContext context) =>
      const Icon(Icons.person, size: 52, color: AppColors.orange);
}

class _StatsSection extends StatelessWidget {
  const _StatsSection({required this.questHistory});

  final QuestHistoryViewModel questHistory;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final summary = questHistory.summary;
    final isWaitingForFirstLoad =
        questHistory.isLoading && !questHistory.hasLoaded;
    final error = questHistory.error;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: colorScheme.outlineVariant),
          bottom: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _StatItem(
                label: AppStrings.profileFinishedQuests,
                value: questHistory.hasLoaded
                    ? '${summary.finishedQuestCount}'
                    : null,
                isLoading: isWaitingForFirstLoad,
              ),
              _StatItem(
                label: AppStrings.profileExperience,
                value: questHistory.hasLoaded
                    ? '${summary.totalExperience}'
                    : null,
                isLoading: isWaitingForFirstLoad,
              ),
            ],
          ),
          if (error != null) ...[
            const SizedBox(height: 8),
            Text(error, style: TextStyle(color: colorScheme.error)),
            TextButton(
              onPressed: questHistory.isLoading ? null : questHistory.refresh,
              child: const Text(AppStrings.questRetry),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({
    required this.label,
    required this.value,
    required this.isLoading,
  });

  final String label;

  /// `null` tant que la valeur n'est pas connue.
  final String? value;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        SizedBox(
          height: 30,
          child: Center(
            child: isLoading
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    value ?? AppStrings.profileStatUnknown,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppColors.orange,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

/// Mur des quêtes réussies, de la plus récente à la plus ancienne.
class _FinishedQuestsTab extends StatelessWidget {
  const _FinishedQuestsTab({required this.questHistory});

  final QuestHistoryViewModel questHistory;

  @override
  Widget build(BuildContext context) {
    final finishedQuests = questHistory.summary.finishedQuests;
    if (finishedQuests.isEmpty) {
      if (questHistory.isLoading) {
        return const Center(child: CircularProgressIndicator());
      }
      if (questHistory.error != null) {
        return _UnavailableTab(
          icon: Icons.cloud_off_outlined,
          message: questHistory.error!,
        );
      }
      return const _UnavailableTab(
        icon: Icons.explore_outlined,
        message: AppStrings.profileNoFinishedQuest,
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: finishedQuests.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, index) =>
          _FinishedQuestTile(finishedQuest: finishedQuests[index]),
    );
  }
}

class _FinishedQuestTile extends StatelessWidget {
  const _FinishedQuestTile({required this.finishedQuest});

  final FinishedQuest finishedQuest;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: QuestImage(
          imageUrl: finishedQuest.imageUrl,
          width: 48,
          height: 48,
        ),
      ),
      title: Text(finishedQuest.title),
      subtitle: Text(
        '${finishedQuest.category.label} · '
        '${AppStrings.profileQuestFinishedOn(finishedQuest.finishedAt)}',
      ),
      trailing: Text(
        AppStrings.questExperienceEarned(finishedQuest.experience),
        style: TextStyle(
          color: colorScheme.primary,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _UnavailableSection extends StatelessWidget {
  const _UnavailableSection({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Text(
            'Données non disponibles pour le moment.',
            style: TextStyle(color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }
}

/// Liens vers les documents légaux (conditions d'utilisation, mentions
/// légales), accessibles à tout moment depuis le profil.
class _LegalLinksSection extends StatelessWidget {
  const _LegalLinksSection();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.profileLegalSection,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.description_outlined),
            title: const Text(AppStrings.legalTermsOfUseLink),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push(termsOfUseLocation),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.gavel_outlined),
            title: const Text(AppStrings.legalNoticeLink),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push(legalNoticeLocation),
          ),
        ],
      ),
    );
  }
}

class _TabBarDelegate extends SliverPersistentHeaderDelegate {
  _TabBarDelegate({required this.tabController});

  final TabController tabController;

  @override
  double get minExtent => 48;
  @override
  double get maxExtent => 48;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: TabBar(
        controller: tabController,
        labelColor: AppColors.orange,
        unselectedLabelColor: Colors.grey,
        indicatorColor: AppColors.orange,
        indicatorWeight: 3,
        tabs: const [
          Tab(text: AppStrings.profileQuestsTab),
          Tab(text: AppStrings.profilePhotosTab),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(_TabBarDelegate oldDelegate) =>
      tabController != oldDelegate.tabController;
}

class _UnavailableTab extends StatelessWidget {
  const _UnavailableTab({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }
}
