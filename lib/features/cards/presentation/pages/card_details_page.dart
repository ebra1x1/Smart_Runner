import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:smart_runner/core/localization/generated/app_localizations.dart';
import 'package:smart_runner/core/localization/l10n_extension.dart';
import 'package:smart_runner/core/theme/app_spacing.dart';
import 'package:smart_runner/features/cards/domain/entities/card_details.dart';
import 'package:smart_runner/features/cards/domain/repositories/cards_repository.dart';
import 'package:smart_runner/features/cards/domain/usecases/update_card_notes.dart';
import 'package:smart_runner/features/cards/presentation/cubit/card_details_cubit.dart';
import 'package:smart_runner/features/cards/presentation/cubit/card_details_state.dart';
import 'package:smart_runner/features/cards/presentation/labels/card_labels.dart';
import 'package:smart_runner/features/follow_ups/domain/entities/follow_up.dart'
    hide AppointmentInfo;
import 'package:smart_runner/features/follow_ups/domain/repositories/follow_ups_repository.dart';

const String _empty = '—';

class CardDetailsPage extends StatelessWidget {
  const CardDetailsPage({required this.cardId, super.key});

  final int cardId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<CardDetailsCubit>(
      create: (context) => CardDetailsCubit.fromRepository(
        context.read<CardsRepository>(),
        cardId,
        followUpsRepository: context.read<FollowUpsRepository>(),
      )..start(),
      child: const _DetailsView(),
    );
  }
}

class _DetailsView extends StatelessWidget {
  const _DetailsView();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.detailsTitle)),
      body: BlocBuilder<CardDetailsCubit, CardDetailsState>(
        builder: (context, state) {
          switch (state.status) {
            case CardDetailsStatus.loading:
              return const Center(child: CircularProgressIndicator());
            case CardDetailsStatus.notFound:
              return Center(child: Text(l10n.detailsNotFound));
            case CardDetailsStatus.failure:
              return Center(child: Text(l10n.errorUnexpected));
            case CardDetailsStatus.loaded:
              return Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: _DetailsBody(details: state.details!),
                ),
              );
          }
        },
      ),
    );
  }
}

class _DetailsBody extends StatelessWidget {
  const _DetailsBody({required this.details});

