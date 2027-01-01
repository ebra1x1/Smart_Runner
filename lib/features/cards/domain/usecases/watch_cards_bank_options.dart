import 'package:smart_runner/features/cards/domain/entities/cards_bank_options.dart';
import 'package:smart_runner/features/cards/domain/repositories/cards_repository.dart';

class WatchCardsBankOptions {
  const WatchCardsBankOptions(this._repository);

  final CardsRepository _repository;

  Stream<CardsBankOptions> call() => _repository.watchBankOptions();
}
