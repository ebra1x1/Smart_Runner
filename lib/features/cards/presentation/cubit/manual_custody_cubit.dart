import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:smart_runner/core/settings/distributor_codes.dart';
import 'package:smart_runner/features/cards/domain/entities/manual_custody.dart';
import 'package:smart_runner/features/cards/domain/repositories/manual_custody_repository.dart';
import 'package:smart_runner/features/cards/domain/usecases/parse_manual_custody_input.dart';
import 'package:smart_runner/features/cards/domain/usecases/validate_manual_card_input.dart';
import 'package:smart_runner/features/cards/presentation/cubit/manual_custody_state.dart';

/// Presentation state for manual custody actions.
///
/// IN uses the R6 single-card form and direct transactional save via
/// [save]. OUT and RESTORE keep the existing bulk ZIP5 review/apply flow via
/// [review] and [apply]. Business rules and Drift transactions live behind
/// [ManualCustodyRepository].
class ManualCustodyCubit extends Cubit<ManualCustodyState> {
  ManualCustodyCubit({
    required ManualCustodyRepository repository,
    DateTime Function()? now,
    Duration searchDebounce = const Duration(milliseconds: 300),
  }) : _repository = repository,
       _now = now ?? DateTime.now,
       _searchDebounce = searchDebounce,
       super(
         ManualCustodyState(custodyStart: _dateOnly((now ?? DateTime.now)())),
       );

  final ManualCustodyRepository _repository;
  final DateTime Function() _now;
  final Duration _searchDebounce;
  Timer? _searchTimer;
  int _searchRequestId = 0;

  @override
  Future<void> close() {
    _cancelSearch();
    return super.close();
  }

  static DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  DateTime get today => _dateOnly(_now());

  Future<void> loadLookups() async {
    emit(state.copyWith(lookupsLoading: true, lookupsLoadFailed: false));
    try {
      final results = await Future.wait([
        _repository.loadBankNames(),
        _repository.loadCardTypes(),
      ]);
      if (isClosed) return;
      emit(
        state.copyWith(
          bankNames: results[0],
          cardTypes: results[1],
          lookupsLoading: false,
          lookupsLoadFailed: false,
        ),
      );
    } catch (_) {
      if (isClosed) return;
      emit(state.copyWith(lookupsLoading: false, lookupsLoadFailed: true));
    }
  }

  /// Returns a validation reason when rejected, or `null` on success.
  Future<ManualCustodyValidationReason?> addBankName(String rawName) async {
    if (state.isSaving) return null;
    final issue = validateLookupOptionName(
      rawName,
      existingNames: state.bankNames,
    );
    if (issue != null) return issue;
    try {
      final saved = await _repository.addBankName(rawName);
      final names = await _repository.loadBankNames();
      if (isClosed) return null;
      emit(
        state.copyWith(
          bankNames: names.contains(saved) ? names : [...names, saved],
          bankName: saved,
          fieldErrors: _withoutError(ManualCardField.bankName),
          status: ManualCustodyStatus.editing,
          clearPreview: true,
          clearResult: true,
          clearValidationReason: true,
        ),
      );
      return null;
    } on ManualCustodyValidationException catch (error) {
      return error.reason;
    }
  }

  /// Returns a validation reason when rejected, or `null` on success.
  Future<ManualCustodyValidationReason?> addCardType(String rawName) async {
    if (state.isSaving) return null;
    final issue = validateLookupOptionName(
      rawName,
      existingNames: state.cardTypes,
    );
    if (issue != null) return issue;
    try {
      final saved = await _repository.addCardType(rawName);
      final types = await _repository.loadCardTypes();
      if (isClosed) return null;
      emit(
        state.copyWith(
          cardTypes: types.contains(saved) ? types : [...types, saved],
          cardType: saved,
          fieldErrors: _withoutError(ManualCardField.cardType),
          status: ManualCustodyStatus.editing,
          clearPreview: true,
          clearResult: true,
          clearValidationReason: true,
        ),
      );
      return null;
    } on ManualCustodyValidationException catch (error) {
      return error.reason;
    }
  }

  Map<ManualCardField, ManualCustodyValidationReason> _withoutError(
    ManualCardField field,
  ) {
    if (!state.fieldErrors.containsKey(field)) return state.fieldErrors;
    return Map<ManualCardField, ManualCustodyValidationReason>.of(
      state.fieldErrors,
    )..remove(field);
  }

