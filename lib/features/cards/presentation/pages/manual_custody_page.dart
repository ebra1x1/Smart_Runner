import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:smart_runner/core/localization/l10n_extension.dart';
import 'package:smart_runner/core/theme/app_spacing.dart';
import 'package:smart_runner/features/cards/domain/entities/manual_custody.dart';
import 'package:smart_runner/features/cards/domain/repositories/manual_custody_repository.dart';
import 'package:smart_runner/features/cards/presentation/cubit/manual_custody_cubit.dart';
import 'package:smart_runner/features/cards/presentation/cubit/manual_custody_state.dart';
import 'package:smart_runner/features/cards/presentation/labels/card_labels.dart';

/// Immediate, local-only custody adjustments outside the daily Excel snapshot:
/// add a manually held card (IN), remove from local custody (OUT), or restore a
/// previously Removed card. Never claims an official company/bank operation.
///
/// [runnerCode] is the configured distributor code, auto-detected from
/// Settings by the app wiring. Manual IN is blocked without it.
class ManualCustodyPage extends StatelessWidget {
  const ManualCustodyPage({
    required this.repository,
    required this.runnerCode,
    super.key,
  });

  final ManualCustodyRepository repository;
  final String? runnerCode;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ManualCustodyCubit>(
      create: (_) => ManualCustodyCubit(repository: repository),
      child: _ManualCustodyView(runnerCode: runnerCode),
    );
  }
}

class _ManualCustodyView extends StatefulWidget {
  const _ManualCustodyView({required this.runnerCode});

  final String? runnerCode;

  @override
  State<_ManualCustodyView> createState() => _ManualCustodyViewState();
}

class _ManualCustodyViewState extends State<_ManualCustodyView> {
  final _zipController = TextEditingController();
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();

  @override
  void dispose() {
    _zipController.dispose();
    _nameController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  String? get _runnerCode =>
      widget.runnerCode == null || widget.runnerCode!.trim().isEmpty
          ? null
          : widget.runnerCode!.trim();

  Future<void> _pickDate(
    BuildContext context,
    ManualCustodyCubit cubit,
    DateTime selected,
  ) async {
    final today = cubit.today;
    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime(today.year - 5, 1, 1),
      lastDate: today,
      initialDate: selected.isAfter(today) ? today : selected,
    );
    if (picked != null && context.mounted) {
      cubit.setCustodyStart(picked);
    }
  }

