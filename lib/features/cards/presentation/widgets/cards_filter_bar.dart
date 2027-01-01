import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:smart_runner/core/localization/l10n_extension.dart';
import 'package:smart_runner/core/theme/app_spacing.dart';
import 'package:smart_runner/features/cards/domain/entities/cards_query.dart';
import 'package:smart_runner/features/cards/presentation/cubit/cards_cubit.dart';
import 'package:smart_runner/features/cards/presentation/cubit/cards_state.dart';

/// Filter action shown beside the search field.
class CardsFilterButton extends StatelessWidget {
  const CardsFilterButton({required this.onReset, super.key});

  /// Clears the search field and every filter.
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocBuilder<CardsCubit, CardsState>(
      buildWhen: (p, c) =>
          p.query.destination != c.query.destination ||
          p.query.followUpFilter != c.query.followUpFilter,
      builder: (context, state) {
        final query = state.query;
        final hasAdditionalFilters =
            query.destination != null ||
            query.followUpFilter != CardFollowUpFilter.all;
        return IconButton(
          tooltip: l10n.cardsMoreFilters,
          color: hasAdditionalFilters
              ? Theme.of(context).colorScheme.primary
              : null,
          onPressed: () => _showAdditionalFilters(context, onReset),
          icon: const Icon(Icons.filter_list),
        );
      },
    );
  }
}

class CardsFilterBar extends StatelessWidget {
  const CardsFilterBar({required this.onReset, super.key});

  /// Clears the search field and every filter.
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<CardsCubit>();
    return BlocBuilder<CardsCubit, CardsState>(
      buildWhen: (p, c) =>
          p.query.custodyFilter != c.query.custodyFilter ||
          p.query.destination != c.query.destination ||
          p.query.followUpFilter != c.query.followUpFilter ||
          p.query.bankFilter != c.query.bankFilter ||
          p.query.sortOrder != c.query.sortOrder ||
          p.query.hasActiveReset != c.query.hasActiveReset ||
          p.bankOptions != c.bankOptions,
      builder: (context, state) {
        final query = state.query;
        final bankOptions = state.bankOptions;
        final selectedBank = query.bankFilter;

        return Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            AppSpacing.xs,
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                FilterChip(
                  visualDensity: VisualDensity.compact,
                  label: Text(l10n.cardsSortNewest),
                  selected: query.sortOrder == CardsSortOrder.newest,
                  onSelected: (_) => cubit.toggleNewestSort(),
                ),
                const SizedBox(width: AppSpacing.xs),
                ChoiceChip(
                  visualDensity: VisualDensity.compact,
                  label: Text(l10n.filterAll),
                  selected: selectedBank == null,
                  onSelected: (_) => cubit.setBankFilter(null),
                ),
                for (final bank in bankOptions.banks) ...[
                  const SizedBox(width: AppSpacing.xs),
                  ChoiceChip(
                    visualDensity: VisualDensity.compact,
                    label: Text(bank),
                    selected: selectedBank == CardsBankFilter.bank(bank),
                    onSelected: (_) =>
                        cubit.toggleBankFilter(CardsBankFilter.bank(bank)),
                  ),
                ],
                if (bankOptions.hasUnspecified) ...[
                  const SizedBox(width: AppSpacing.xs),
                  ChoiceChip(
                    visualDensity: VisualDensity.compact,
                    label: Text(l10n.cardsBankUnspecified),
                    selected:
                        selectedBank == const CardsBankFilter.unspecified(),
                    onSelected: (_) => cubit.toggleBankFilter(
                      const CardsBankFilter.unspecified(),
                    ),
                  ),
                ],
                if (query.hasActiveReset) ...[
                  const SizedBox(width: AppSpacing.xs),
                  TextButton(
                    onPressed: onReset,
                    child: Text(l10n.cardsResetFilters),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

void _showAdditionalFilters(BuildContext context, VoidCallback onReset) {
  final l10n = context.l10n;
  final cubit = context.read<CardsCubit>();
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => BlocProvider.value(
      value: cubit,
      child: BlocBuilder<CardsCubit, CardsState>(
        builder: (sheetContext, state) {
          final query = state.query;
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.cardsMoreFilters,
                          style: Theme.of(sheetContext).textTheme.titleMedium,
                        ),
                      ),
                      IconButton(
                        tooltip: MaterialLocalizations.of(
                          sheetContext,
                        ).closeButtonTooltip,
                        onPressed: () => Navigator.of(sheetContext).pop(),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    children: [
                      FilterChip(
                        visualDensity: VisualDensity.compact,
                        label: Text(l10n.destinationCustomer),
                        selected:
                            query.destination == DeliveryDestination.customer,
                        onSelected: (_) => cubit.toggleDestination(
                          DeliveryDestination.customer,
                        ),
                      ),
                      FilterChip(
                        visualDensity: VisualDensity.compact,
                        label: Text(l10n.destinationBankBranch),
                        selected:
                            query.destination == DeliveryDestination.bankBranch,
                        onSelected: (_) => cubit.toggleDestination(
                          DeliveryDestination.bankBranch,
                        ),
                      ),
                      ChoiceChip(
                        visualDensity: VisualDensity.compact,
                        label: Text(l10n.filterAll),
                        selected:
                            query.followUpFilter == CardFollowUpFilter.all,
                        onSelected: (_) =>
                            cubit.setFollowUpFilter(CardFollowUpFilter.all),
                      ),
                      ChoiceChip(
                        visualDensity: VisualDensity.compact,
                        label: Text(l10n.cardsFilterHasFollowUp),
                        selected:
                            query.followUpFilter ==
                            CardFollowUpFilter.hasPending,
                        onSelected: (_) => cubit.setFollowUpFilter(
                          CardFollowUpFilter.hasPending,
                        ),
                      ),
                      ChoiceChip(
                        visualDensity: VisualDensity.compact,
                        label: Text(l10n.cardsFilterOverdue),
                        selected:
                            query.followUpFilter == CardFollowUpFilter.overdue,
                        onSelected: (_) =>
                            cubit.setFollowUpFilter(CardFollowUpFilter.overdue),
                      ),
                      ChoiceChip(
                        visualDensity: VisualDensity.compact,
                        label: Text(l10n.cardsFilterDueToday),
                        selected:
                            query.followUpFilter == CardFollowUpFilter.dueToday,
                        onSelected: (_) => cubit.setFollowUpFilter(
                          CardFollowUpFilter.dueToday,
                        ),
                      ),
                    ],
                  ),
                  if (query.hasActiveReset)
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton.icon(
                        onPressed: onReset,
                        icon: const Icon(Icons.filter_alt_off_outlined),
                        label: Text(l10n.cardsResetFilters),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    ),
  );
}