  final CardDetails details;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final d = details;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        if (d.custodyStatus == CustodyStatus.notInLatestFile)
          _Section(
            title: l10n.missingCardDecisionTitle,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    size: 18,
                    color: Theme.of(context).colorScheme.tertiary,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: Text(l10n.cardsMissingHint)),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  OutlinedButton(
                    onPressed: () =>
                        _resolveMissingCard(context, keepInApp: true),
                    child: Text(l10n.missingCardKeep),
                  ),
                  FilledButton.tonal(
                    onPressed: () => _confirmRemoveMissingCard(context),
                    child: Text(l10n.missingCardRemove),
                  ),
                ],
              ),
            ],
          ),
        _Section(
          title: l10n.detailsCompanySection,
          note: l10n.detailsCompanyNote,
          children: [
            _InfoRow(l10n.labelZip5, d.zip5, ltr: true),
            _InfoRow(l10n.labelCustomerName, d.customerName),
            _InfoRow(l10n.labelIssueText, d.issueText),
            _InfoRow(l10n.labelIssueCode, d.issueCode, ltr: true),
            _InfoRow(l10n.labelIssueType, d.issueType),
            _InfoRow(l10n.labelRunner, d.runner, ltr: true),
            _InfoRow(l10n.labelCompanyAddress, d.companyAddress),
            _InfoRow(l10n.labelSorResult, d.sorResult),
            _InfoRow(l10n.labelSorDate, d.sorDate, ltr: true),
            _InfoRow(l10n.labelCcResult, d.ccResult),
            _InfoRow(l10n.labelCcApp, d.ccApp, ltr: true),
            _InfoRow(l10n.labelReceiving, d.receiving, ltr: true),
            _InfoRow(l10n.labelFirstDay, d.firstDay, ltr: true),
            _InfoRow(l10n.labelFinal, d.finalDate, ltr: true),
            _InfoRow(l10n.labelFinalGov, d.finalGov, ltr: true),
          ],
        ),
        _Section(
          title: l10n.detailsCustodySection,
          children: [
            _InfoRow(
              l10n.labelCustodyStatus,
              l10n.custodyStatusLabel(d.custodyStatus),
            ),
            _InfoRow(l10n.labelOrigin, l10n.originLabel(d.origin)),
            _InfoRow(
              l10n.labelDestination,
              l10n.destinationLabel(d.destination),
            ),
            if (d.origin == CardOrigin.manual &&
                (d.sorResult == null || d.sorResult!.trim().isEmpty))
              _InfoRow(
                l10n.labelSorResult,
                l10n.manualCustodyUnderDeliveryLocal,
              ),
            if (d.isUrgent) _InfoRow(l10n.badgeUrgent, l10n.valueYes),
          ],
        ),
        _Section(
          title: l10n.detailsLocalSection,
          note: l10n.detailsLocalNote,
          children: [
            _NotesEditor(notes: d.localNotes),
            for (final a in d.localAddresses)
              _InfoRow(
                l10n.addressKindLabel(a.kind),
                a.note == null ? a.address : '${a.address}\n${a.note}',
              ),
            for (final p in d.phones)
              _InfoRow(
                l10n.labelPhone,
                p.note == null ? p.phone : '${p.phone} (${p.note})',
                ltr: true,
              ),
            if (d.appointment != null)
              ..._appointmentRows(l10n, d.appointment!),
            if (d.contactAttemptCount > 0)
              _InfoRow(
                l10n.labelContactAttempts,
                d.contactAttemptCount.toString(),
              ),
            if (d.deliveryAttemptCount > 0)
              _InfoRow(
                l10n.labelDeliveryAttempts,
                d.deliveryAttemptCount.toString(),
              ),
            if (d.closing != null) ..._closingRows(l10n, d.closing!),
          ],
        ),
        _Section(
          title: l10n.followUpSection,
          children: [
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                FilledButton.tonal(
                  onPressed: () => _showCardFollowUp(context),
                  child: Text(l10n.followUpCreate),
                ),
                OutlinedButton(
                  onPressed: () => _showContactAttempt(context),
                  child: Text(l10n.contactAdd),
                ),
                OutlinedButton(
                  onPressed: () => _showPhone(context),
                  child: Text(l10n.phoneAdd),
                ),
                OutlinedButton(
                  onPressed: () => _showAddress(context),
                  child: Text(l10n.addressAdd),
                ),
                OutlinedButton(
                  onPressed: () => _showAppointment(context, d.appointment),
                  child: Text(
                    d.appointment == null
                        ? l10n.appointmentCreate
                        : l10n.appointmentReschedule,
                  ),
                ),
              ],
            ),
          ],
        ),
        _Section(
          title: l10n.followUpPending,
          children: [
            StreamBuilder<List<FollowUpReminder>>(
              stream: context.read<FollowUpsRepository>().watchCardFollowUps(
                d.id,
              ),
              builder: (context, snapshot) {
                final items = snapshot.data ?? const [];
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LinearProgressIndicator();
                }
                if (items.isEmpty) return Text(l10n.followUpEmpty);
                return Column(
                  children: [
                    for (final item in items)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(item.title),
                        subtitle: Text(
                          '${formatDate(item.dueAt)} '
                          '${TimeOfDay.fromDateTime(item.dueAt).format(context)}',
                        ),
                        trailing: IconButton(
                          tooltip: l10n.followUpComplete,
                          icon: const Icon(Icons.check_circle_outline),
                          onPressed: () => context
                              .read<FollowUpsRepository>()
                              .completeFollowUp(item.id),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
        _Section(
          title: l10n.contactHistory,
          children: [
            StreamBuilder<List<ContactAttemptInfo>>(
              stream: context.read<FollowUpsRepository>().watchContactAttempts(
                d.id,
              ),
              builder: (context, snapshot) {
                final items = snapshot.data ?? const [];
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LinearProgressIndicator();
                }
                if (items.isEmpty) return Text(l10n.contactEmpty);
                return Column(
                  children: [
                    for (final item in items)
                      _InfoRow(
                        l10n.contactOutcomeLabel(item.outcome),
                        '${formatDate(item.attemptedAt)}'
                        ' · ${l10n.contactChannelLabel(item.channel)}'
                        '${item.note == null ? '' : '\n${item.note}'}'
                        '${item.learnedPhone == null ? '' : '\n${l10n.labelPhone}: ${item.learnedPhone}'}'
                        '${item.learnedAddress == null ? '' : '\n${l10n.labelCompanyAddress}: ${item.learnedAddress}'}',
                        ltr: true,
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _resolveMissingCard(
    BuildContext context, {
    required bool keepInApp,
  }) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final ok = await context.read<CardDetailsCubit>().resolveMissingCard(
      keepInApp: keepInApp,
    );
    if (!context.mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(ok ? l10n.missingCardResolved : l10n.errorUnexpected),
      ),
    );
  }

  Future<void> _confirmRemoveMissingCard(BuildContext context) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.missingCardRemove),
        content: Text(l10n.missingCardRemoveDescription),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.notesCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.missingCardRemove),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await _resolveMissingCard(context, keepInApp: false);
    }
  }

  Future<void> _showContactAttempt(BuildContext context) async {
    final l10n = context.l10n;
    final cubit = context.read<CardDetailsCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final result = await showModalBottomSheet<_ContactAttemptResult>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _ContactAttemptSheet(),
    );
    if (result != null) {
      final ok = await cubit.addContactAttempt(
        outcome: result.outcome,
        channel: result.channel,
        note: result.note,
        learnedPhone: result.learnedPhone,
        learnedAddress: result.learnedAddress,
      );
      if (context.mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(ok ? l10n.contactSaved : l10n.errorUnexpected),
          ),
        );
      }
    }
  }

  Future<void> _showPhone(BuildContext context) async {
    final cubit = context.read<CardDetailsCubit>();
    final value = await showDialog<String>(
      context: context,
      builder: (_) => _SingleFieldDialog(
        title: context.l10n.phoneAdd,
        labelText: context.l10n.phoneOptional,
        keyboardType: TextInputType.phone,
      ),
    );
    if (value != null && value.trim().isNotEmpty && context.mounted) {
      await cubit.addPhone(value);
    }
  }

  Future<void> _showAddress(BuildContext context) async {
    final cubit = context.read<CardDetailsCubit>();
    final value = await showDialog<String>(
      context: context,
      builder: (_) => _SingleFieldDialog(
        title: context.l10n.addressAdd,
        labelText: context.l10n.addressOptional,
        minLines: 2,
        maxLines: 4,
      ),
    );
    if (value != null && value.trim().isNotEmpty && context.mounted) {
      await cubit.addAddress(value);
    }
  }

  Future<void> _showAppointment(
    BuildContext context,
    AppointmentInfo? existing,
  ) async {
    final l10n = context.l10n;
    final cubit = context.read<CardDetailsCubit>();
    final result = await showModalBottomSheet<_AppointmentResult>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _AppointmentSheet(existing: existing),
    );
    if (result != null && context.mounted) {
      final saveResult = await cubit.saveAppointment(
        date: result.date,
        source: result.source,
        isMandatory: result.isMandatory,
        addressLabel: result.addressLabel,
        note: result.note,
      );
      if (context.mounted) {
        final message = switch (saveResult) {
          AppointmentSaveResult.saved => l10n.notesSave,
          AppointmentSaveResult.customerAppointmentPriority =>
            l10n.appointmentCustomerPriority,
          AppointmentSaveResult.failure => l10n.errorUnexpected,
          AppointmentSaveResult.repositoryUnavailable => l10n.errorUnexpected,
        };
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      }
    }
  }

  Future<void> _showCardFollowUp(BuildContext context) async {
    final cubit = context.read<CardDetailsCubit>();
    final result = await showModalBottomSheet<_CardFollowUpResult>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _CardFollowUpSheet(),
    );
    if (result != null && result.title.trim().isNotEmpty && context.mounted) {
      await cubit.createFollowUp(
        title: result.title,
        dueAt: DateTime(
          result.date.year,
          result.date.month,
          result.date.day,
          result.time.hour,
          result.time.minute,
        ),
        note: result.note,
      );
    }
  }

  List<Widget> _appointmentRows(AppLocalizations l10n, AppointmentInfo a) => [
    _InfoRow(
      l10n.labelAppointment,
      '${formatDate(a.date)} · '
      '${a.isMandatory ? l10n.appointmentMandatory : l10n.appointmentFlexible} · '
      '${l10n.appointmentSourceLabel(a.source)}',
    ),
    if (a.addressLabel != null && a.addressLabel!.isNotEmpty)
      _InfoRow(l10n.labelAppointmentAddress, a.addressLabel),
  ];

  List<Widget> _closingRows(AppLocalizations l10n, ClosingInfo c) => [
    _InfoRow(
      l10n.labelClosing,
      '${l10n.closingOutcomeLabel(c.outcome)} · '
      '${c.closedInCompanySystem ? l10n.closingClosed : l10n.closingNotClosed}',
    ),
    if (c.outcome == ClosingOutcome.delivered)
      _InfoRow(
        l10n.labelVoucher,
        c.voucherHandedOver ? l10n.voucherHandedOver : l10n.voucherPending,
      ),
    if (c.returnReason != null && c.returnReason!.isNotEmpty)
      _InfoRow(l10n.labelReturnReason, c.returnReason),
  ];
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children, this.note});

  final String title;
  final String? note;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: theme.textTheme.titleMedium),
            if (note != null)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: Text(
                  note!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            const SizedBox(height: AppSpacing.md),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value, {this.ltr = false});

  final String label;
  final String? value;
  final bool ltr;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = (value == null || value!.trim().isEmpty) ? _empty : value!;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          SelectableText(
            text,
            textDirection: ltr && text != _empty ? TextDirection.ltr : null,
            style: theme.textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}

