import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../../wallet/widgets/wallet_balance_chip.dart';
import '../../wallet/providers/wallet_provider.dart';
import '../../wallet/screens/wallet_screen.dart';
import '../../chat/providers/session_provider.dart';
import '../../chat/models/expert_presence_model.dart';
import '../../chat/screens/chat_screen.dart';
import '../../chat/screens/expert_profile_screen.dart';
import '../../call/screens/call_screen.dart';
import '../../free_tools/screens/free_tools_screen.dart';
import '../widgets/celestial_backdrop.dart';
import '../widgets/zodiac_orb_hero.dart';
import '../widgets/astrologer_card.dart';
import '../widgets/home_states.dart';

class PlaceholderHomeScreen extends ConsumerStatefulWidget {
  const PlaceholderHomeScreen({super.key});

  @override
  ConsumerState<PlaceholderHomeScreen> createState() => _PlaceholderHomeScreenState();
}

class _PlaceholderHomeScreenState extends ConsumerState<PlaceholderHomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  String? _selectedExpertise;
  String? _selectedLanguage;
  double? _minRating;
  String _sortBy = 'rating';

  static const _expertiseOptions = ['Vedic', 'Kundali', 'Tarot', 'Numerology', 'Vastu'];
  static const _languageOptions = ['Hindi', 'English', 'Sanskrit', 'Tamil'];

  bool get _hasActiveFilters =>
      _searchController.text.trim().isNotEmpty ||
      _selectedExpertise != null ||
      _selectedLanguage != null ||
      _minRating != null;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _applyFilters() {
    ref.read(sessionProvider.notifier).fetchExperts(
          search: _searchController.text,
          expertise: _selectedExpertise,
          language: _selectedLanguage,
          minRating: _minRating,
          sortBy: _sortBy,
        );
  }

  void _clearAllFilters() {
    setState(() {
      _searchController.clear();
      _selectedExpertise = null;
      _selectedLanguage = null;
      _minRating = null;
      _sortBy = 'rating';
    });
    _applyFilters();
  }

  Future<void> _initiateConsultation(
    ExpertWithPresence expert,
    String sessionType,
    double requiredRate,
    double userWalletRupees,
  ) async {
    if (userWalletRupees < requiredRate) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Minimum ₹${requiredRate.toStringAsFixed(0)} required for $sessionType. Please recharge.',
          ),
          action: SnackBarAction(
            label: 'Recharge',
            textColor: AppTheme.goldAccent,
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const WalletScreen()),
              );
            },
          ),
        ),
      );
      return;
    }

    final success = await ref
        .read(sessionProvider.notifier)
        .requestSession(expert, sessionType: sessionType);

    if (success && mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => sessionType == 'CHAT'
              ? ChatScreen(expertName: expert.name)
              : CallScreen(
                  expertName: expert.name,
                  initialSessionType: sessionType,
                ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final authState = ref.watch(authStateProvider);
    final sessionState = ref.watch(sessionProvider);
    final walletState = ref.watch(walletStateProvider);
    final user = authState.user;
    final phoneNumber = user?.phoneNumber ?? authState.phoneNumber ?? 'Seeker';

    return Scaffold(
      backgroundColor: AppTheme.midnightBackground,
      appBar: AppBar(
        backgroundColor: AppTheme.midnightBackground.withValues(alpha: 0.92),
        elevation: 0,
        titleSpacing: AppSpacing.lg,
        title: Row(
          children: [
            const Icon(Icons.auto_awesome, color: AppTheme.goldLight, size: 20),
            const SizedBox(width: AppSpacing.sm),
            Text('Astro', style: textTheme.headlineSmall),
          ],
        ),
        actions: [
          const WalletBalanceChip(),
          const SizedBox(width: AppSpacing.xs),
          IconButton(
            tooltip: 'Sign Out',
            icon: const Icon(Icons.logout_rounded, color: AppTheme.textMuted, size: 20),
            onPressed: () async {
              await ref.read(authStateProvider.notifier).signOut();
            },
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: CelestialBackdrop(
        child: SafeArea(
          child: RefreshIndicator(
            color: AppTheme.goldAccent,
            backgroundColor: AppTheme.midnightSurface,
            onRefresh: () async {
              await Future.wait<void>([
                ref.read(sessionProvider.notifier).fetchExperts(
                      search: _searchController.text,
                      expertise: _selectedExpertise,
                      language: _selectedLanguage,
                      minRating: _minRating,
                      sortBy: _sortBy,
                    ),
                ref.read(walletStateProvider.notifier).fetchBalance(),
              ]);
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 620),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Glowing Celestial Orb Hero
                      ZodiacOrbHero(
                        greetingTitle: 'Guidance written in the stars',
                        onExploreFreeTools: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const FreeToolsScreen()),
                          );
                        },
                      ),
                      const SizedBox(height: AppSpacing.xl),

                      // Discovery Section Header
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Consult Live Astrologers', style: textTheme.titleLarge),
                          if (_hasActiveFilters)
                            TextButton(
                              onPressed: _clearAllFilters,
                              child: Text(
                                'Reset',
                                style: textTheme.labelSmall?.copyWith(color: AppTheme.goldLight),
                              ),
                            )
                          else
                            IconButton(
                              tooltip: 'Refresh Directory',
                              icon: const Icon(Icons.refresh_rounded, size: 20, color: AppTheme.textSecondary),
                              onPressed: _applyFilters,
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),

                      // Search Input
                      TextField(
                        controller: _searchController,
                        style: textTheme.bodyLarge,
                        decoration: InputDecoration(
                          hintText: 'Search by astrologer name or specialty...',
                          prefixIcon: const Icon(Icons.search_rounded, color: AppTheme.goldAccent, size: 20),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear_rounded, color: AppTheme.textMuted, size: 18),
                                  onPressed: () {
                                    _searchController.clear();
                                    _applyFilters();
                                  },
                                )
                              : null,
                        ),
                        onSubmitted: (_) => _applyFilters(),
                      ),
                      const SizedBox(height: AppSpacing.md),

                      // Filter & Sort Chips
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                              decoration: BoxDecoration(
                                color: AppTheme.midnightSurface,
                                borderRadius: BorderRadius.circular(AppRadius.pill),
                                border: Border.all(color: AppTheme.midnightBorder),
                              ),
                              child: DropdownButton<String>(
                                value: _sortBy,
                                dropdownColor: AppTheme.midnightCard,
                                style: textTheme.labelSmall?.copyWith(color: AppTheme.goldLight),
                                underline: const SizedBox.shrink(),
                                icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: AppTheme.goldLight),
                                items: const [
                                  DropdownMenuItem(value: 'rating', child: Text('Top Rated')),
                                  DropdownMenuItem(value: 'price_asc', child: Text('Price: Low-High')),
                                  DropdownMenuItem(value: 'price_desc', child: Text('Price: High-Low')),
                                  DropdownMenuItem(value: 'experience', child: Text('Most Experienced')),
                                ],
                                onChanged: (val) {
                                  if (val != null) {
                                    setState(() => _sortBy = val);
                                    _applyFilters();
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            FilterChip(
                              label: const Text('4.0+ ★'),
                              selected: _minRating == 4.0,
                              onSelected: (sel) {
                                setState(() => _minRating = sel ? 4.0 : null);
                                _applyFilters();
                              },
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            ..._expertiseOptions.map((exp) => Padding(
                                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                                  child: FilterChip(
                                    label: Text(exp),
                                    selected: _selectedExpertise == exp,
                                    onSelected: (sel) {
                                      setState(() => _selectedExpertise = sel ? exp : null);
                                      _applyFilters();
                                    },
                                  ),
                                )),
                            ..._languageOptions.map((lang) => Padding(
                                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                                  child: FilterChip(
                                    label: Text(lang),
                                    selected: _selectedLanguage == lang,
                                    onSelected: (sel) {
                                      setState(() => _selectedLanguage = sel ? lang : null);
                                      _applyFilters();
                                    },
                                  ),
                                )),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),

                      // Complete Discovery States: Loading -> Error -> Empty -> Loaded
                      if (sessionState.isLoading && sessionState.experts.isEmpty)
                        const AstrologerLoadingSkeleton()
                      else if (sessionState.errorMessage != null && sessionState.experts.isEmpty)
                        DiscoveryStateCard(
                          icon: Icons.wifi_off_rounded,
                          accentColor: AppTheme.error,
                          title: 'Could not load astrologers',
                          message: 'Check your connection to the Astro server and try again.',
                          actionLabel: 'Retry',
                          onAction: _applyFilters,
                        )
                      else if (sessionState.experts.isEmpty && _hasActiveFilters)
                        DiscoveryStateCard(
                          icon: Icons.filter_alt_off_rounded,
                          accentColor: AppTheme.goldAccent,
                          title: 'No matching astrologers',
                          message: 'No live astrologers match your current search or filters.',
                          actionLabel: 'Clear All Filters',
                          onAction: _clearAllFilters,
                        )
                      else if (sessionState.experts.isEmpty)
                        DiscoveryStateCard(
                          icon: Icons.nights_stay_rounded,
                          accentColor: AppTheme.cosmicViolet,
                          title: 'No astrologers online right now',
                          message: 'Our verified Vedic experts are currently away. Refresh or explore your free Kundli.',
                          actionLabel: 'Refresh Directory',
                          onAction: _applyFilters,
                        )
                      else
                        ...sessionState.experts.map(
                          (expert) => AstrologerCard(
                            expert: expert,
                            onTapProfile: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => ExpertProfileScreen(expert: expert)),
                              );
                            },
                            onStartChat: () => _initiateConsultation(
                              expert,
                              'CHAT',
                              expert.chatRateInRupees,
                              walletState.balanceInRupees,
                            ),
                            onStartAudio: () => _initiateConsultation(
                              expert,
                              'AUDIO',
                              expert.callRateInRupees,
                              walletState.balanceInRupees,
                            ),
                            onStartVideo: () => _initiateConsultation(
                              expert,
                              'VIDEO',
                              expert.videoRateInRupees,
                              walletState.balanceInRupees,
                            ),
                          ),
                        ),

                      const SizedBox(height: AppSpacing.xl),
                      const Divider(color: AppTheme.midnightBorder),
                      const SizedBox(height: AppSpacing.md),

                      // Subordinate Account Strip
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Signed in as $phoneNumber', style: textTheme.bodySmall),
                              Text(
                                'Wallet: ₹${walletState.balanceInRupees.toStringAsFixed(2)}',
                                style: textTheme.labelSmall?.copyWith(color: AppTheme.goldLight),
                              ),
                            ],
                          ),
                          TextButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const WalletScreen()),
                              );
                            },
                            child: Text(
                              'Manage Wallet',
                              style: textTheme.labelSmall?.copyWith(color: AppTheme.goldAccent),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