  Future<void> _confirmApply(
    BuildContext context,
    ManualCustodyCubit cubit,
  ) async {
    final l10n = context.l10n;
    final count = cubit.state.preview?.eligibleCount ?? 0;
    if (count == 0) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.manualCustodyConfirmTitle),
        content: Text(l10n.manualCustodyConfirmMessage(count)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.notesCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.manualCustodyApply),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await cubit.apply(runnerCode: _runnerCode ?? '');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.titleManualCustody)),
      body: BlocBuilder<ManualCustodyCubit, ManualCustodyState>(
        builder: (context, state) {
          final cubit = context.read<ManualCustodyCubit>();
          final runner = _runnerCode;
          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  _LocalOnlyNotice(message: l10n.manualCustodyLocalOnly),
                  const SizedBox(height: AppSpacing.md),
                  SegmentedButton<ManualCustodyAction>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(
                        value: ManualCustodyAction.addToCustody,
                        label: Text(l10n.manualCustodyActionIn),
                      ),
                      ButtonSegment(
                        value: ManualCustodyAction.removeFromCustody,
                        label: Text(l10n.manualCustodyActionOut),
                      ),
                      ButtonSegment(
                        value: ManualCustodyAction.restoreRemoved,
                        label: Text(l10n.manualCustodyActionRestore),
                      ),
                    ],
                    selected: {state.action},
                    onSelectionChanged: (selection) =>
                        cubit.setAction(selection.first),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (state.isAddToCustody) ...[
                    _AddCardFormFields(
                      state: state,
                      cubit: cubit,
                      zipController: _zipController,
                      nameController: _nameController,
                      addressController: _addressController,
                      runnerCode: runner,
                      onPickDate: () =>
                          _pickDate(context, cubit, state.custodyStart),
                    ),
                  ] else ...[
                    TextField(
                      controller: _zipController,
                      onChanged: cubit.setZip5Input,
                      minLines: 1,
                      maxLines: 6,
                      keyboardType: TextInputType.multiline,
                      textInputAction: TextInputAction.newline,
                      textDirection: TextDirection.ltr,
                      autocorrect: false,
                      enableSuggestions: false,
                      decoration: InputDecoration(
                        labelText: l10n.manualCustodyZipLabel,
                        hintText: l10n.manualCustodyZipHint,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ],
                  if (state.status == ManualCustodyStatus.validationError)
                    _ErrorText(
                      message: l10n.manualCustodyValidationMessage(
                        state.validationReason!,
                      ),
                    ),
                  if (state.status == ManualCustodyStatus.failure)
                    _ErrorText(message: l10n.manualCustodyFailure),
                  const SizedBox(height: AppSpacing.md),
                  FilledButton.tonal(
                    onPressed: state.canReview
                        ? () => cubit.review(runnerCode: _runnerCode ?? '')
                        : null,
                    child: state.status == ManualCustodyStatus.previewing
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(l10n.manualCustodyReview),
                  ),
                  if (state.preview != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    _PreviewSection(
                      preview: state.preview!,
                      canApply: state.canApply,
                      isCommitting:
                          state.status == ManualCustodyStatus.committing,
                      onApply: () => _confirmApply(context, cubit),
                    ),
                  ],
                  if (state.status == ManualCustodyStatus.success &&
                      state.result != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    _ResultSection(
                      result: state.result!,
                      onDone: () => Navigator.of(context).pop(),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _AddCardFormFields extends StatelessWidget {
  const _AddCardFormFields({
    required this.state,
    required this.cubit,
    required this.zipController,
    required this.nameController,
    required this.addressController,
    required this.runnerCode,
    required this.onPickDate,
  });

  final ManualCustodyState state;
  final ManualCustodyCubit cubit;
  final TextEditingController zipController;
  final TextEditingController nameController;
  final TextEditingController addressController;
  final String? runnerCode;
  final VoidCallback onPickDate;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: zipController,
          onChanged: cubit.setZip5Input,
          textDirection: TextDirection.ltr,
          autocorrect: false,
          enableSuggestions: false,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: l10n.labelZip5,
            hintText: l10n.manualCustodyZipHint,
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          controller: nameController,
          onChanged: cubit.setCustomerName,
          decoration: InputDecoration(
            labelText: l10n.manualCustodyCustomerNameLabel,
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        DropdownButtonFormField<CardType>(
          initialValue: state.cardType,
          decoration: InputDecoration(
            labelText: l10n.manualCustodyCardTypeLabel,
            border: const OutlineInputBorder(),
          ),
          items: CardType.values
              .map(
                (value) => DropdownMenuItem(
                  value: value,
                  child: Text(l10n.cardTypeLabel(value)),
                ),
              )
              .toList(),
          onChanged: (value) => cubit.setCardType(value),
        ),
        const SizedBox(height: AppSpacing.sm),
        DropdownButtonFormField<DeliveryDestination>(
          initialValue: state.destination,
          decoration: InputDecoration(
            labelText: l10n.labelDestination,
            border: const OutlineInputBorder(),
          ),
          items: DeliveryDestination.values
              .map(
                (value) => DropdownMenuItem(
                  value: value,
                  child: Text(l10n.destinationLabel(value)),
                ),
              )
              .toList(),
          onChanged: (value) {
            if (value != null) cubit.setDestination(value);
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          controller: addressController,
          onChanged: cubit.setAddress,
          minLines: 1,
          maxLines: 3,
          decoration: InputDecoration(
            labelText: l10n.manualCustodyAddressOptional,
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(child: Text(l10n.manualCustodyStartDate)),
            OutlinedButton.icon(
              onPressed: onPickDate,
              icon: const Icon(Icons.calendar_today_outlined),
              label: Text(formatDate(state.custodyStart)),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(child: Text(l10n.labelRunner)),
            Flexible(
              child: Text(
                runnerCode ?? l10n.importNotConfigured,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: runnerCode == null
                      ? Theme.of(context).colorScheme.error
                      : null,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _LocalOnlyNotice extends StatelessWidget {
  const _LocalOnlyNotice({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.info_outline,
              size: 18,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
  }
}

class _ErrorText extends StatelessWidget {
  const _ErrorText({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Text(
        message,
        style: TextStyle(color: Theme.of(context).colorScheme.error),
      ),
    );
  }
}

class _PreviewSection extends StatelessWidget {
  const _PreviewSection({
    required this.preview,
    required this.canApply,
    required this.isCommitting,
    required this.onApply,
  });

  final ManualCustodyPreview preview;
  final bool canApply;
  final bool isCommitting;
  final VoidCallback onApply;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.manualCustodyReviewTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(l10n.manualCustodyEligibleCount(preview.eligibleCount)),
            Text(l10n.manualCustodyInvalidCount(preview.invalidCount)),
            Text(l10n.manualCustodySkippedCount(preview.skippedCount)),
            if (!canApply && !isCommitting) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                l10n.manualCustodyNoEligible,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            for (final item in preview.items) _ManualCustodyItemRow(item: item),
            if (canApply) ...[
              const SizedBox(height: AppSpacing.sm),
              FilledButton(
                onPressed: isCommitting ? null : onApply,
                child: isCommitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(l10n.manualCustodyApply),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ResultSection extends StatelessWidget {
  const _ResultSection({required this.result, required this.onDone});

  final ManualCustodyResult result;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final applied = result.items
        .where((item) => item.status.isEligible)
        .toList(growable: false);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.manualCustodyResultTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(l10n.manualCustodyAppliedCount(result.appliedCount)),
            const SizedBox(height: AppSpacing.sm),
            for (final item in applied) _ManualCustodyItemRow(item: item),
            const SizedBox(height: AppSpacing.sm),
            FilledButton.tonal(
              onPressed: onDone,
              child: Text(l10n.manualCustodyDone),
            ),
          ],
        ),
      ),
    );
  }
}

class _ManualCustodyItemRow extends StatelessWidget {
  const _ManualCustodyItemRow({required this.item});

  final ManualCustodyItem item;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              item.rawZip5,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              l10n.manualCustodyStatusLabel(item.status),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}