class _NotesEditor extends StatefulWidget {
  const _NotesEditor({required this.notes});

  final String? notes;

  @override
  State<_NotesEditor> createState() => _NotesEditorState();
}

class _NotesEditorState extends State<_NotesEditor> {
  late final TextEditingController _controller = TextEditingController();
  bool _editing = false;
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _startEditing() {
    _controller.text = widget.notes ?? '';
    setState(() => _editing = true);
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final cubit = context.read<CardDetailsCubit>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    final ok = await cubit.saveNotes(_controller.text);
    if (!mounted) return;
    setState(() {
      _saving = false;
      if (ok) _editing = false;
    });
    if (!ok) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.errorUnexpected)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    if (_editing) {
      return Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _controller,
              enabled: !_saving,
              minLines: 3,
              maxLines: 8,
              maxLength: UpdateCardNotes.maxLength,
              decoration: InputDecoration(
                labelText: l10n.labelLocalNotes,
                hintText: l10n.notesHint,
                border: const OutlineInputBorder(),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: _saving
                      ? null
                      : () => setState(() => _editing = false),
                  child: Text(l10n.notesCancel),
                ),
                const SizedBox(width: AppSpacing.sm),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(l10n.notesSave),
                ),
              ],
            ),
          ],
        ),
      );
    }
    final hasNotes = widget.notes != null && widget.notes!.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.labelLocalNotes,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                Text(hasNotes ? widget.notes! : l10n.notesEmpty),
              ],
            ),
          ),
          IconButton(
            tooltip: l10n.notesEdit,
            icon: const Icon(Icons.edit_outlined),
            onPressed: _startEditing,
          ),
        ],
      ),
    );
  }
}

