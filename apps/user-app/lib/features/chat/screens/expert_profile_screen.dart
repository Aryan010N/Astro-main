import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/expert_presence_model.dart';
import '../models/review_model.dart';

class ExpertProfileScreen extends ConsumerStatefulWidget {
  final ExpertWithPresence expert;

  const ExpertProfileScreen({super.key, required this.expert});

  @override
  ConsumerState<ExpertProfileScreen> createState() => _ExpertProfileScreenState();
}

class _ExpertProfileScreenState extends ConsumerState<ExpertProfileScreen> {
  bool _loading = true;
  List<ExpertReview> _reviews = [];
  double _averageRating = 5.0;
  int _totalReviews = 0;

  @override
  void initState() {
    super.initState();
    _averageRating = widget.expert.rating;
    _totalReviews = widget.expert.totalReviews;
    _fetchReviews();
  }

  Future<void> _fetchReviews() async {
    try {
      final client = ref.read(apiClientProvider);
      final res = await client.dio.get('/reviews/expert/${widget.expert.id}');
      if (!mounted) return;
      if (res.statusCode == 200 && res.data is Map<String, dynamic>) {
        final list = (res.data['reviews'] as List<dynamic>? ?? [])
            .map((e) => ExpertReview.fromJson(e as Map<String, dynamic>))
            .toList();
        setState(() {
          _reviews = list;
          _averageRating = (res.data['averageRating'] as num?)?.toDouble() ?? _averageRating;
          _totalReviews = res.data['totalReviews'] as int? ?? list.length;
          _loading = false;
        });
      } else {
        setState(() => _loading = false);
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final expert = widget.expert;
    return Scaffold(
      backgroundColor: AppTheme.midnightBackground,
      appBar: AppBar(
        backgroundColor: AppTheme.midnightSurface,
        elevation: 0,
        title: Text(
          expert.name,
          style: GoogleFonts.lora(
            fontWeight: FontWeight.bold,
            color: AppTheme.textPrimary,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.midnightSurface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppTheme.goldAccent.withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundColor: AppTheme.goldAccent.withValues(alpha: 0.15),
                        child: Text(
                          expert.name.isNotEmpty ? expert.name[0].toUpperCase() : 'A',
                          style: GoogleFonts.lora(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.goldAccent,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              expert.name,
                              style: GoogleFonts.lora(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${expert.experienceYears} yrs exp • ${expert.totalConsultations} consultations',
                              style: GoogleFonts.inter(fontSize: 12, color: AppTheme.textMuted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (expert.bio.isNotEmpty) ...[
                    Text(
                      expert.bio,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: AppTheme.textSecondary,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      ...expert.expertise.map((e) => Chip(
                            label: Text(e, style: GoogleFonts.inter(fontSize: 11, color: AppTheme.goldAccent)),
                            backgroundColor: AppTheme.goldAccent.withValues(alpha: 0.12),
                            side: BorderSide.none,
                          )),
                      ...expert.languages.map((l) => Chip(
                            label: Text(l, style: GoogleFonts.inter(fontSize: 11, color: AppTheme.textSecondary)),
                            backgroundColor: AppTheme.midnightBackground,
                            side: const BorderSide(color: AppTheme.midnightBorder),
                          )),
                    ],
                  ),
                  const Divider(height: 24, color: AppTheme.midnightBorder),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.star, color: AppTheme.goldAccent, size: 20),
                          const SizedBox(width: 6),
                          Text(
                            '${_averageRating.toStringAsFixed(1)} ($_totalReviews reviews)',
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        '₹${expert.chatRateInRupees.toStringAsFixed(0)}/min',
                        style: GoogleFonts.inter(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.goldAccent,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            Text(
              'Seeker Reviews',
              style: GoogleFonts.lora(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 12),

            if (_loading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(color: AppTheme.goldAccent),
                ),
              )
            else if (_reviews.isEmpty)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.midnightSurface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.midnightBorder),
                ),
                child: Text(
                  'No reviews yet. Be the first to consult and share your experience!',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(color: AppTheme.textMuted, fontSize: 13),
                ),
              )
            else
              ..._reviews.map((r) => Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.midnightSurface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppTheme.midnightBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              r.authorName,
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textPrimary,
                                fontSize: 13,
                              ),
                            ),
                            Row(
                              children: List.generate(
                                5,
                                (i) => Icon(
                                  i < r.rating ? Icons.star : Icons.star_border,
                                  size: 14,
                                  color: AppTheme.goldAccent,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (r.comment != null && r.comment!.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            r.comment!,
                            style: GoogleFonts.inter(
                              color: AppTheme.textSecondary,
                              fontSize: 13,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ],
                    ),
                  )),
          ],
        ),
      ),
    );
  }
}
