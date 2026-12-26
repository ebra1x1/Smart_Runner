import 'package:flutter_test/flutter_test.dart';
import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:smart_runner/features/cards/domain/entities/manual_custody.dart';
import 'package:smart_runner/features/cards/presentation/cubit/manual_custody_cubit.dart';
import 'package:smart_runner/features/cards/presentation/cubit/manual_custody_state.dart';

import '../../../../helpers/fake_manual_custody_repository.dart';

void main() {
  final now = DateTime(2026, 12, 25, 9, 0);
  late FakeManualCustodyRepository repo;
  late ManualCustodyCubit cubit;

  setUp(() {
    repo = FakeManualCustodyRepository();
    cubit = ManualCustodyCubit(repository: repo, now: () => now);
  });

  tearDown(() => cubit.close());

  void fillAddForm({
    String zip5 = 'ab12c',
    String name = 'Customer Name',
    String runnerCode = 'X25',
  }) {
    cubit
      ..setZip5Input(zip5)
      ..setCustomerName(name)
      ..setCardType(CardType.CIB)
      ..setDestination(DeliveryDestination.customer)
      ..setAddress('Some street');
  }

  test('starts editable with today as the default custody start date', () {
    expect(cubit.state.action, ManualCustodyAction.addToCustody);
    expect(cubit.state.custodyStart, DateTime(2026, 12, 25));
    expect(cubit.state.status, ManualCustodyStatus.editing);
    expect(cubit.state.canReview, isFalse);
    expect(cubit.state.canApply, isFalse);
  });

  test(
    'review then apply passes the manual card input for IN and publishes results',
    () async {
      fillAddForm();
      expect(cubit.state.canReview, isTrue);
      await cubit.review(runnerCode: 'X25');
      expect(cubit.state.status, ManualCustodyStatus.previewed);
      expect(repo.lastPreviewCard, isNotNull);
      expect(repo.lastPreviewCard!.customerName, 'Customer Name');
      expect(repo.lastPreviewCard!.cardType, 'CIB');
      expect(repo.lastPreviewCard!.runnerCode, 'X25');
      expect(repo.lastPreviewCard!.destination,
          DeliveryDestination.customer);
      expect(repo.lastPreviewCard!.custodyStart, DateTime(2026, 12, 25));
      expect(cubit.state.canApply, isTrue);

      await cubit.apply(runnerCode: 'X25');
      expect(cubit.state.status, ManualCustodyStatus.success);
      expect(cubit.state.result!.appliedCount, 1);
      expect(repo.lastApplyCard, isNotNull);
    },
  );

  test('IN review is blocked while required fields are missing', () async {
    cubit.setZip5Input('AB12C');
    await cubit.review(runnerCode: 'X25');
    expect(cubit.state.status, ManualCustodyStatus.validationError);
    expect(
      cubit.state.validationReason,
      ManualCustodyValidationReason.missingCustomerName,
    );

    cubit.setCustomerName('Customer');
    await cubit.review(runnerCode: 'X25');
    expect(cubit.state.status, ManualCustodyStatus.validationError);
    expect(
      cubit.state.validationReason,
      ManualCustodyValidationReason.missingCardType,
    );

    cubit.setCardType(CardType.NBE);
    await cubit.review(runnerCode: '');
    expect(cubit.state.status, ManualCustodyStatus.validationError);
    expect(
      cubit.state.validationReason,
      ManualCustodyValidationReason.missingRunnerCode,
    );

    await cubit.review(runnerCode: 'X25');
    expect(cubit.state.status, ManualCustodyStatus.previewed);
    expect(repo.lastPreviewCard, isNotNull);
  });

  test('OUT and RESTORE keep the bulk ZIP5 flow without a manual card', () async {
    cubit.setAction(ManualCustodyAction.removeFromCustody);
    cubit.setZip5Input('AB12C');
    await cubit.review(runnerCode: 'X25');
    expect(cubit.state.status, ManualCustodyStatus.previewed);
    expect(repo.lastPreviewCard, isNull);
    expect(repo.lastPreviewInput, 'AB12C');
  });

  test(
    'changing action or input clears the preview and confirmation',
    () async {
      cubit.setZip5Input('AB12C');
      cubit.setAction(ManualCustodyAction.removeFromCustody);
      await cubit.review(runnerCode: 'X25');
      expect(cubit.state.preview, isNotNull);

      cubit.setAction(ManualCustodyAction.restoreRemoved);
      expect(cubit.state.preview, isNull);
      expect(cubit.state.status, ManualCustodyStatus.editing);

      await cubit.review(runnerCode: 'X25');
      expect(
        cubit.state.preview!.action,
        ManualCustodyAction.restoreRemoved,
      );
      cubit.setZip5Input('CD34E');
      expect(cubit.state.preview, isNull);
    },
  );

  test(
    'validation and repository failures expose localized reason or failure state',
    () async {
      cubit.setZip5Input('AB12C');
      cubit.setAction(ManualCustodyAction.removeFromCustody);
      repo.previewError = const ManualCustodyValidationException(
        ManualCustodyValidationReason.futureStartDate,
      );
      await cubit.review(runnerCode: 'X25');
      expect(cubit.state.status, ManualCustodyStatus.validationError);
      expect(
        cubit.state.validationReason,
        ManualCustodyValidationReason.futureStartDate,
      );

      repo.previewError = StateError('sensitive database detail');
      cubit.setCustodyStart(DateTime(2026, 12, 20));
      await cubit.review(runnerCode: 'X25');
      expect(cubit.state.status, ManualCustodyStatus.failure);
      expect(cubit.state.preview, isNull);

      repo.previewError = null;
      await cubit.review(runnerCode: 'X25');
      repo.applyError = const ManualCustodyStaleStateException();
      await cubit.apply(runnerCode: 'X25');
      expect(cubit.state.status, ManualCustodyStatus.failure);
      expect(cubit.state.preview, isNull);
    },
  );

  test('preview with no eligible cards cannot be applied', () async {
    repo.previewResult = const ManualCustodyPreview(
      action: ManualCustodyAction.addToCustody,
      items: [
        ManualCustodyItem(
          rawZip5: 'AB12C',
          normalizedZip5: 'AB12C',
          status: ManualCustodyItemStatus.alreadyExists,
        ),
      ],
    );
    fillAddForm();
    await cubit.review(runnerCode: 'X25');
    expect(cubit.state.canApply, isFalse);
    await cubit.apply(runnerCode: 'X25');
    expect(repo.lastApplyInput, isNull);
  });
}
