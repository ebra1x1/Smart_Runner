import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smart_runner/features/cards/domain/entities/card_details.dart';
import 'package:smart_runner/features/cards/domain/repositories/cards_repository.dart';
import 'package:smart_runner/features/cards/domain/usecases/update_card_notes.dart';
import 'package:smart_runner/features/cards/domain/usecases/watch_card_details.dart';
import 'package:smart_runner/features/cards/presentation/cubit/card_details_state.dart';
import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:smart_runner/features/follow_ups/domain/repositories/follow_ups_repository.dart';

class CardDetailsCubit extends Cubit<CardDetailsState> {
  CardDetailsCubit({
    required int cardId,
    required WatchCardDetails watchDetails,
    required UpdateCardNotes updateNotes,
    FollowUpsRepository? followUpsRepository,
  }) : _cardId = cardId,
       _watchDetails = watchDetails,
       _updateNotes = updateNotes,
       _followUpsRepository = followUpsRepository,
       super(const CardDetailsState());

  factory CardDetailsCubit.fromRepository(
    CardsRepository repository,
    int cardId, {
    FollowUpsRepository? followUpsRepository,
  }) => CardDetailsCubit(
    cardId: cardId,
    watchDetails: WatchCardDetails(repository),
    updateNotes: UpdateCardNotes(repository),
    followUpsRepository: followUpsRepository,
  );

  final int _cardId;
  final WatchCardDetails _watchDetails;
  final UpdateCardNotes _updateNotes;
  final FollowUpsRepository? _followUpsRepository;
  StreamSubscription<CardDetails?>? _sub;

  void start() {
    unawaited(_sub?.cancel());
    emit(const CardDetailsState());
    _sub = _watchDetails(_cardId).listen(
      (details) => emit(
        details == null
            ? const CardDetailsState(status: CardDetailsStatus.notFound)
            : CardDetailsState(
                status: CardDetailsStatus.loaded,
                details: details,
              ),
      ),
      onError: (Object _, StackTrace __) =>
          emit(const CardDetailsState(status: CardDetailsStatus.failure)),
    );
  }

  /// Saves the local note. Returns whether it succeeded.
  Future<bool> saveNotes(String text) async {
    try {
      await _updateNotes(_cardId, text);
      return true;
    } catch (_) {
      // The repository already logged it.
      return false;
    }
  }

  Future<bool> addContactAttempt({
    required ContactOutcome outcome,
    required ContactChannel channel,
    String? note,
    String? learnedPhone,
    String? learnedAddress,
  }) async {
    try {
      await _followUpsRepository?.addContactAttempt(
        cardId: _cardId,
        attemptedAt: DateTime.now(),
        outcome: outcome,
        channel: channel,
        note: note,
        learnedPhone: learnedPhone,
        learnedAddress: learnedAddress,
      );
      return _followUpsRepository != null;
    } catch (_) {
      return false;
    }
  }

  Future<bool> addPhone(String phone) async {
    try {
      await _followUpsRepository?.addPhone(_cardId, phone);
      return _followUpsRepository != null;
    } catch (_) {
      return false;
    }
  }

  Future<bool> addAddress(String address) async {
    try {
      await _followUpsRepository?.addAddress(_cardId, address);
      return _followUpsRepository != null;
    } catch (_) {
      return false;
    }
  }

  Future<AppointmentSaveResult> saveAppointment({
    required DateTime date,
    required AppointmentSource source,
    required bool isMandatory,
    String? addressLabel,
    String? note,
  }) async {
    try {
      if (_followUpsRepository == null) {
        return AppointmentSaveResult.repositoryUnavailable;
      }
      return await _followUpsRepository.saveAppointment(
        cardId: _cardId,
        appointmentDate: date,
        source: source,
        createdVia: AppointmentCreatedVia.manual,
        isMandatory: isMandatory,
        addressLabel: addressLabel,
        note: note,
      );
    } catch (_) {
      return AppointmentSaveResult.failure;
    }
  }

  Future<bool> createFollowUp({
    required String title,
    required DateTime dueAt,
    String? note,
  }) async {
    try {
      await _followUpsRepository?.createFollowUp(
        cardId: _cardId,
        title: title,
        dueAt: dueAt,
        note: note,
      );
      return _followUpsRepository != null;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> close() async {
    await _sub?.cancel();
    return super.close();
  }
}
