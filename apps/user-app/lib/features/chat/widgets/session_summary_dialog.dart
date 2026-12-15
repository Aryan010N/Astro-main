import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_theme.dart';
import '../models/session_model.dart';
import '../providers/session_provider.dart';

class SessionSummaryDialog extends ConsumerStatefulWidget {
  final SessionSummary summary;
  final VoidCallback onDismiss;

  const SessionSummaryDialog({
    super.key,
    required this.summary,
    required this.onDismiss,
  });

  @override
  ConsumerState<SessionSummaryDialog> createState() => _SessionSummaryDialogState();
}

class _SessionSummaryDialogState extends ConsumerState<SessionSummaryDialog> {
  int _selectedRating = 5;
  final TextEditingController _commentController = TextEditingController();
  bool _isSubmitting = false;
  bool _submitted = false;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  String _formatDuration(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    if (m == 0) return '${s}s';
    return '${m}m ${s}s';
  }

  Future<void> _submitReview() async {
    setState(() => _isSubmitting = true);
    final ok = await ref.read(sessionProvider.notifier).submitReview(
          sessionId: widget.summary.sessionId,
          rating: _selectedRating,
          comment: _commentController.text,
        );
    if (!mounted) return;
    setState(() {
      _isSubmitting = false;
      _submitted = ok;
    });
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Thank you! Your review has been submitted.')),
      );
      widget.onDismiss();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not submit review. Please try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final summary = widget.summary;
    return Dialog(
      backgroundColor: AppTheme.midnightSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppTheme.goldAccent, width: 1.5),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.goldAccent.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.receipt_long,
                  color: AppTheme.goldAccent,
                  size: 32,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Consultation Summary',
              textAlign: TextAlign.center,
              style: GoogleFonts.lora(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Session completed successfully',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 13,
                color: AppTheme.textMuted,
              ),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.midnightBackground,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.midnightBorder),
              ),
              child: Column(
                children: [
                  _buildSummaryRow(
                    label: 'Duration',
                    value: _formatDuration(summary.durationSeconds),
                    icon: Icons.timer_outlined,
                  ),
                  const Divider(height: 18, color: AppTheme.midnightBorder),
                  _buildSummaryRow(
                    label: 'Rate',
                    value: '₹${summary.ratePerMinuteRupees.toStringAsFixed(2)}/min',
                    icon: Icons.speed,
                  ),
                  const Divider(height: 18, color: AppTheme.midnightBorder),
                  _buildSummaryRow(
                    label: 'Total Deducted',
                    value: '₹${summary.totalBilledRupees.toStringAsFixed(2)}',
                    icon: Icons.account_balance_wallet,
                    valueColor: AppTheme.goldAccent,
                    isBold: true,
                  ),
                  const Divider(height: 18, color: AppTheme.midnightBorder),
                  _buildSummaryRow(
                    label: 'Status',
                    value: summary.endReason.replaceAll('_', ' '),
                    icon: Icons.check_circle_outline,
                    valueColor: AppTheme.success,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Post-Session Rating & Review
            if (!_submitted) ...[
              Text(
                'Rate Your Experience',
                textAlign: TextAlign.center,
                style: GoogleFonts.lora(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (index) {
                  final star = index + 1;
                  return IconButton(
                    icon: Icon(
                      star <= _selectedRating ? Icons.star : Icons.star_border,
                      color: AppTheme.goldAccent,
                      size: 30,
                    ),
                    onPressed: () => setState(() => _selectedRating = star),
                  );
                }),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _commentController,
                maxLines: 2,
                maxLength: 500,
                style: GoogleFonts.inter(color: AppTheme.textPrimary, fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'Share your feedback (optional)...',
                  hintStyle: GoogleFonts.inter(color: AppTheme.textMuted, fontSize: 13),
                  filled: true,
                  fillColor: AppTheme.midnightBackground,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppTheme.midnightBorder),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppTheme.midnightBorder),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.goldAccent,
                  foregroundColor: AppTheme.midnightBackground,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _isSubmitting ? null : _submitReview,
                child: _isSubmitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(
                        'Submit Review & Done',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
              const SizedBox(height: 6),
              TextButton(
                onPressed: widget.onDismiss,
                child: Text(
                  'Skip for now',
                  style: GoogleFonts.inter(fontSize: 13, color: AppTheme.textMuted),
                ),
              ),
            ] else
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.goldAccent,
                  foregroundColor: AppTheme.midnightBackground,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: widget.onDismiss,
                child: Text(
                  'Done',
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryRow({
    required String label,
    required String value,
    required IconData icon,
    Color? valueColor,
    bool isBold = false,
  }) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppTheme.textSecondary),
        const SizedBox(width: 8),
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 13,
            color: AppTheme.textSecondary,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
            color: valueColor ?? AppTheme.textPrimary,
          ),
        ),
      ],
    );
  }
}
