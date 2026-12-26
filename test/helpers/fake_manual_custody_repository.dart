import 'package:smart_runner/features/cards/domain/entities/manual_custody.dart';
import 'package:smart_runner/features/cards/domain/repositories/manual_custody_repository.dart';

/// In-memory fake for widget and cubit tests.
class FakeManualCustodyRepository implements ManualCustodyRepository {
  FakeManualCustodyRepository({
    this.previewResult,
    this.applyResult,
    this.previewError,
    this.applyError,
  });

  ManualCustodyPreview? previewResult;
  ManualCustodyResult? applyResult;
  Object? previewError;
  Object? applyError;

  ManualCustodyAction? lastPreviewAction;
  String? lastPreviewInput;
  DateTime? lastPreviewStartDate;
  ManualCardInput? lastPreviewCard;
  ManualCustodyAction? lastApplyAction;
  String? lastApplyInput;
  DateTime? lastApplyStartDate;
  ManualCardInput? lastApplyCard;

  @override
  Future<ManualCustodyPreview> preview({
    required ManualCustodyAction action,
    required String zip5Input,
    DateTime? custodyStart,
    ManualCardInput? card,
  }) async {
    lastPreviewAction = action;
    lastPreviewInput = zip5Input;
    lastPreviewStartDate = custodyStart;
    lastPreviewCard = card;
    if (previewError != null) throw previewError!;
    return previewResult ??
        ManualCustodyPreview(
          action: action,
          items: [
            const ManualCustodyItem(
              rawZip5: 'AB12C',
              normalizedZip5: 'AB12C',
              status: ManualCustodyItemStatus.created,
            ),
          ],
        );
  }

  @override
  Future<ManualCustodyResult> apply({
    required ManualCustodyAction action,
    required String zip5Input,
    DateTime? custodyStart,
    ManualCardInput? card,
  }) async {
    lastApplyAction = action;
    lastApplyInput = zip5Input;
    lastApplyStartDate = custodyStart;
    lastApplyCard = card;
    if (applyError != null) throw applyError!;
    return applyResult ??
        ManualCustodyResult(
          action: action,
          items: [
            const ManualCustodyItem(
              rawZip5: 'AB12C',
              normalizedZip5: 'AB12C',
              status: ManualCustodyItemStatus.created,
            ),
          ],
        );
  }
}