class _ContactAttemptResult {
  const _ContactAttemptResult({
    required this.outcome,
    required this.channel,
    required this.note,
    required this.learnedPhone,
    required this.learnedAddress,
  });

  final ContactOutcome outcome;
  final ContactChannel channel;
  final String note;
  final String learnedPhone;
  final String learnedAddress;
}

class _ContactAttemptSheet extends StatefulWidget {
  const _ContactAttemptSheet();

  @override
  State<_ContactAttemptSheet> createState() => _ContactAttemptSheetState();
}

class _ContactAttemptSheetState extends State<_ContactAttemptSheet> {
  final _note = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  ContactOutcome _outcome = ContactOutcome.noAnswer;
  ContactChannel _channel = ContactChannel.phoneCall;

  @override
  void dispose() {
    _note.dispose();
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        MediaQuery.viewInsetsOf(context).bottom + AppSpacing.md,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<ContactOutcome>(
              initialValue: _outcome,
              decoration: InputDecoration(
                labelText: l10n.contactOutcome,
                border: const OutlineInputBorder(),
              ),
              items: ContactOutcome.values
                  .map(
                    (value) => DropdownMenuItem(
                      value: value,
                      child: Text(l10n.contactOutcomeLabel(value)),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _outcome = value);
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            DropdownButtonFormField<ContactChannel>(
              initialValue: _channel,
              decoration: InputDecoration(
                labelText: l10n.contactChannel,
                border: const OutlineInputBorder(),
              ),
              items: [ContactChannel.phoneCall, ContactChannel.whatsapp]
                  .map(
                    (value) => DropdownMenuItem(
                      value: value,
                      child: Text(l10n.contactChannelLabel(value)),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _channel = value);
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _note,
              decoration: InputDecoration(
                labelText: l10n.followUpNote,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: l10n.phoneOptional,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _address,
              textDirection: TextDirection.rtl,
              decoration: InputDecoration(
                labelText: l10n.addressOptional,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton(
              onPressed: () => Navigator.pop(
                context,
                _ContactAttemptResult(
                  outcome: _outcome,
                  channel: _channel,
                  note: _note.text,
                  learnedPhone: _phone.text,
                  learnedAddress: _address.text,
                ),
              ),
              child: Text(l10n.contactSave),
            ),
          ],
        ),
      ),
    );
  }
}

class _SingleFieldDialog extends StatefulWidget {
  const _SingleFieldDialog({
    required this.title,
    required this.labelText,
    this.keyboardType,
    this.minLines,
    this.maxLines = 1,
  });

  final String title;
  final String labelText;
  final TextInputType? keyboardType;
  final int? minLines;
  final int maxLines;

  @override
  State<_SingleFieldDialog> createState() => _SingleFieldDialogState();
}

class _SingleFieldDialogState extends State<_SingleFieldDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        keyboardType: widget.keyboardType,
        minLines: widget.minLines,
        maxLines: widget.maxLines,
        decoration: InputDecoration(labelText: widget.labelText),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.notesCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: Text(l10n.notesSave),
        ),
      ],
    );
  }
}