  void setAction(ManualCustodyAction action) {
    if (state.isSaving) return;
    if (action == state.action) return;
    _cancelSearch();
    emit(
      state.copyWith(
        action: action,
        fieldErrors: const {},
        status: ManualCustodyStatus.editing,
        clearPreview: true,
        clearResult: true,
        clearValidationReason: true,
        clearRestoreOfferZip5: true,
        selectedZip5s: const [],
        searchQuery: '',
        searchResults: const [],
        searchLoading: false,
        searchFailed: false,
        clearReceivingDistributorCode: true,
      ),
    );
  }

  void _cancelSearch() {
    _searchTimer?.cancel();
    _searchTimer = null;
    _searchRequestId++;
  }

  void setSearchQuery(String query) {
    if (state.isSaving) return;
    final action = state.action;
    if (action == ManualCustodyAction.addToCustody) return;
    if (query == state.searchQuery) return;
    _cancelSearch();
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      emit(
        state.copyWith(
          searchQuery: query,
          searchResults: const [],
          searchLoading: false,
          searchFailed: false,
        ),
      );
      return;
    }
    final requestId = _searchRequestId;
    emit(
      state.copyWith(
        searchQuery: query,
        searchResults: const [],
        searchLoading: true,
        searchFailed: false,
      ),
    );
    _searchTimer = Timer(_searchDebounce, () {
      _searchTimer = null;
      unawaited(_runSearch(trimmed, requestId, action));
    });
  }

  void retrySearch() {
    if (state.isSaving) return;
    final action = state.action;
    if (action == ManualCustodyAction.addToCustody) return;
    final trimmed = state.searchQuery.trim();
    if (trimmed.isEmpty) return;
    _cancelSearch();
    final requestId = _searchRequestId;
    emit(
      state.copyWith(
        searchResults: const [],
        searchLoading: true,
        searchFailed: false,
      ),
    );
    unawaited(_runSearch(trimmed, requestId, action));
  }

  Future<void> _runSearch(
    String query,
    int requestId,
    ManualCustodyAction action,
  ) async {
    try {
      final results = action == ManualCustodyAction.removeFromCustody
          ? await _repository.searchOutEligibleCards(
              query,
              limit: manualCustodyOutSearchLimit,
            )
          : await _repository.searchRemovedCards(
              query,
              limit: manualCustodyOutSearchLimit,
            );
      if (isClosed || requestId != _searchRequestId || state.action != action) {
        return;
      }
      emit(
        state.copyWith(
          searchResults: results,
          searchLoading: false,
          searchFailed: false,
        ),
      );
    } catch (_) {
      if (isClosed || requestId != _searchRequestId || state.action != action) {
        return;
      }
      emit(
        state.copyWith(
          searchResults: const [],
          searchLoading: false,
          searchFailed: true,
        ),
      );
    }
  }

  void addSelectedZip5(String rawZip5) {
    if (state.isSaving || state.isAddToCustody) return;
    final normalized = normalizeManualZip5(rawZip5);
    if (validateManualZip5(normalized) != null) return;
    if (state.selectedZip5s.contains(normalized)) return;
    if (state.selectedZip5s.length >= manualCustodyBulkZipMaxCodes) {
      final errors = Map<ManualCardField, ManualCustodyValidationReason>.of(
        state.fieldErrors,
      )..[ManualCardField.zip5] = ManualCustodyValidationReason.tooManyZipCodes;
      emit(
        state.copyWith(
          fieldErrors: errors,
          validationReason: ManualCustodyValidationReason.tooManyZipCodes,
          status: ManualCustodyStatus.validationError,
          clearPreview: true,
          clearResult: true,
        ),
      );
      return;
    }
    emit(
      state.copyWith(
        selectedZip5s: [...state.selectedZip5s, normalized],
        fieldErrors: _withoutError(ManualCardField.zip5),
        status: ManualCustodyStatus.editing,
        clearPreview: true,
        clearResult: true,
        clearValidationReason: true,
      ),
    );
  }

  void removeSelectedZip5(String zip5) {
    if (state.isSaving || state.isAddToCustody) return;
    final normalized = normalizeManualZip5(zip5);
    if (!state.selectedZip5s.contains(normalized)) return;
    emit(
      state.copyWith(
        selectedZip5s: [
          for (final selected in state.selectedZip5s)
            if (selected != normalized) selected,
        ],
        fieldErrors: _withoutError(ManualCardField.zip5),
        status: ManualCustodyStatus.editing,
        clearPreview: true,
        clearResult: true,
        clearValidationReason: true,
      ),
    );
  }

  void setReceivingDistributorCode(String? code) {
    if (state.isSaving || !state.isOut) return;
    final normalized = code == null
        ? null
        : normalizeReceivingDistributorCode(code);
    if (normalized == state.receivingDistributorCode) return;
    emit(
      state.copyWith(
        receivingDistributorCode: normalized,
        clearReceivingDistributorCode: normalized == null,
        fieldErrors: _withoutError(ManualCardField.receivingCode),
        status: ManualCustodyStatus.editing,
        clearPreview: true,
        clearResult: true,
        clearValidationReason: true,
      ),
    );
  }

  void setZip5Input(String input) {
    if (state.isSaving || !state.isAddToCustody) return;
    if (input == state.zip5Input) return;
    emit(
      state.copyWith(
        zip5Input: input,
        fieldErrors: _withoutError(ManualCardField.zip5),
        status: ManualCustodyStatus.editing,
        clearPreview: true,
        clearResult: true,
        clearValidationReason: true,
        clearRestoreOfferZip5: true,
      ),
    );
  }

  void setCustomerName(String input) {
    if (state.isSaving) return;
    if (input == state.customerName) return;
    emit(
      state.copyWith(
        customerName: input,
        fieldErrors: _withoutError(ManualCardField.customerName),
        status: ManualCustodyStatus.editing,
        clearPreview: true,
        clearResult: true,
        clearValidationReason: true,
      ),
    );
  }

  void setBankName(String? bankName) {
    if (state.isSaving) return;
    if (bankName == state.bankName) return;
    emit(
      state.copyWith(
        bankName: bankName,
        clearBankName: bankName == null,
        fieldErrors: _withoutError(ManualCardField.bankName),
        status: ManualCustodyStatus.editing,
        clearPreview: true,
        clearResult: true,
        clearValidationReason: true,
      ),
    );
  }

  void setCardType(String? cardType) {
    if (state.isSaving) return;
    if (cardType == state.cardType) return;
    emit(
      state.copyWith(
        cardType: cardType,
        clearCardType: cardType == null,
        fieldErrors: _withoutError(ManualCardField.cardType),
        status: ManualCustodyStatus.editing,
        clearPreview: true,
        clearResult: true,
        clearValidationReason: true,
      ),
    );
  }

  void setDestination(DeliveryDestination destination) {
    if (state.isSaving) return;
    if (destination == state.destination) return;
    final errors = Map<ManualCardField, ManualCustodyValidationReason>.of(
      state.fieldErrors,
    )..remove(ManualCardField.destination);
    if (destination == DeliveryDestination.bankBranch) {
      errors
        ..remove(ManualCardField.address)
        ..remove(ManualCardField.phones);
    }
    emit(
      state.copyWith(
        destination: destination,
        fieldErrors: errors,
        status: ManualCustodyStatus.editing,
        clearPreview: true,
        clearResult: true,
        clearValidationReason: true,
      ),
    );
  }

  void setAddress(String input) {
    if (state.isSaving) return;
    if (input == state.address) return;
    emit(
      state.copyWith(
        address: input,
        fieldErrors: _withoutError(ManualCardField.address),
        status: ManualCustodyStatus.editing,
        clearPreview: true,
        clearResult: true,
        clearValidationReason: true,
      ),
    );
  }

  void addPhone() {
    if (state.isSaving) return;
    if (state.phones.length >= manualCustodyMaxPhones) return;
    emit(
      state.copyWith(
        phones: [...state.phones, ''],
        status: ManualCustodyStatus.editing,
        clearPreview: true,
        clearResult: true,
        clearValidationReason: true,
      ),
    );
  }

  void updatePhone(int index, String value) {
    if (state.isSaving) return;
    if (index < 0 || index >= state.phones.length) return;
    if (state.phones[index] == value) return;
    final next = List<String>.of(state.phones)..[index] = value;
    emit(
      state.copyWith(
        phones: next,
        fieldErrors: _withoutError(ManualCardField.phones),
        status: ManualCustodyStatus.editing,
        clearPreview: true,
        clearResult: true,
        clearValidationReason: true,
      ),
    );
  }

  void removePhone(int index) {
    if (state.isSaving) return;
    if (index < 0 || index >= state.phones.length) return;
    final next = List<String>.of(state.phones)..removeAt(index);
    emit(
      state.copyWith(
        phones: next.isEmpty ? const [''] : next,
        fieldErrors: _withoutError(ManualCardField.phones),
        status: ManualCustodyStatus.editing,
        clearPreview: true,
        clearResult: true,
        clearValidationReason: true,
      ),
    );
  }

  void setFirstDay(DateTime date) {
    if (state.isSaving) return;
    final dateOnly = _dateOnly(date);
    if (dateOnly == state.firstDay) return;
    final errors = Map<ManualCardField, ManualCustodyValidationReason>.of(
      state.fieldErrors,
    )..remove(ManualCardField.firstDay);
    if (!state.custodyStart.isBefore(dateOnly)) {
      errors.remove(ManualCardField.sorDate);
    }
    emit(
      state.copyWith(
        firstDay: dateOnly,
        fieldErrors: errors,
        status: ManualCustodyStatus.editing,
        clearPreview: true,
        clearResult: true,
        clearValidationReason: true,
      ),
    );
  }

  void setCustodyStart(DateTime date) {
    if (state.isSaving) return;
    final dateOnly = _dateOnly(date);
    if (dateOnly == state.custodyStart) return;
    emit(
      state.copyWith(
        custodyStart: dateOnly,
        fieldErrors: _withoutError(ManualCardField.sorDate),
        status: ManualCustodyStatus.editing,
        clearPreview: true,
        clearResult: true,
        clearValidationReason: true,
      ),
    );
  }

  void setFinalDate(DateTime date) {
    if (state.isSaving) return;
    final dateOnly = _dateOnly(date);
    if (dateOnly == state.finalDate) return;
    emit(
      state.copyWith(
        finalDate: dateOnly,
        status: ManualCustodyStatus.editing,
        clearPreview: true,
        clearResult: true,
        clearValidationReason: true,
      ),
    );
  }

  void clearFinalDate() {
    if (state.isSaving) return;
    if (state.finalDate == null) return;
    emit(
      state.copyWith(
        clearFinalDate: true,
        status: ManualCustodyStatus.editing,
        clearPreview: true,
        clearResult: true,
        clearValidationReason: true,
      ),
    );
  }

  void setHasAppointment(bool value) {
    if (state.isSaving) return;
    if (state.hasAppointment == value) return;
    emit(
      state.copyWith(
        hasAppointment: value,
        appointmentDate: null,
        clearAppointmentDate: true,
        appointmentSource: AppointmentSource.customer,
        fieldErrors: _withoutError(ManualCardField.appointmentDate),
        status: ManualCustodyStatus.editing,
        clearPreview: true,
        clearResult: true,
        clearValidationReason: true,
      ),
    );
  }

  void setAppointmentDate(DateTime date) {
    if (state.isSaving) return;
    final dateOnly = _dateOnly(date);
    if (dateOnly == state.appointmentDate) return;
    emit(
      state.copyWith(
        appointmentDate: dateOnly,
        fieldErrors: _withoutError(ManualCardField.appointmentDate),
        status: ManualCustodyStatus.editing,
        clearPreview: true,
        clearResult: true,
        clearValidationReason: true,
      ),
    );
  }

  void setAppointmentSource(AppointmentSource source) {
    if (state.isSaving) return;
    if (source == state.appointmentSource) return;
    emit(
      state.copyWith(
        appointmentSource: source,
        status: ManualCustodyStatus.editing,
        clearPreview: true,
        clearResult: true,
        clearValidationReason: true,
      ),
    );
  }

  /// Validates and saves one manual card (IN) in a single transaction.
  /// All typed input is kept when validation or persistence fails.
  ///
  /// A valid `ZIP5` is looked up before the rest of the form is required, so a
  /// removed card can be offered for local restore immediately.
  Future<void> save({required String runnerCode}) async {
    if (!state.canSave) return;

    if (validateManualZip5(state.zip5Input) == null) {
      emit(
        state.copyWith(
          status: ManualCustodyStatus.committing,
          fieldErrors: const {},
          clearPreview: true,
          clearResult: true,
          clearValidationReason: true,
          clearRestoreOfferZip5: true,
        ),
      );
      final ManualInZipStatus zipStatus;
      try {
        zipStatus = await _repository.lookupManualInZip(state.zip5Input);
      } on ManualCustodyValidationException catch (error) {
        if (isClosed) return;
        final mappedField = _fieldForReason(error.reason);
        emit(
          state.copyWith(
            status: ManualCustodyStatus.validationError,
            validationReason: error.reason,
            fieldErrors: mappedField == null
                ? const {}
                : {mappedField: error.reason},
          ),
        );
        return;
      } catch (_) {
        if (isClosed) return;
        emit(state.copyWith(status: ManualCustodyStatus.failure));
        return;
      }
      if (isClosed) return;
      switch (zipStatus) {
        case ManualInZipStatus.restoreRequired:
          emit(
            state.copyWith(
              status: ManualCustodyStatus.editing,
              fieldErrors: const {},
              clearPreview: true,
              clearResult: true,
              clearValidationReason: true,
              restoreOfferZip5: normalizeManualZip5(state.zip5Input),
            ),
          );
          return;
        case ManualInZipStatus.alreadyExists:
          emit(
            state.copyWith(
              status: ManualCustodyStatus.validationError,
              fieldErrors: const {
                ManualCardField.zip5:
                    ManualCustodyValidationReason.duplicateZip5,
              },
              validationReason: ManualCustodyValidationReason.duplicateZip5,
              clearPreview: true,
              clearResult: true,
              clearRestoreOfferZip5: true,
            ),
          );
          return;
        case ManualInZipStatus.available:
          break;
      }
    }

    final errors = validateManualCardFields(
      zip5: state.zip5Input,
      customerName: state.customerName,
      bankName: state.bankName,
      cardType: state.cardType,
      destination: state.destination,
      address: state.address,
      phones: state.phones,
      firstDay: state.firstDay,
      sorDate: state.custodyStart,
      runnerCode: runnerCode,
      now: _now(),
      hasAppointment: state.hasAppointment,
      appointmentDate: state.appointmentDate,
    );
    if (errors.isNotEmpty) {
      emit(
        state.copyWith(
          status: ManualCustodyStatus.validationError,
          fieldErrors: errors,
          validationReason: errors.values.first,
          clearPreview: true,
          clearResult: true,
        ),
      );
      return;
    }

    final card = _cardInput(runnerCode);
    if (card == null) {
      emit(state.copyWith(status: ManualCustodyStatus.failure));
      return;
    }
    if (state.status != ManualCustodyStatus.committing) {
      emit(
        state.copyWith(
          status: ManualCustodyStatus.committing,
          fieldErrors: const {},
          clearPreview: true,
          clearResult: true,
          clearValidationReason: true,
          clearRestoreOfferZip5: true,
        ),
      );
    }
    try {
      final result = await _repository.apply(
        action: ManualCustodyAction.addToCustody,
        zip5Input: card.rawZip5,
        custodyStart: state.custodyStart,
        card: card,
      );
      if (isClosed) return;
      final alreadyExists = result.items.any(
        (item) => item.status == ManualCustodyItemStatus.alreadyExists,
      );
      if (result.appliedCount == 0 && alreadyExists) {
        emit(
          state.copyWith(
            status: ManualCustodyStatus.validationError,
            fieldErrors: const {
              ManualCardField.zip5: ManualCustodyValidationReason.duplicateZip5,
            },
            validationReason: ManualCustodyValidationReason.duplicateZip5,
          ),
        );
        return;
      }
      if (result.appliedCount == 0) {
        emit(state.copyWith(status: ManualCustodyStatus.failure));
        return;
      }
      emit(_successResetState(result));
    } on ManualCustodyValidationException catch (error) {
      if (isClosed) return;
      final mappedField = _fieldForReason(error.reason);
      emit(
        state.copyWith(
          status: ManualCustodyStatus.validationError,
          validationReason: error.reason,
          fieldErrors: mappedField == null
              ? const {}
              : {mappedField: error.reason},
        ),
      );
    } catch (_) {
      if (isClosed) return;
      emit(state.copyWith(status: ManualCustodyStatus.failure));
    }
  }

  /// Confirms the local restore of the offered removed card. Reuses the
  /// existing RESTORE apply path without sending any form/card data, so stored
  /// card, phone, address, and appointment data cannot be overwritten.
  Future<void> confirmRestore() async {
    final zip = state.restoreOfferZip5;
    if (zip == null || state.status == ManualCustodyStatus.committing) return;
    emit(
      state.copyWith(
        status: ManualCustodyStatus.committing,
        fieldErrors: const {},
        clearPreview: true,
        clearResult: true,
        clearValidationReason: true,
        clearRestoreOfferZip5: true,
      ),
    );
    try {
      final result = await _repository.apply(
        action: ManualCustodyAction.restoreRemoved,
        zip5Input: zip,
        custodyStart: state.custodyStart,
      );
      if (isClosed) return;
      if (result.appliedCount == 0) {
        emit(state.copyWith(status: ManualCustodyStatus.failure));
        return;
      }
      emit(_successResetState(result));
    } catch (_) {
      if (isClosed) return;
      emit(state.copyWith(status: ManualCustodyStatus.failure));
    }
  }

  /// Declines the local restore offer without writing anything and keeps all
  /// typed form values.
  void declineRestore() {
    if (state.restoreOfferZip5 == null || state.isSaving) return;
    emit(
      state.copyWith(
        status: ManualCustodyStatus.editing,
        clearRestoreOfferZip5: true,
      ),
    );
  }

  ManualCustodyState _successResetState(ManualCustodyResult result) {
    _cancelSearch();
    return state.copyWith(
      status: ManualCustodyStatus.success,
      result: result,
      fieldErrors: const {},
      clearPreview: true,
      clearValidationReason: true,
      clearRestoreOfferZip5: true,
      zip5Input: '',
      customerName: '',
      bankName: null,
      clearBankName: true,
      cardType: null,
      clearCardType: true,
      destination: DeliveryDestination.customer,
      address: '',
      phones: const [''],
      firstDay: null,
      clearFirstDay: true,
      custodyStart: today,
      finalDate: null,
      clearFinalDate: true,
      hasAppointment: false,
      appointmentDate: null,
      clearAppointmentDate: true,
      appointmentSource: AppointmentSource.customer,
      selectedZip5s: const [],
      searchQuery: '',
      searchResults: const [],
      searchLoading: false,
      searchFailed: false,
      receivingDistributorCode: null,
      clearReceivingDistributorCode: true,
    );
  }

  ManualCardField? _fieldForReason(
    ManualCustodyValidationReason reason,
  ) => switch (reason) {
    ManualCustodyValidationReason.emptyInput ||
    ManualCustodyValidationReason.invalidZip5 ||
    ManualCustodyValidationReason.duplicateZip5 => ManualCardField.zip5,
    ManualCustodyValidationReason.missingCustomerName =>
      ManualCardField.customerName,
    ManualCustodyValidationReason.missingBankName => ManualCardField.bankName,
    ManualCustodyValidationReason.missingCardType => ManualCardField.cardType,
    ManualCustodyValidationReason.missingDestination =>
      ManualCardField.destination,
    ManualCustodyValidationReason.missingAddress => ManualCardField.address,
    ManualCustodyValidationReason.missingPhone ||
    ManualCustodyValidationReason.invalidPhone ||
    ManualCustodyValidationReason.tooManyPhones => ManualCardField.phones,
    ManualCustodyValidationReason.customerNameTooLong =>
      ManualCardField.customerName,
    ManualCustodyValidationReason.addressTooLong => ManualCardField.address,
    ManualCustodyValidationReason.missingFirstDay ||
    ManualCustodyValidationReason.futureFirstDay => ManualCardField.firstDay,
    ManualCustodyValidationReason.missingStartDate ||
    ManualCustodyValidationReason.futureStartDate ||
    ManualCustodyValidationReason.sorDateBeforeFirstDay =>
      ManualCardField.sorDate,
    ManualCustodyValidationReason.missingRunnerCode =>
      ManualCardField.runnerCode,
    ManualCustodyValidationReason.missingReceivingCode ||
    ManualCustodyValidationReason.invalidReceivingCode ||
    ManualCustodyValidationReason.ownReceivingCode =>
      ManualCardField.receivingCode,
    ManualCustodyValidationReason.missingAppointmentDate =>
      ManualCardField.appointmentDate,
    ManualCustodyValidationReason.emptyLookupName ||
    ManualCustodyValidationReason.duplicateLookupName ||
    ManualCustodyValidationReason.lookupNameTooLong ||
    ManualCustodyValidationReason.tooManyZipCodes => null,
  };

  /// OUT and RESTORE submit the selected search chips as one batch; manual IN
  /// keeps using the single ZIP5 form input.
  String _zip5InputForAction() {
    if (!state.isAddToCustody) return state.selectedZip5s.join('\n');
    return state.zip5Input;
  }

  Future<void> review({required String runnerCode}) async {
    if (!state.canReview) return;
    if (state.isAddToCustody) {
      await save(runnerCode: runnerCode);
      return;
    }
    final input = _zip5InputForAction();
    final issue = validateManualCustodyZipListInput(input);
    if (issue != null) {
      emit(
        state.copyWith(
          status: ManualCustodyStatus.validationError,
          validationReason: issue,
          fieldErrors: const {},
          clearPreview: true,
        ),
      );
      return;
    }
    await _run(
      () => _repository.preview(
        action: state.action,
        zip5Input: input,
        custodyStart: state.custodyStart,
        runnerCode: state.isOut ? runnerCode : null,
        receivingDistributorCode: state.isOut
            ? state.receivingDistributorCode
            : null,
      ),
      previewed: true,
    );
  }

  Future<void> apply({required String runnerCode}) async {
    if (!state.canApply) return;
    final input = _zip5InputForAction();
    final issue = validateManualCustodyZipListInput(input);
    if (issue != null) {
      emit(
        state.copyWith(
          status: ManualCustodyStatus.validationError,
          validationReason: issue,
          fieldErrors: const {},
          clearPreview: true,
        ),
      );
      return;
    }
    final expectedEligibleZip5s = _expectedPreviewEligibleZip5s();
    _cancelSearch();
    await _run(
      () => _repository.apply(
        action: state.action,
        zip5Input: input,
        custodyStart: state.custodyStart,
        runnerCode: state.isOut ? runnerCode : null,
        receivingDistributorCode: state.isOut
            ? state.receivingDistributorCode
            : null,
        expectedEligibleZip5s: expectedEligibleZip5s,
      ),
      previewed: false,
    );
  }

  List<String>? _expectedPreviewEligibleZip5s() {
    final preview = state.preview;
    if (preview == null) return null;
    return [
      for (final item in preview.items)
        if (item.status.isEligible && item.normalizedZip5 != null)
          item.normalizedZip5!,
    ];
  }

  ManualCardInput? _cardInput(String runnerCode) {
    if (!state.isAddToCustody ||
        state.bankName == null ||
        state.cardType == null ||
        state.firstDay == null) {
      return null;
    }
    final trimmedZip = state.zip5Input.trim().toUpperCase();
    final trimmedAddress = state.address.trim();
    final phones = <String>[];
    for (final phone in state.phones) {
      final normalized = normalizeEgyptianPhone(phone);
      if (normalized != null) phones.add(normalized);
    }
    final appointment = state.hasAppointment && state.appointmentDate != null
        ? ManualAppointmentInput(
            appointmentDate: state.appointmentDate!,
            source: state.appointmentSource,
          )
        : null;
    return ManualCardInput(
      rawZip5: trimmedZip,
      normalizedZip5: trimmedZip,
      customerName: state.customerName.trim(),
      bankName: state.bankName!.trim(),
      cardType: state.cardType!.trim(),
      destination: state.destination,
      runnerCode: runnerCode.trim(),
      firstDay: state.firstDay!,
      custodyStart: state.custodyStart,
      finalDate: state.finalDate,
      address: trimmedAddress.isEmpty ? null : trimmedAddress,
      phones: phones,
      appointment: appointment,
    );
  }

  Future<void> _run(
    Future<Object?> Function() operation, {
    required bool previewed,
  }) async {
    emit(
      state.copyWith(
        status: previewed
            ? ManualCustodyStatus.previewing
            : ManualCustodyStatus.committing,
        clearPreview: previewed,
        clearValidationReason: true,
      ),
    );
    try {
      final outcome = await operation();
      if (isClosed) return;
      if (previewed) {
        emit(
          state.copyWith(
            status: ManualCustodyStatus.previewed,
            preview: outcome as ManualCustodyPreview,
          ),
        );
      } else {
        emit(_successResetState(outcome as ManualCustodyResult));
      }
    } on ManualCustodyValidationException catch (error) {
      if (isClosed) return;
      final mappedField = _fieldForReason(error.reason);
      emit(
        state.copyWith(
          status: ManualCustodyStatus.validationError,
          validationReason: error.reason,
          fieldErrors: mappedField == null
              ? const {}
              : {mappedField: error.reason},
          clearPreview: true,
        ),
      );
    } catch (_) {
      if (isClosed) return;
      emit(
        state.copyWith(status: ManualCustodyStatus.failure, clearPreview: true),
      );
    }
  }
}
