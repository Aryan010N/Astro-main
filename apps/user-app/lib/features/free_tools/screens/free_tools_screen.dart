import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';

class FreeToolsScreen extends ConsumerStatefulWidget {
  final int initialTab;

  const FreeToolsScreen({super.key, this.initialTab = 0});

  @override
  ConsumerState<FreeToolsScreen> createState() => _FreeToolsScreenState();
}

class _FreeToolsScreenState extends ConsumerState<FreeToolsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Horoscope state
  String _selectedSign = 'aries';
  bool _loadingHoroscope = false;
  Map<String, dynamic>? _horoscopeData;

  // Kundli state
  final _kundliNameCtrl = TextEditingController();
  final _kundliDobCtrl = TextEditingController(text: '1996-08-15');
  final _kundliTimeCtrl = TextEditingController(text: '14:30');
  final _kundliPlaceCtrl = TextEditingController(text: 'New Delhi, India');
  bool _loadingKundli = false;
  Map<String, dynamic>? _kundliData;

  // Compatibility state
  final _p1NameCtrl = TextEditingController();
  final _p1DobCtrl = TextEditingController(text: '1996-08-15');
  final _p2NameCtrl = TextEditingController();
  final _p2DobCtrl = TextEditingController(text: '1997-04-20');
  bool _loadingCompat = false;
  Map<String, dynamic>? _compatData;

  static const _signs = [
    'aries', 'taurus', 'gemini', 'cancer', 'leo', 'virgo',
    'libra', 'scorpio', 'sagittarius', 'capricorn', 'aquarius', 'pisces',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this, initialIndex: widget.initialTab);
    _fetchHoroscope(_selectedSign);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _kundliNameCtrl.dispose();
    _kundliDobCtrl.dispose();
    _kundliTimeCtrl.dispose();
    _kundliPlaceCtrl.dispose();
    _p1NameCtrl.dispose();
    _p1DobCtrl.dispose();
    _p2NameCtrl.dispose();
    _p2DobCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchHoroscope(String sign) async {
    setState(() {
      _selectedSign = sign;
      _loadingHoroscope = true;
    });
    try {
      final client = ref.read(apiClientProvider);
      final res = await client.dio.get('/free-tools/horoscope/daily', queryParameters: {'sign': sign});
      if (mounted && res.statusCode == 200) {
        setState(() {
          _horoscopeData = Map<String, dynamic>.from(res.data as Map);
          _loadingHoroscope = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingHoroscope = false);
    }
  }

  Future<void> _generateKundli() async {
    if (_kundliNameCtrl.text.trim().isEmpty) return;
    setState(() => _loadingKundli = true);
    try {
      final client = ref.read(apiClientProvider);
      final res = await client.dio.post('/free-tools/kundli', data: {
        'name': _kundliNameCtrl.text.trim(),
        'dateOfBirth': _kundliDobCtrl.text.trim(),
        'timeOfBirth': _kundliTimeCtrl.text.trim(),
        'placeOfBirth': _kundliPlaceCtrl.text.trim(),
      });
      if (mounted && (res.statusCode == 200 || res.statusCode == 201)) {
        setState(() {
          _kundliData = Map<String, dynamic>.from(res.data as Map);
          _loadingKundli = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loadingKundli = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please verify birth date (YYYY-MM-DD) and time (HH:mm).')),
        );
      }
    }
  }

  Future<void> _checkCompatibility() async {
    if (_p1NameCtrl.text.trim().isEmpty || _p2NameCtrl.text.trim().isEmpty) return;
    setState(() => _loadingCompat = true);
    try {
      final client = ref.read(apiClientProvider);
      final res = await client.dio.post('/free-tools/compatibility', data: {
        'person1': {'name': _p1NameCtrl.text.trim(), 'dateOfBirth': _p1DobCtrl.text.trim()},
        'person2': {'name': _p2NameCtrl.text.trim(), 'dateOfBirth': _p2DobCtrl.text.trim()},
      });
      if (mounted && (res.statusCode == 200 || res.statusCode == 201)) {
        setState(() {
          _compatData = Map<String, dynamic>.from(res.data as Map);
          _loadingCompat = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _loadingCompat = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please verify dates in YYYY-MM-DD format.')),
        );
      }
    }
  }

  Widget _buildCtaBanner(Map<String, dynamic>? cta) {
    final isAuthenticated = ref.watch(authStateProvider).isAuthenticated;
    final title = cta?['title']?.toString() ?? 'Want deeper personal insights?';
    final subtitle = cta?['subtitle']?.toString() ?? 'Chat 1:1 with a verified Vedic astrologer.';
    final label = cta?['actionLabel']?.toString() ?? 'Chat with an Astrologer';

    return Container(
      margin: const EdgeInsets.only(top: 20),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.goldAccent.withValues(alpha: 0.2),
            AppTheme.midnightSurface,
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.goldAccent.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: GoogleFonts.lora(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: GoogleFonts.inter(fontSize: 12, color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.goldAccent,
              foregroundColor: AppTheme.midnightBackground,
            ),
            icon: const Icon(Icons.chat_bubble_outline, size: 18),
            label: Text(
              isAuthenticated ? label : 'Sign In & $label',
              style: GoogleFonts.inter(fontWeight: FontWeight.bold),
            ),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.midnightBackground,
      appBar: AppBar(
        backgroundColor: AppTheme.midnightSurface,
        elevation: 0,
        title: Text(
          'Free Astrology Tools',
          style: GoogleFonts.lora(fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.goldAccent,
          labelColor: AppTheme.goldAccent,
          unselectedLabelColor: AppTheme.textMuted,
          tabs: const [
            Tab(text: 'Horoscope'),
            Tab(text: 'Free Kundli'),
            Tab(text: 'Compatibility'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildHoroscopeTab(),
          _buildKundliTab(),
          _buildCompatibilityTab(),
        ],
      ),
    );
  }

  Widget _buildHoroscopeTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _signs.map((s) {
              final selected = s == _selectedSign;
              return ChoiceChip(
                label: Text(
                  s[0].toUpperCase() + s.substring(1),
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: selected ? AppTheme.midnightBackground : AppTheme.textPrimary,
                  ),
                ),
                selected: selected,
                selectedColor: AppTheme.goldAccent,
                backgroundColor: AppTheme.midnightSurface,
                onSelected: (_) => _fetchHoroscope(s),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),
          if (_loadingHoroscope)
            const Center(child: CircularProgressIndicator(color: AppTheme.goldAccent))
          else if (_horoscopeData != null) ...[
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppTheme.midnightSurface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.midnightBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${_selectedSign.toUpperCase()} • ${_horoscopeData!['date']}',
                    style: GoogleFonts.lora(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.goldAccent,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _horoscopeData!['prediction']?.toString() ?? '',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      color: AppTheme.textPrimary,
                      height: 1.5,
                    ),
                  ),
                  const Divider(height: 24, color: AppTheme.midnightBorder),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Lucky #: ${_horoscopeData!['luckyNumber']}', style: GoogleFonts.inter(color: AppTheme.textSecondary, fontSize: 12)),
                      Text('Color: ${_horoscopeData!['luckyColor']}', style: GoogleFonts.inter(color: AppTheme.textSecondary, fontSize: 12)),
                      Text('Mood: ${_horoscopeData!['mood']}', style: GoogleFonts.inter(color: AppTheme.textSecondary, fontSize: 12)),
                    ],
                  ),
                ],
              ),
            ),
            _buildCtaBanner(_horoscopeData!['cta'] as Map<String, dynamic>?),
          ],
        ],
      ),
    );
  }

  Widget _buildKundliTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildField('Full Name', _kundliNameCtrl),
          const SizedBox(height: 12),
          _buildField('Date of Birth (YYYY-MM-DD)', _kundliDobCtrl),
          const SizedBox(height: 12),
          _buildField('Time of Birth (HH:mm)', _kundliTimeCtrl),
          const SizedBox(height: 12),
          _buildField('Place of Birth', _kundliPlaceCtrl),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _loadingKundli ? null : _generateKundli,
            child: _loadingKundli
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Generate Free Kundli'),
          ),
          if (_kundliData != null) ...[
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppTheme.midnightSurface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.midnightBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Kundli Summary — ${_kundliData!['name']}',
                    style: GoogleFonts.lora(fontSize: 17, fontWeight: FontWeight.bold, color: AppTheme.goldAccent),
                  ),
                  const SizedBox(height: 10),
                  Text('Moon Rashi: ${_kundliData!['rashi']}', style: GoogleFonts.inter(color: AppTheme.textPrimary)),
                  Text('Nakshatra: ${_kundliData!['nakshatra']}', style: GoogleFonts.inter(color: AppTheme.textPrimary)),
                  Text('Sun Sign: ${_kundliData!['sunSign']}', style: GoogleFonts.inter(color: AppTheme.textPrimary)),
                  Text('Lagna: ${_kundliData!['lagna']}', style: GoogleFonts.inter(color: AppTheme.textPrimary)),
                  Text('Manglik: ${_kundliData!['manglikStatus']}', style: GoogleFonts.inter(color: AppTheme.warning)),
                ],
              ),
            ),
            _buildCtaBanner(_kundliData!['cta'] as Map<String, dynamic>?),
          ],
        ],
      ),
    );
  }

  Widget _buildCompatibilityTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildField('Person 1 Name', _p1NameCtrl),
          const SizedBox(height: 10),
          _buildField('Person 1 DOB (YYYY-MM-DD)', _p1DobCtrl),
          const SizedBox(height: 14),
          _buildField('Person 2 Name', _p2NameCtrl),
          const SizedBox(height: 10),
          _buildField('Person 2 DOB (YYYY-MM-DD)', _p2DobCtrl),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _loadingCompat ? null : _checkCompatibility,
            child: _loadingCompat
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Check Compatibility (Guna Milan)'),
          ),
          if (_compatData != null) ...[
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppTheme.midnightSurface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.midnightBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Score: ${_compatData!['totalScore']} / ${_compatData!['maxScore']}',
                    style: GoogleFonts.lora(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.goldAccent),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _compatData!['verdict']?.toString() ?? '',
                    style: GoogleFonts.inter(color: AppTheme.textPrimary, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            _buildCtaBanner(_compatData!['cta'] as Map<String, dynamic>?),
          ],
        ],
      ),
    );
  }

  Widget _buildField(String label, TextEditingController controller) {
    return TextField(
      controller: controller,
      style: GoogleFonts.inter(color: AppTheme.textPrimary),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.inter(color: AppTheme.textMuted, fontSize: 13),
        filled: true,
        fillColor: AppTheme.midnightSurface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.midnightBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.midnightBorder),
        ),
      ),
    );
  }
}