class _AppointmentResult {
  const _AppointmentResult({
    required this.date,
    required this.source,
    required this.isMandatory,
    required this.addressLabel,
    required this.note,
  });

  final DateTime date;
  final AppointmentSource source;
  final bool isMandatory;
  final String addressLabel;
  final String note;
}

class _AppointmentSheet extends StatefulWidget {
  const _AppointmentSheet({this.existing});

  final AppointmentInfo? existing;

  @override
  State<_AppointmentSheet> createState() => _AppointmentSheetState();
}

class _AppointmentSheetState extends State<_AppointmentSheet> {
  late final TextEditingController _address;
  late final TextEditingController _note;
  late DateTime _date;
  late AppointmentSource _source;
  late bool _mandatory;

  @override
  void initState() {
    super.initState();
    _date = widget.existing?.date ?? DateTime.now();
    _source = widget.existing?.source ?? AppointmentSource.customer;
    _mandatory = widget.existing?.isMandatory ?? true;
    _address = TextEditingController(text: widget.existing?.addressLabel ?? '');
    _note = TextEditingController(text: widget.existing?.note ?? '');
  }

  @override
  void dispose() {
    _address.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          MediaQuery.viewInsetsOf(context).bottom + AppSpacing.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            OutlinedButton(
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  firstDate: DateTime.now().subtract(
                    const Duration(days: 365),
                  ),
                  lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
                  initialDate: _date,
                );
                if (picked != null && mounted) {
                  setState(() => _date = picked);
                }
              },
              child: Text(formatDate(_date)),
            ),
            DropdownButtonFormField<AppointmentSource>(
              initialValue: _source,
              decoration: InputDecoration(labelText: l10n.appointmentSource),
              items: AppointmentSource.values
                  .map(
                    (value) => DropdownMenuItem(
                      value: value,
                      child: Text(l10n.appointmentSourceLabel(value)),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _source = value);
              },
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _mandatory,
              title: Text(l10n.appointmentMandatory),
              onChanged: (value) => setState(() => _mandatory = value),
            ),
            TextField(
              controller: _address,
              decoration: InputDecoration(
                labelText: l10n.labelAppointmentAddress,
              ),
            ),
            TextField(
              controller: _note,
              decoration: InputDecoration(labelText: l10n.followUpNote),
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton(
              onPressed: () => Navigator.pop(
                context,
                _AppointmentResult(
                  date: _date,
                  source: _source,
                  isMandatory: _mandatory,
                  addressLabel: _address.text,
                  note: _note.text,
                ),
              ),
              child: Text(l10n.notesSave),
            ),
          ],
        ),
      ),
    );
  }
}

