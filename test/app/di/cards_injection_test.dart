import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:smart_runner/app/di/injection.dart';
import 'package:smart_runner/features/cards/domain/repositories/cards_repository.dart';
import 'package:smart_runner/features/cards/domain/repositories/manual_custody_repository.dart';

import '../../helpers/test_helpers.dart';

void main() {
  test('the cards repository is registered without opening the database', () {
    final getIt = GetIt.asNewInstance();
    addTearDown(getIt.reset);

    configureDependencies(getIt, testConfig);

    expect(getIt.isRegistered<CardsRepository>(), isTrue);
    expect(getIt.isRegistered<ManualCustodyRepository>(), isTrue);
  });
}
