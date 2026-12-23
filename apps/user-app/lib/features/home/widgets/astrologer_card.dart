import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../chat/models/expert_presence_model.dart';

/// Custom astrologer discovery card with clear action priority:
/// Chat is primary (burnished gold); Audio & Video are subordinate pills.
class AstrologerCard extends StatelessWidget {
  final ExpertWithPresence expert;
  final VoidCallback onTapProfile;
  final VoidCallback? onStartChat;
  final VoidCallback? onStartAudio;
  final VoidCallback? onStartVideo;

  const AstrologerCard({
    super.key,
    required this.expert,
    required this.onTapProfile,
    this.onStartChat,
    this.onStartAudio,
    this.onStartVideo,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isOnline = expert.presenceStatus == 'ONLINE';
    final isBusy = expert.presenceStatus == 'BUSY';

    final statusColor = isOnline
        ? AppTheme.success
        : (isBusy ? AppTheme.warning : AppTheme.textMuted);
    final statusLabel = isOnline ? 'ONLINE' : (isBusy ? 'IN SESSION' : 'OFFLINE');
    final statusIcon = isOnline
        ? Icons.circle
        : (isBusy ? Icons.schedule : Icons.nightlight_round);

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.lg),
      decoration: BoxDecoration(
        gradient: AppDecorations.cardGradient,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(
          color: isOnline
              ? AppTheme.goldAccent.withValues(alpha: 0.34)
              : AppTheme.midnightBorder,
        ),
        boxShadow: AppDecorations.cardShadow,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        onTap: onTapProfile,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Identity Row
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(2.5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: statusColor.withValues(alpha: 0.75),
                        width: 1.5,
                      ),
                    ),
                    child: CircleAvatar(
                      radius: 26,
                      backgroundColor: AppTheme.midnightElevated,
                      child: Text(
                        expert.name.isNotEmpty ? expert.name[0].toUpperCase() : 'A',
                        style: textTheme.headlineSmall?.copyWith(
                          color: AppTheme.goldLight,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                expert.name,
                                style: textTheme.titleLarge,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            // Rating Pill
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.sm,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.goldAccent.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(AppRadius.sm),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.star_rounded, size: 14, color: AppTheme.goldLight),
                                  const SizedBox(width: 3),
                                  Text(
                                    '${expert.rating.toStringAsFixed(1)} (${expert.totalReviews})',
                                    style: textTheme.labelSmall?.copyWith(
                                      color: AppTheme.goldLight,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          '${expert.experienceYears} yrs exp • ${expert.expertise.take(2).join(' • ')}',
                          style: textTheme.bodyMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Row(
                          children: [
                            Icon(statusIcon, size: 9, color: statusColor),
                            const SizedBox(width: 5),
                            Text(
                              statusLabel,
                              style: textTheme.labelSmall?.copyWith(
                                color: statusColor,
                                fontSize: 10,
                              ),
                            ),
                            if (expert.languages.isNotEmpty) ...[
                              Text('  •  ', style: textTheme.bodySmall),
                              Expanded(
                                child: Text(
                                  expert.languages.join(', '),
                                  style: textTheme.bodySmall,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),

              // Action Bar: Primary Chat CTA + Subordinate Audio/Video Pills
              Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isOnline ? AppTheme.goldAccent : AppTheme.midnightElevated,
                        foregroundColor: isOnline ? AppTheme.midnightBackground : AppTheme.textMuted,
                        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                      ),
                      onPressed: isOnline ? onStartChat : null,
                      icon: const Icon(Icons.chat_bubble_rounded, size: 15),
                      label: Text(
                        isOnline
                            ? 'Chat ₹${expert.chatRateInRupees.toStringAsFixed(0)}/m'
                            : (isBusy ? 'Busy' : 'Offline'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    flex: 3,
                    child: _SecondaryCallButton(
                      icon: Icons.call_outlined,
                      label: '₹${expert.callRateInRupees.toStringAsFixed(0)}',
                      enabled: isOnline,
                      onTap: onStartAudio,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    flex: 3,
                    child: _SecondaryCallButton(
                      icon: Icons.videocam_outlined,
                      label: '₹${expert.videoRateInRupees.toStringAsFixed(0)}',
                      enabled: isOnline,
                      onTap: onStartVideo,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SecondaryCallButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool enabled;
  final VoidCallback? onTap;

  const _SecondaryCallButton({
    required this.icon,
    required this.label,
    required this.enabled,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = enabled ? AppTheme.textPrimary : AppTheme.textMuted;
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        backgroundColor: AppTheme.midnightSurface,
        side: BorderSide(
          color: enabled ? AppTheme.midnightBorder : AppTheme.midnightBorder.withValues(alpha: 0.4),
        ),
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
      onPressed: enabled ? onTap : null,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 15, color: enabled ? AppTheme.goldLight : AppTheme.textMuted),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
