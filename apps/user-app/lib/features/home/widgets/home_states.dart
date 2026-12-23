import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';

/// Skeleton loading cards matching the AstrologerCard layout structure.
class AstrologerLoadingSkeleton extends StatelessWidget {
  const AstrologerLoadingSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(3, (index) {
        return Container(
          margin: const EdgeInsets.only(bottom: AppSpacing.lg),
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: AppTheme.midnightCard.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(color: AppTheme.midnightBorder.withValues(alpha: 0.6)),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: const BoxDecoration(
                      color: AppTheme.midnightElevated,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _bar(width: 150, height: 16),
                        const SizedBox(height: AppSpacing.sm),
                        _bar(width: 210, height: 12),
                        const SizedBox(height: AppSpacing.xs),
                        _bar(width: 110, height: 10),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(flex: 5, child: _bar(width: double.infinity, height: 38)),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(flex: 3, child: _bar(width: double.infinity, height: 38)),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(flex: 3, child: _bar(width: double.infinity, height: 38)),
                ],
              ),
            ],
          ),
        );
      }),
    );
  }

  Widget _bar({required double width, required double height}) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppTheme.midnightElevated,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
    );
  }
}

/// Designed empty / filtered-empty / error state card with one clear recovery action.
class DiscoveryStateCard extends StatelessWidget {
  final IconData icon;
  final Color accentColor;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  const DiscoveryStateCard({
    super.key,
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        gradient: AppDecorations.cardGradient,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: accentColor.withValues(alpha: 0.35)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 30, color: accentColor),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            title,
            textAlign: TextAlign.center,
            style: textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            message,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.lg),
          ElevatedButton(
            onPressed: onAction,
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }
}
