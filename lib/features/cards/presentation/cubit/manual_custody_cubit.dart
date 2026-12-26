import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:smart_runner/features/cards/domain/entities/manual_custody.dart';
import 'package:smart_runner/features/cards/domain/repositories/manual_custody_repository.dart';
import 'package:smart_runner/features/cards/presentation/cubit/manual_custody_state.dart';

/// Presentation state for one manual custody batch. Business rules and Drift
/// transactions live behind [ManualCustodyRepository].
class ManualCustodyCubit extends Cubit<ManualCustodyState> {
  ManualCustodyCubit({
    required ManualCustodyRepository repository,
    DateTime Function()? now,
  }) : _repository = repository,
       _now = now ?? DateTime.now,
       super(
         ManualCustodyState(custodyStart: _dateOnly((now ?? DateTime.now)())),
       );

  final ManualCustodyRepository _repository;
  final DateTime Function() _now;

  static DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  DateTime get today => _dateOnly(_now());

  void setAction(ManualCustodyAction action) {
    if (action == state.action) return;
    emit(
      state.copyWith(
        action: action,
        status: ManualCustodyStatus.editing,
        clearPreview: true,
        clearResult: true,
        clearValidationReason: true,
      ),
    );
  }

  void setZip5Input(String input) {
    if (input == state.zip5Input) return;
    emit(
      state.copyWith(
        zip5Input: input,
        status: ManualCustodyStatus.editing,
        clearPreview: true,
        clearResult: true,
        clearValidationReason: true,
      ),
    );
  }

  void setCustomerName(String input) {
    if (input == state.customerName) return;
    emit(
      state.copyWith(
        customerName: input,
        status: ManualCustodyStatus.editing,
        clearPreview: true,
        clearResult: true,
        clearValidationReason: true,
      ),
    );
  }

  void setCardType(CardType? cardType) {
    if (cardType == state.cardType) return;
    emit(
      state.copyWith(
        cardType: cardType,
        clearCardType: cardType == null,
        status: ManualCustodyStatus.editing,
        clearPreview: true,
        clearResult: true,
        clearValidationReason: true,
      ),
    );
  }

  void setDestination(DeliveryDestination destination) {
    if (destination == state.destination) return;
    emit(
      state.copyWith(
        destination: destination,
        status: ManualCustodyStatus.editing,
        clearPreview: true,
        clearResult: true,
        clearValidationReason: true,
      ),
    );
  }

  void setAddress(String input) {
    if (input == state.address) return;
    emit(
      state.copyWith(
        address: input,
        status: ManualCustodyStatus.editing,
        clearPreview: true,
        clearResult: true,
        clearValidationReason: true,
      ),
    );
  }

  void setCustodyStart(DateTime date) {
    final dateOnly = _dateOnly(date);
    if (dateOnly == state.custodyStart) return;
    emit(
      state.copyWith(
        custodyStart: dateOnly,
        status: ManualCustodyStatus.editing,
        clearPreview: true,
        clearResult: true,
        clearValidationReason: true,
      ),
    );
  }

  ManualCustodyValidationReason? _addFormIssue(String runnerCode) {
    if (state.customerName.trim().isEmpty) {
      return ManualCustodyValidationReason.missingCustomerName;
    }
    if (state.cardType == null) {
      return ManualCustodyValidationReason.missingCardType;
    }
    if (runnerCode.trim().isEmpty) {
      return ManualCustodyValidationReason.missingRunnerCode;
    }
    return null;
  }

  Future<void> review({required String runnerCode}) async {
    if (!state.canReview) return;
    if (state.isAddToCustody) {
      final issue = _addFormIssue(runnerCode);
      if (issue != null) {
        emit(
          state.copyWith(
            status: ManualCustodyStatus.validationError,
            validationReason: issue,
            clearPreview: true,
          ),
        );
        return;
      }
    }
    await _run(
      () => _repository.preview(
        action: state.action,
        zip5Input: state.zip5Input,
        custodyStart: state.custodyStart,
        card: _cardInput(runnerCode),
      ),
      previewed: true,
    );
  }

  Future<void> apply({required String runnerCode}) async {
    if (!state.canApply) return;
    if (state.isAddToCustody) {
      final issue = _addFormIssue(runnerCode);
      if (issue != null) {
        emit(
          state.copyWith(
            status: ManualCustodyStatus.validationError,
            validationReason: issue,
            clearPreview: true,
          ),
        );
        return;
      }
    }
    await _run(
      () => _repository.apply(
        action: state.action,
        zip5Input: state.zip5Input,
        custodyStart: state.custodyStart,
        card: _cardInput(runnerCode),
      ),
      previewed: false,
    );
  }

  ManualCardInput? _cardInput(String runnerCode) =>
      state.isAddToCustody && state.cardType != null
          ? ManualCardInput(
              rawZip5: state.zip5Input.trim(),
              normalizedZip5: state.zip5Input.trim().toUpperCase(),
              customerName: state.customerName.trim(),
              cardType: state.cardType!.name,
              destination: state.destination,
              runnerCode: runnerCode.trim(),
              custodyStart: state.custodyStart,
              address: state.address.trim().isEmpty ? null : state.address.trim(),
            )
          : null;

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
        emit(
          state.copyWith(
            status: ManualCustodyStatus.success,
            result: outcome as ManualCustodyResult,
            clearPreview: true,
          ),
        );
      }
    } on ManualCustodyValidationException catch (error) {
      if (isClosed) return;
      emit(
        state.copyWith(
          status: ManualCustodyStatus.validationError,
          validationReason: error.reason,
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
