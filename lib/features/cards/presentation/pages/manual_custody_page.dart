import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:smart_runner/core/localization/l10n_extension.dart';
import 'package:smart_runner/core/theme/app_spacing.dart';
import 'package:smart_runner/features/cards/domain/entities/manual_custody.dart';
import 'package:smart_runner/features/cards/domain/repositories/manual_custody_repository.dart';
import 'package:smart_runner/features/cards/domain/usecases/parse_manual_custody_input.dart';
import 'package:smart_runner/features/cards/domain/usecases/validate_manual_card_input.dart';
import 'package:smart_runner/features/cards/presentation/cubit/manual_custody_cubit.dart';
import 'package:smart_runner/features/cards/presentation/cubit/manual_custody_state.dart';
import 'package:smart_runner/features/cards/presentation/labels/card_labels.dart';

const String _addNewLookupSentinel = '__smart_runner_add_new_lookup__';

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
      create: (_) => ManualCustodyCubit(repository: repository)..loadLookups(),
      child: _ManualCustodyView(runnerCode: runnerCode),
    );
  }
}

class _UpperCaseAlphaNumFormatter extends TextInputFormatter {
  static final RegExp _allowed = RegExp(r'[A-Za-z0-9]');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final buffer = StringBuffer();
    for (final match in _allowed.allMatches(newValue.text)) {
      buffer.write(match.group(0)!.toUpperCase());
    }
    final filtered = buffer.toString();
    final truncated = filtered.length > 5 ? filtered.substring(0, 5) : filtered;
    return TextEditingValue(
      text: truncated,
      selection: TextSelection.collapsed(offset: truncated.length),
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
  final _bulkZipController = TextEditingController();
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final List<TextEditingController> _phoneControllers = [
    TextEditingController(),
  ];
  bool _restoreOfferDialogOpen = false;

  @override
  void dispose() {
    _zipController.dispose();
    _bulkZipController.dispose();
    _nameController.dispose();
    _addressController.dispose();
    for (final controller in _phoneControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _syncPhoneControllers(List<String> phones) {
    while (_phoneControllers.length < phones.length) {
      _phoneControllers.add(TextEditingController());
    }
    while (_phoneControllers.length > phones.length) {
      _phoneControllers.removeLast().dispose();
    }
    for (var i = 0; i < phones.length; i++) {
      final controller = _phoneControllers[i];
      if (controller.text != phones[i]) {
        controller.value = TextEditingValue(
          text: phones[i],
          selection: TextSelection.collapsed(offset: phones[i].length),
        );
      }
    }
  }

  String? get _runnerCode =>
      widget.runnerCode == null || widget.runnerCode!.trim().isEmpty
      ? null
      : widget.runnerCode!.trim();

  void _clearAddFormControllers() {
    _zipController.clear();
    _nameController.clear();
    _addressController.clear();
  }

  Future<void> _pickFirstDay(
    BuildContext context,
    ManualCustodyCubit cubit,
    DateTime? selected,
  ) async {
    final today = cubit.today;
    final initial = selected == null || selected.isAfter(today)
        ? today
        : selected;
    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime(today.year - 10, 1, 1),
      lastDate: today,
      initialDate: initial,
    );
    if (picked != null && context.mounted) {
      cubit.setFirstDay(picked);
    }
  }

  Future<void> _pickSorDate(
    BuildContext context,
    ManualCustodyCubit cubit,
    DateTime selected,
    DateTime? firstDay,
  ) async {
    final today = cubit.today;
    final minDate = firstDay ?? DateTime(today.year - 10, 1, 1);
    final effectiveMin = minDate.isAfter(today) ? today : minDate;
    var initial = selected;
    if (initial.isBefore(effectiveMin)) initial = effectiveMin;
    if (initial.isAfter(today)) initial = today;
    final picked = await showDatePicker(
      context: context,
      firstDate: effectiveMin,
      lastDate: today,
      initialDate: initial,
    );
    if (picked != null && context.mounted) {
      cubit.setCustodyStart(picked);
    }
  }

  Future<void> _pickFinalDate(
    BuildContext context,
    ManualCustodyCubit cubit,
    DateTime? selected,
  ) async {
    final today = cubit.today;
    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime(today.year - 10, 1, 1),
      lastDate: DateTime(today.year + 10, 12, 31),
      initialDate: selected ?? today,
    );
    if (picked != null && context.mounted) {
      cubit.setFinalDate(picked);
    }
  }

  Future<void> _pickAppointmentDate(
    BuildContext context,
    ManualCustodyCubit cubit,
    DateTime? selected,
  ) async {
    final today = cubit.today;
    final firstDate = DateTime(today.year - 1, 1, 1);
    final lastDate = DateTime(today.year + 10, 12, 31);
    var initialDate = selected ?? today;
    if (initialDate.isBefore(firstDate)) initialDate = firstDate;
    if (initialDate.isAfter(lastDate)) initialDate = lastDate;
    final picked = await showDatePicker(
      context: context,
      firstDate: firstDate,
      lastDate: lastDate,
      initialDate: initialDate,
    );
    if (picked != null && context.mounted) {
      cubit.setAppointmentDate(picked);
    }
  }

  Future<void> _showRestoreOfferDialog(
    BuildContext context,
    ManualCustodyCubit cubit,
  ) async {
    final l10n = context.l10n;
    final restore = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.manualCustodyRestoreOfferTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.manualCustodyRestoreOfferMessage),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.manualCustodyRestoreOfferLocalOnly,
              style: Theme.of(dialogContext).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.manualCustodyRestoreOfferDecline),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.manualCustodyRestoreOfferConfirm),
          ),
        ],
      ),
    );
    if (cubit.isClosed) return;
    if (restore == true) {
      await cubit.confirmRestore();
    } else {
      cubit.declineRestore();
    }
  }

  Future<void> _showAddLookupDialog(
    BuildContext context, {
    required String title,
    required Future<ManualCustodyValidationReason?> Function(String name)
    onSubmit,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) =>
          _AddLookupDialog(title: title, onSubmit: onSubmit),
    );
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
      body: BlocConsumer<ManualCustodyCubit, ManualCustodyState>(
        listener: (context, state) {
          if (state.action == ManualCustodyAction.addToCustody &&
              state.status == ManualCustodyStatus.success) {
            _clearAddFormControllers();
          }
          if (state.isAddToCustody &&
              state.restoreOfferZip5 != null &&
              !_restoreOfferDialogOpen) {
            _restoreOfferDialogOpen = true;
            _showRestoreOfferDialog(
              context,
              context.read<ManualCustodyCubit>(),
            ).whenComplete(() => _restoreOfferDialogOpen = false);
          }
        },
        builder: (context, state) {
          final cubit = context.read<ManualCustodyCubit>();
          final runner = _runnerCode;
          _syncPhoneControllers(state.phones);
          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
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
                    onSelectionChanged: state.isSaving
                        ? null
                        : (selection) => cubit.setAction(selection.first),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (state.isAddToCustody) ...[
                    _AddCardFormFields(
                      state: state,
                      cubit: cubit,
                      zipController: _zipController,
                      nameController: _nameController,
                      addressController: _addressController,
                      phoneControllers: _phoneControllers,
                      runnerCode: runner,
                      onAddBankName: () => _showAddLookupDialog(
                        context,
                        title: l10n.manualCustodyAddBankTitle,
                        onSubmit: cubit.addBankName,
                      ),
                      onAddCardType: () => _showAddLookupDialog(
                        context,
                        title: l10n.manualCustodyAddCardTypeTitle,
                        onSubmit: cubit.addCardType,
                      ),
                      onPickFirstDay: () =>
                          _pickFirstDay(context, cubit, state.firstDay),
                      onPickSorDate: () => _pickSorDate(
                        context,
                        cubit,
                        state.custodyStart,
                        state.firstDay,
                      ),
                      onPickFinalDate: () =>
                          _pickFinalDate(context, cubit, state.finalDate),
                      onPickAppointmentDate: () => _pickAppointmentDate(
                        context,
                        cubit,
                        state.appointmentDate,
                      ),
                    ),
                    if (state.status == ManualCustodyStatus.failure)
                      _ErrorText(message: l10n.manualCustodyFailure),
                    const SizedBox(height: AppSpacing.md),
                    FilledButton(
                      onPressed: state.canSave
                          ? () => cubit.save(runnerCode: _runnerCode ?? '')
                          : null,
                      child: state.isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(l10n.manualCustodySave),
                    ),
                  ] else ...[
                    TextField(
                      controller: _bulkZipController,
                      onChanged: cubit.setZip5Input,
                      minLines: 1,
                      maxLines: 6,
                      maxLength: manualCustodyBulkZipMaxChars,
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
                    if (state.status == ManualCustodyStatus.validationError &&
                        state.validationReason != null)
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

class _AddLookupDialog extends StatefulWidget {
  const _AddLookupDialog({required this.title, required this.onSubmit});

  final String title;
  final Future<ManualCustodyValidationReason?> Function(String name) onSubmit;

  @override
  State<_AddLookupDialog> createState() => _AddLookupDialogState();
}

class _AddLookupDialogState extends State<_AddLookupDialog> {
  final _controller = TextEditingController();
  ManualCustodyValidationReason? _error;
  bool _submitting = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    final issue = await widget.onSubmit(_controller.text);
    if (!mounted) return;
    if (issue == null) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _submitting = false;
        _error = issue;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        inputFormatters: [
          LengthLimitingTextInputFormatter(manualCustodyLookupNameMaxLength),
        ],
        textInputAction: TextInputAction.done,
        onChanged: (_) {
          if (_error != null) setState(() => _error = null);
        },
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          labelText: l10n.manualCustodyLookupNameLabel,
          border: const OutlineInputBorder(),
          errorText: _error == null
              ? null
              : l10n.manualCustodyValidationMessage(_error!),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.notesCancel),
        ),
        FilledButton(
          onPressed: _submitting ? null : _submit,
          child: Text(l10n.manualCustodySave),
        ),
      ],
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
    required this.phoneControllers,
    required this.runnerCode,
    required this.onAddBankName,
    required this.onAddCardType,
    required this.onPickFirstDay,
    required this.onPickSorDate,
    required this.onPickFinalDate,
    required this.onPickAppointmentDate,
  });

  final ManualCustodyState state;
  final ManualCustodyCubit cubit;
  final TextEditingController zipController;
  final TextEditingController nameController;
  final TextEditingController addressController;
  final List<TextEditingController> phoneControllers;
  final String? runnerCode;
  final VoidCallback onAddBankName;
  final VoidCallback onAddCardType;
  final VoidCallback onPickFirstDay;
  final VoidCallback onPickSorDate;
  final VoidCallback onPickFinalDate;
  final VoidCallback onPickAppointmentDate;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isBankBranch = state.destination == DeliveryDestination.bankBranch;
    String? errorText(ManualCardField field) {
      final reason = state.errorFor(field);
      return reason == null
          ? null
          : l10n.manualCustodyValidationMessage(reason);
    }

    String? phoneErrorText(int index) {
      final reason = state.errorFor(ManualCardField.phones);
      if (reason == null) return null;
      if (reason == ManualCustodyValidationReason.invalidPhone) {
        final phone = index < state.phones.length ? state.phones[index] : '';
        if (phone.trim().isNotEmpty && normalizeEgyptianPhone(phone) == null) {
          return l10n.manualCustodyValidationMessage(reason);
        }
        return null;
      }
      if (reason == ManualCustodyValidationReason.missingPhone ||
          reason == ManualCustodyValidationReason.tooManyPhones) {
        return index == phoneControllers.length - 1
            ? l10n.manualCustodyValidationMessage(reason)
            : null;
      }
      return null;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.lookupsLoadFailed) ...[
          _ErrorText(message: l10n.manualCustodyLookupsLoadFailed),
          const SizedBox(height: AppSpacing.sm),
        ],
        TextField(
          controller: zipController,
          enabled: !state.isSaving,
          onChanged: cubit.setZip5Input,
          textDirection: TextDirection.ltr,
          textCapitalization: TextCapitalization.characters,
          inputFormatters: [_UpperCaseAlphaNumFormatter()],
          autocorrect: false,
          enableSuggestions: false,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: l10n.labelZip5,
            hintText: l10n.manualCustodyZipHint,
            border: const OutlineInputBorder(),
            errorText: errorText(ManualCardField.zip5),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          controller: nameController,
          enabled: !state.isSaving,
          onChanged: cubit.setCustomerName,
          inputFormatters: [
            LengthLimitingTextInputFormatter(
              manualCustodyCustomerNameMaxLength,
            ),
          ],
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: l10n.manualCustodyCustomerNameLabel,
            border: const OutlineInputBorder(),
            errorText: errorText(ManualCardField.customerName),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        DropdownButtonFormField<String>(
          key: ValueKey('bank_${state.bankName}_${state.bankNames.length}'),
          initialValue: state.bankNames.contains(state.bankName)
              ? state.bankName
              : null,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: l10n.manualCustodyBankNameLabel,
            border: const OutlineInputBorder(),
            errorText: errorText(ManualCardField.bankName),
          ),
          items: [
            for (final name in state.bankNames)
              DropdownMenuItem<String>(value: name, child: Text(name)),
            DropdownMenuItem<String>(
              value: _addNewLookupSentinel,
              child: Row(
                children: [
                  const Icon(Icons.add, size: 18),
                  const SizedBox(width: AppSpacing.xs),
                  Text(l10n.manualCustodyAddNewOption),
                ],
              ),
            ),
          ],
          onChanged: state.isSaving
              ? null
              : (value) {
                  if (value == _addNewLookupSentinel) {
                    onAddBankName();
                  } else {
                    cubit.setBankName(value);
                  }
                },
        ),
        const SizedBox(height: AppSpacing.sm),
        DropdownButtonFormField<String>(
          key: ValueKey('cardType_${state.cardType}_${state.cardTypes.length}'),
          initialValue: state.cardTypes.contains(state.cardType)
              ? state.cardType
              : null,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: l10n.manualCustodyCardTypeLabel,
            border: const OutlineInputBorder(),
            errorText: errorText(ManualCardField.cardType),
          ),
          items: [
            for (final name in state.cardTypes)
              DropdownMenuItem<String>(value: name, child: Text(name)),
            DropdownMenuItem<String>(
              value: _addNewLookupSentinel,
              child: Row(
                children: [
                  const Icon(Icons.add, size: 18),
                  const SizedBox(width: AppSpacing.xs),
                  Text(l10n.manualCustodyAddNewOption),
                ],
              ),
            ),
          ],
          onChanged: state.isSaving
              ? null
              : (value) {
                  if (value == _addNewLookupSentinel) {
                    onAddCardType();
                  } else {
                    cubit.setCardType(value);
                  }
                },
        ),
        const SizedBox(height: AppSpacing.sm),
        DropdownButtonFormField<DeliveryDestination>(
          key: ValueKey('destination_${state.destination.name}'),
          initialValue: state.destination,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: l10n.labelDestination,
            border: const OutlineInputBorder(),
            errorText: errorText(ManualCardField.destination),
          ),
          items: DeliveryDestination.values
              .map(
                (value) => DropdownMenuItem(
                  value: value,
                  child: Text(l10n.destinationLabel(value)),
                ),
              )
              .toList(),
          onChanged: state.isSaving
              ? null
              : (value) {
                  if (value != null) cubit.setDestination(value);
                },
        ),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          controller: addressController,
          enabled: !state.isSaving,
          onChanged: cubit.setAddress,
          inputFormatters: [
            LengthLimitingTextInputFormatter(manualCustodyAddressMaxLength),
          ],
          minLines: 2,
          maxLines: 3,
          decoration: InputDecoration(
            labelText: isBankBranch
                ? l10n.manualCustodyAddressOptional
                : l10n.manualCustodyAddressLabel,
            border: const OutlineInputBorder(),
            errorText: errorText(ManualCardField.address),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        for (var i = 0; i < phoneControllers.length; i++) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  controller: phoneControllers[i],
                  enabled: !state.isSaving,
                  onChanged: (value) => cubit.updatePhone(i, value),
                  keyboardType: TextInputType.phone,
                  inputFormatters: [
                    LengthLimitingTextInputFormatter(25),
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9+\s\-()]')),
                  ],
                  textDirection: TextDirection.ltr,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: isBankBranch
                        ? l10n.manualCustodyPhoneOptionalLabel(i + 1)
                        : l10n.manualCustodyPhoneLabel(i + 1),
                    border: const OutlineInputBorder(),
                    errorText: phoneErrorText(i),
                  ),
                ),
              ),
              if (phoneControllers.length > 1) ...[
                const SizedBox(width: AppSpacing.xs),
                IconButton(
                  tooltip: l10n.manualCustodyRemovePhone,
                  onPressed: state.isSaving ? null : () => cubit.removePhone(i),
                  icon: const Icon(Icons.remove_circle_outline),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
        ],
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed:
                state.isSaving || state.phones.length >= manualCustodyMaxPhones
                ? null
                : cubit.addPhone,
            icon: const Icon(Icons.add),
            label: Text(l10n.phoneAdd),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        _DatePickerField(
          label: l10n.manualCustodyFirstDayLabel,
          valueText: state.firstDay == null ? '' : formatDate(state.firstDay!),
          errorText: errorText(ManualCardField.firstDay),
          onTap: state.isSaving ? null : onPickFirstDay,
        ),
        const SizedBox(height: AppSpacing.sm),
        _DatePickerField(
          label: l10n.manualCustodySorDateLabel,
          valueText: formatDate(state.custodyStart),
          errorText: errorText(ManualCardField.sorDate),
          onTap: state.isSaving ? null : onPickSorDate,
        ),
        const SizedBox(height: AppSpacing.sm),
        _DatePickerField(
          label: l10n.manualCustodyFinalDateLabel,
          valueText: state.finalDate == null
              ? ''
              : formatDate(state.finalDate!),
          onTap: state.isSaving ? null : onPickFinalDate,
          onClear: state.isSaving || state.finalDate == null
              ? null
              : cubit.clearFinalDate,
        ),
        const SizedBox(height: AppSpacing.sm),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.manualCustodyHasAppointment),
          subtitle: Text(l10n.manualCustodyHasAppointmentHint),
          value: state.hasAppointment,
          onChanged: state.isSaving ? null : cubit.setHasAppointment,
        ),
        if (state.hasAppointment) ...[
          const SizedBox(height: AppSpacing.sm),
          _DatePickerField(
            label: l10n.manualCustodyAppointmentDateLabel,
            valueText: state.appointmentDate == null
                ? ''
                : formatDate(state.appointmentDate!),
            errorText: errorText(ManualCardField.appointmentDate),
            onTap: state.isSaving ? null : onPickAppointmentDate,
          ),
          const SizedBox(height: AppSpacing.sm),
          DropdownButtonFormField<AppointmentSource>(
            key: ValueKey('appointmentSource_${state.appointmentSource.name}'),
            initialValue: state.appointmentSource,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: l10n.appointmentSource,
              border: const OutlineInputBorder(),
            ),
            items: [
              for (final source in AppointmentSource.values)
                DropdownMenuItem<AppointmentSource>(
                  value: source,
                  child: Text(l10n.appointmentSourceLabel(source)),
                ),
            ],
            onChanged: state.isSaving
                ? null
                : (value) {
                    if (value != null) cubit.setAppointmentSource(value);
                  },
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.manualCustodyAppointmentAddressHint,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.sm),

        if (errorText(ManualCardField.runnerCode) != null)
          _ErrorText(message: errorText(ManualCardField.runnerCode)!),
      ],
    );
  }
}

class _DatePickerField extends StatelessWidget {
  const _DatePickerField({
    required this.label,
    required this.valueText,
    required this.onTap,
    this.errorText,
    this.onClear,
  });

  final String label;
  final String valueText;
  final String? errorText;
  final VoidCallback? onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Opacity(
      opacity: onTap == null ? 0.5 : 1,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: InputDecorator(
          isEmpty: valueText.isEmpty,
          decoration: InputDecoration(
            labelText: label,
            errorText: errorText,
            border: const OutlineInputBorder(),
            suffixIcon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (onClear != null)
                  IconButton(
                    tooltip: l10n.manualCustodyClearDate,
                    onPressed: onClear,
                    icon: const Icon(Icons.clear),
                  ),
                const Padding(
                  padding: EdgeInsetsDirectional.only(end: AppSpacing.sm),
                  child: Icon(Icons.calendar_today_outlined),
                ),
              ],
            ),
          ),
          child: Text(
            valueText,
            textDirection: TextDirection.ltr,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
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
