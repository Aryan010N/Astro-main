import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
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

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);
    final sessionState = ref.watch(sessionProvider);
    final walletState = ref.watch(walletStateProvider);
    final user = authState.user;
    final phoneNumber = user?.phoneNumber ?? authState.phoneNumber ?? 'Unknown';

    return Scaffold(
      backgroundColor: AppTheme.midnightBackground,
      appBar: AppBar(
        backgroundColor: AppTheme.midnightSurface,
        elevation: 0,
        title: Row(
          children: [
            const Icon(Icons.auto_awesome, color: AppTheme.goldAccent, size: 22),
            const SizedBox(width: 8),
            Text(
              'Astro App',
              style: GoogleFonts.lora(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Free Horoscope & Kundli',
            icon: const Icon(Icons.auto_awesome_mosaic_outlined, color: AppTheme.goldAccent),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const FreeToolsScreen()),
              );
            },
          ),
          const WalletBalanceChip(),
          const SizedBox(width: 8),
          IconButton(
            tooltip: 'Sign Out',
            icon: const Icon(Icons.logout, color: AppTheme.textSecondary),
            onPressed: () async {
              await ref.read(authStateProvider.notifier).signOut();
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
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
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Search & Discovery Bar
                  TextField(
                    controller: _searchController,
                    style: GoogleFonts.inter(color: AppTheme.textPrimary),
                    decoration: InputDecoration(
                      hintText: 'Search astrologer by name or specialty...',
                      hintStyle: GoogleFonts.inter(color: AppTheme.textMuted, fontSize: 13),
                      prefixIcon: const Icon(Icons.search, color: AppTheme.goldAccent),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, color: AppTheme.textMuted, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                _applyFilters();
                              },
                            )
                          : null,
                      filled: true,
                      fillColor: AppTheme.midnightSurface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppTheme.midnightBorder),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppTheme.midnightBorder),
                      ),
                    ),
                    onSubmitted: (_) => _applyFilters(),
                  ),
                  const SizedBox(height: 12),

                  // Filter & Sort Chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        DropdownButton<String>(
                          value: _sortBy,
                          dropdownColor: AppTheme.midnightSurface,
                          style: GoogleFonts.inter(color: AppTheme.goldAccent, fontSize: 12),
                          underline: const SizedBox.shrink(),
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
                        const SizedBox(width: 8),
                        FilterChip(
                          label: Text('4.0+ ★', style: GoogleFonts.inter(fontSize: 12)),
                          selected: _minRating == 4.0,
                          selectedColor: AppTheme.goldAccent.withValues(alpha: 0.25),
                          onSelected: (sel) {
                            setState(() => _minRating = sel ? 4.0 : null);
                            _applyFilters();
                          },
                        ),
                        const SizedBox(width: 6),
                        ..._expertiseOptions.map((exp) => Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: FilterChip(
                                label: Text(exp, style: GoogleFonts.inter(fontSize: 12)),
                                selected: _selectedExpertise == exp,
                                selectedColor: AppTheme.goldAccent.withValues(alpha: 0.25),
                                onSelected: (sel) {
                                  setState(() => _selectedExpertise = sel ? exp : null);
                                  _applyFilters();
                                },
                              ),
                            )),
                        ..._languageOptions.map((lang) => Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: FilterChip(
                                label: Text(lang, style: GoogleFonts.inter(fontSize: 12)),
                                selected: _selectedLanguage == lang,
                                selectedColor: AppTheme.goldAccent.withValues(alpha: 0.25),
                                onSelected: (sel) {
                                  setState(() => _selectedLanguage = sel ? lang : null);
                                  _applyFilters();
                                },
                              ),
                            )),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Astrologers Section
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Live Astrologers',
                        style: GoogleFonts.lora(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.refresh, size: 20, color: AppTheme.goldAccent),
                        onPressed: _applyFilters,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  if (sessionState.isLoading && sessionState.experts.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: CircularProgressIndicator(color: AppTheme.goldAccent),
                      ),
                    )
                  else if (sessionState.experts.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppTheme.midnightSurface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppTheme.midnightBorder),
                      ),
                      child: Center(
                        child: Text(
                          'No matching astrologers found.\nTry adjusting your filters!',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(color: AppTheme.textMuted),
                        ),
                      ),
                    )
                  else
                    ...sessionState.experts.map(
                      (expert) => _buildExpertCard(context, ref, expert, walletState.balanceInRupees),
                    ),

                  const SizedBox(height: 24),

                  // User Info Card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 24,
                                backgroundColor: AppTheme.midnightSurface,
                                child: const Icon(Icons.person, color: AppTheme.goldAccent, size: 26),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Logged in as',
                                      style: GoogleFonts.inter(
                                        fontSize: 12,
                                        color: AppTheme.textMuted,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      phoneNumber,
                                      style: GoogleFonts.lora(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: AppTheme.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppTheme.goldAccent.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  user?.role ?? 'USER',
                                  style: GoogleFonts.inter(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.goldAccent,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 28, color: AppTheme.midnightBorder),
                          _buildDetailRow(
                            icon: Icons.fingerprint,
                            label: 'User ID',
                            value: user?.id ?? '—',
                          ),
                          const SizedBox(height: 10),
                          _buildDetailRow(
                            icon: Icons.account_balance_wallet_outlined,
                            label: 'Wallet Balance',
                            value: '₹${walletState.balanceInRupees.toStringAsFixed(2)}',
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildExpertCard(
    BuildContext context,
    WidgetRef ref,
    ExpertWithPresence expert,
    double userWalletRupees,
  ) {
    final isOnline = expert.presenceStatus == 'ONLINE';
    final isBusy = expert.presenceStatus == 'BUSY';
    final statusColor = isOnline
        ? AppTheme.success
        : (isBusy ? AppTheme.warning : AppTheme.textMuted);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: AppTheme.midnightSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isOnline ? AppTheme.goldAccent.withValues(alpha: 0.3) : AppTheme.midnightBorder,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => ExpertProfileScreen(expert: expert)),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Stack(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: AppTheme.goldAccent.withValues(alpha: 0.15),
                        child: Text(
                          expert.name.isNotEmpty ? expert.name[0].toUpperCase() : 'A',
                          style: GoogleFonts.lora(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.goldAccent,
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: statusColor,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppTheme.midnightSurface, width: 2),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                expert.name,
                                style: GoogleFonts.lora(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.textPrimary,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppTheme.goldAccent.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.star, size: 12, color: AppTheme.goldAccent),
                                  const SizedBox(width: 2),
                                  Text(
                                    '${expert.rating.toStringAsFixed(1)} (${expert.totalReviews})',
                                    style: GoogleFonts.inter(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.goldAccent,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${expert.experienceYears} yrs exp • ${expert.expertise.take(2).join(', ')}',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: AppTheme.textMuted,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(height: 1, color: AppTheme.midnightBorder),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildConsultButton(
                    context: context,
                    ref: ref,
                    expert: expert,
                    sessionType: 'CHAT',
                    label: 'Chat',
                    rate: expert.chatRateInRupees,
                    icon: Icons.chat_bubble_outline,
                    isOnline: isOnline,
                    isBusy: isBusy,
                    userWalletRupees: userWalletRupees,
                  ),
                  const SizedBox(width: 8),
                  _buildConsultButton(
                    context: context,
                    ref: ref,
                    expert: expert,
                    sessionType: 'AUDIO',
                    label: 'Audio',
                    rate: expert.callRateInRupees,
                    icon: Icons.call_outlined,
                    isOnline: isOnline,
                    isBusy: isBusy,
                    userWalletRupees: userWalletRupees,
                  ),
                  const SizedBox(width: 8),
                  _buildConsultButton(
                    context: context,
                    ref: ref,
                    expert: expert,
                    sessionType: 'VIDEO',
                    label: 'Video',
                    rate: expert.videoRateInRupees,
                    icon: Icons.videocam_outlined,
                    isOnline: isOnline,
                    isBusy: isBusy,
                    userWalletRupees: userWalletRupees,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildConsultButton({
    required BuildContext context,
    required WidgetRef ref,
    required ExpertWithPresence expert,
    required String sessionType,
    required String label,
    required double rate,
    required IconData icon,
    required bool isOnline,
    required bool isBusy,
    required double userWalletRupees,
  }) {
    return Expanded(
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: isOnline ? AppTheme.goldAccent : AppTheme.midnightBackground,
          foregroundColor: isOnline ? AppTheme.midnightBackground : AppTheme.textMuted,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(
              color: isOnline ? AppTheme.goldAccent : AppTheme.midnightBorder,
            ),
          ),
        ),
        onPressed: !isOnline
            ? null
            : () async {
                if (userWalletRupees < rate) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Minimum balance of ₹${rate.toStringAsFixed(0)} required for $label. Please recharge.',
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

                if (success && context.mounted) {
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
              },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(isOnline ? icon : (isBusy ? Icons.hourglass_empty : Icons.do_not_disturb), size: 16),
            const SizedBox(height: 2),
            Text(
              isOnline ? '$label ₹${rate.toStringAsFixed(0)}' : (isBusy ? 'Busy' : 'Offline'),
              style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.bold),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppTheme.textMuted),
        const SizedBox(width: 10),
        SizedBox(
          width: 110,
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 13,
              color: AppTheme.textMuted,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppTheme.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
