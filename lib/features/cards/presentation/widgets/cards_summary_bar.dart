import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smart_runner/core/localization/l10n_extension.dart';
import 'package:smart_runner/core/theme/app_spacing.dart';
import 'package:smart_runner/features/cards/presentation/cubit/cards_cubit.dart';
import 'package:smart_runner/features/cards/presentation/cubit/cards_state.dart';

/// Database count for cards in custody. Nothing is derived or estimated in the
/// presentation layer.
class CardsSummaryBar extends StatelessWidget {
  const CardsSummaryBar({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocBuilder<CardsCubit, CardsState>(
      buildWhen: (p, c) => p.counts != c.counts,
      builder: (context, state) {
        final counts = state.counts;
        return Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            AppSpacing.xs,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.md12,
              ),
              child: _CountItem(
                label: l10n.cardsSummaryInCustody,
                value: counts?.inCustody,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CountItem extends StatelessWidget {
  const _CountItem({required this.label, required this.value});

  final String label;
  final int? value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final largeText = MediaQuery.textScalerOf(context).scale(1) >= 1.3;
    final labelText = Text(
      label,
      style: theme.textTheme.bodyMedium?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
    final valueText = Text(
      value?.toString() ?? '—',
      style: theme.textTheme.titleMedium,
    );

    return Semantics(
      label: '$label: ${value ?? ''}',
      excludeSemantics: true,
      child: largeText
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                labelText,
                const SizedBox(height: AppSpacing.xs),
                valueText,
              ],
            )
          : Row(
              children: [
                Expanded(child: labelText),
                const SizedBox(width: AppSpacing.sm),
                valueText,
              ],
            ),
    );
  }
}
