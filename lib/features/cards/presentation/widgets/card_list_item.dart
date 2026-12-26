import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:smart_runner/core/domain/follow_up_time.dart';
import 'package:smart_runner/core/localization/l10n_extension.dart';
import 'package:smart_runner/core/theme/app_spacing.dart';
import 'package:smart_runner/features/cards/domain/entities/card_summary.dart';

/// One scannable row of the Cards list. Status is always conveyed by an icon
/// and text, never by colour alone.
class CardListItem extends StatelessWidget {
  const CardListItem({
    required this.card,
    required this.onTap,
    this.isSelectable = false,
    this.isSelected = false,
    this.onSelectionChanged,
    super.key,
  });

  final CardSummary card;
  final VoidCallback onTap;
  final bool isSelectable;
  final bool isSelected;
  final ValueChanged<bool>? onSelectionChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isMissing = card.custodyStatus == CustodyStatus.notInLatestFile;
    final address = card.localAddress ?? card.companyAddress;
    final name = card.customerName?.trim();

    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: isSelected
            ? BorderSide(color: scheme.primary, width: 2)
            : isMissing
            ? BorderSide(color: scheme.tertiary, width: 1.5)
            : BorderSide.none,
      ),
      color: isSelected ? scheme.primaryContainer : null,
      child: InkWell(
        onTap: onTap,
        onLongPress: isSelectable && onSelectionChanged != null
            ? () => onSelectionChanged!(!isSelected)
            : null,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isSelectable)
                    Semantics(
                      label: l10n.cardsSelectCard(card.zip5),
                      child: Checkbox(
                        value: isSelected,
                        onChanged: onSelectionChanged == null
                            ? null
                            : (value) => onSelectionChanged!(value ?? false),
                      ),
                    ),
                  Expanded(
                    child: Text(
                      (name == null || name.isEmpty) ? l10n.cardNoName : name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    card.zip5,
                    textDirection: ui.TextDirection.ltr,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: scheme.primary,
                    ),
                  ),
                ],
              ),
              if (card.issueText != null && card.issueText!.trim().isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xs),
                  child: Text(
                    card.issueText!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 18,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (card.localAddress != null)
                            Text(
                              l10n.addressKindCorrected,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: scheme.primary,
                              ),
                            ),
                          Text(
                            (address == null || address.trim().isEmpty)
                                ? l10n.cardNoAddress
                                : address,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    if (isMissing)
                      _Badge(
                        icon: Icons.warning_amber_rounded,
                        label: l10n.custodyNotInLatestFile,
                        background: scheme.tertiaryContainer,
                        foreground: scheme.onTertiaryContainer,
                      ),
                    if (card.isUrgent)
                      _Badge(
                        icon: Icons.priority_high,
                        label: l10n.badgeUrgent,
                        background: scheme.errorContainer,
                        foreground: scheme.onErrorContainer,
                      ),
                    if (card.destination == DeliveryDestination.bankBranch)
                      _Badge(
                        icon: Icons.account_balance_outlined,
                        label: l10n.destinationBankBranch,
                        background: scheme.secondaryContainer,
                        foreground: scheme.onSecondaryContainer,
                      ),
                    if (card.origin == CardOrigin.manual)
                      _Badge(
                        icon: Icons.edit_note,
                        label: l10n.originManual,
                        background: scheme.surfaceContainerHighest,
                        foreground: scheme.onSurfaceVariant,
                      ),
                    if (card.importedStatus != null &&
                        card.importedStatus!.trim().isNotEmpty)
                      _Badge(
                        icon: Icons.cloud_download_outlined,
                        label:
                            '${l10n.cardImportedStatus}: ${card.importedStatus}',
                        background: scheme.surfaceContainerHighest,
                        foreground: scheme.onSurfaceVariant,
                      ),
                  ],
                ),
              ),
              if (card.followUp != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: _FollowUpIndicator(followUp: card.followUp!),
                ),
              if (card.finalDateRaw != null &&
                  card.finalDateRaw!.trim().isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: Text(
                    l10n.cardFinalDate(card.finalDateRaw!),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FollowUpIndicator extends StatelessWidget {
  const _FollowUpIndicator({required this.followUp});

  final CardFollowUpSummary followUp;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final locale = l10n.localeName;
    final date = DateFormat.yMMMd(locale).format(followUp.dueAt);
    final time = DateFormat.jm(locale).format(followUp.dueAt);

    final (label, icon, background, foreground) = switch (followUp.category) {
      FollowUpTimeCategory.overdue => (
        l10n.cardsFollowUpOverdue,
        Icons.notification_important_outlined,
        scheme.errorContainer,
        scheme.onErrorContainer,
      ),
      FollowUpTimeCategory.today => (
        l10n.cardsFollowUpToday,
        Icons.today_outlined,
        scheme.secondaryContainer,
        scheme.onSecondaryContainer,
      ),
      FollowUpTimeCategory.upcoming => (
        l10n.cardsFollowUpUpcoming,
        Icons.event_outlined,
        scheme.surfaceContainerHighest,
        scheme.onSurfaceVariant,
      ),
      FollowUpTimeCategory.none => (
        '',
        Icons.event_outlined,
        scheme.surfaceContainerHighest,
        scheme.onSurfaceVariant,
      ),
    };

    final dueText = followUp.category == FollowUpTimeCategory.upcoming
        ? date
        : followUp.category == FollowUpTimeCategory.today
        ? time
        : l10n.cardsFollowUpDueDateTime(date, time);
    final title = followUp.title?.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 280),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 14, color: foreground),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Text(
                      '$label · $dueText',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: foreground,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (title != null && title.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
  });

  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 280),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: foreground),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.labelSmall?.copyWith(color: foreground),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