class _CardFollowUpResult {
  const _CardFollowUpResult({
    required this.title,
    required this.date,
    required this.time,
    required this.note,
  });

  final String title;
  final DateTime date;
  final TimeOfDay time;
  final String note;
}

class _CardFollowUpSheet extends StatefulWidget {
  const _CardFollowUpSheet();

  @override
  State<_CardFollowUpSheet> createState() => _CardFollowUpSheetState();
}

class _CardFollowUpSheetState extends State<_CardFollowUpSheet> {
  final _title = TextEditingController();
  final _note = TextEditingController();
  DateTime _date = DateTime.now();
  TimeOfDay _time = TimeOfDay.now();

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          MediaQuery.viewInsetsOf(context).bottom + AppSpacing.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _title,
              decoration: InputDecoration(
                labelText: l10n.followUpDescription,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        firstDate: DateTime.now().subtract(
                          const Duration(days: 365),
                        ),
                        lastDate: DateTime.now().add(
                          const Duration(days: 365 * 5),
                        ),
                        initialDate: _date,
                      );
                      if (picked != null && mounted) {
                        setState(() => _date = picked);
                      }
                    },
                    child: Text(formatDate(_date)),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: _time,
                      );
                      if (picked != null && mounted) {
                        setState(() => _time = picked);
                      }
                    },
                    child: Text(_time.format(context)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _note,
              decoration: InputDecoration(labelText: l10n.followUpNote),
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton(
              onPressed: () => Navigator.pop(
                context,
                _CardFollowUpResult(
                  title: _title.text,
                  date: _date,
                  time: _time,
                  note: _note.text,
                ),
              ),
              child: Text(l10n.followUpSave),
            ),
          ],
        ),
      ),
    );
  }
}
