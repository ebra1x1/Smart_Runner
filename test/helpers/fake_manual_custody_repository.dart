import 'dart:async';

import 'package:smart_runner/features/cards/domain/entities/manual_custody.dart';
import 'package:smart_runner/features/cards/domain/repositories/manual_custody_repository.dart';
import 'package:smart_runner/features/cards/domain/usecases/validate_manual_card_input.dart';

/// In-memory fake for widget and cubit tests.
class FakeManualCustodyRepository implements ManualCustodyRepository {
  FakeManualCustodyRepository({
    this.previewResult,
    this.applyResult,
    this.previewError,
    this.applyError,
    this.loadLookupsError,
    this.lookupError,
    this.manualInZipStatus = ManualInZipStatus.available,
    this.applyCompleter,
    this.lookupCompleter,
    List<String>? bankNames,
    List<String>? cardTypes,
  }) : bankNames = List<String>.of(
         bankNames ??
             const [
               'AXA',
               'CIB',
               'QNB',
               'HDB',
               'BM',
               'NBE',
               'BDCA',
               'ADIB',
               'BARAKA',
               'SAIB',
             ],
       ),
       cardTypes = List<String>.of(
         cardTypes ?? const ['Credit', 'Debit', 'Prepaid'],
       );

  List<String> bankNames;
  List<String> cardTypes;
  ManualCustodyPreview? previewResult;
  ManualCustodyResult? applyResult;
  Object? previewError;
  Object? applyError;
  Object? loadLookupsError;
  Object? lookupError;
  ManualInZipStatus manualInZipStatus;
  Completer<ManualCustodyResult>? applyCompleter;
  Completer<ManualInZipStatus>? lookupCompleter;
  String? lastLookupZip;
  int lookupCallCount = 0;
  int applyCallCount = 0;

  ManualCustodyAction? lastPreviewAction;
  String? lastPreviewInput;
  DateTime? lastPreviewStartDate;
  ManualCardInput? lastPreviewCard;
  ManualCustodyAction? lastApplyAction;
  String? lastApplyInput;
  DateTime? lastApplyStartDate;
  ManualCardInput? lastApplyCard;

  @override
  Future<List<String>> loadBankNames() async {
    if (loadLookupsError != null) throw loadLookupsError!;
    return List<String>.unmodifiable(bankNames);
  }

  @override
  Future<List<String>> loadCardTypes() async {
    if (loadLookupsError != null) throw loadLookupsError!;
    return List<String>.unmodifiable(cardTypes);
  }

  @override
  Future<String> addBankName(String name) async {
    final trimmed = name.trim();
    final issue = validateLookupOptionName(trimmed, existingNames: bankNames);
    if (issue != null) throw ManualCustodyValidationException(issue);
    bankNames.add(trimmed);
    return trimmed;
  }

  @override
  Future<String> addCardType(String name) async {
    final trimmed = name.trim();
    final issue = validateLookupOptionName(trimmed, existingNames: cardTypes);
    if (issue != null) throw ManualCustodyValidationException(issue);
    cardTypes.add(trimmed);
    return trimmed;
  }

  @override
  Future<ManualInZipStatus> lookupManualInZip(String zip5) async {
    lookupCallCount++;
    lastLookupZip = zip5;
    if (lookupError != null) throw lookupError!;
    if (lookupCompleter != null) return lookupCompleter!.future;
    return manualInZipStatus;
  }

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
            ManualCustodyItem(
              rawZip5: 'AB12C',
              normalizedZip5: 'AB12C',
              status: switch (action) {
                ManualCustodyAction.addToCustody =>
                  ManualCustodyItemStatus.created,
                ManualCustodyAction.removeFromCustody =>
                  ManualCustodyItemStatus.removed,
                ManualCustodyAction.restoreRemoved =>
                  ManualCustodyItemStatus.restored,
              },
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
    applyCallCount++;
    lastApplyAction = action;
    lastApplyInput = zip5Input;
    lastApplyStartDate = custodyStart;
    lastApplyCard = card;
    if (applyCompleter != null) return applyCompleter!.future;
    if (applyError != null) throw applyError!;
    return applyResult ??
        ManualCustodyResult(
          action: action,
          items: [
            ManualCustodyItem(
              rawZip5: 'AB12C',
              normalizedZip5: 'AB12C',
              status: switch (action) {
                ManualCustodyAction.addToCustody =>
                  ManualCustodyItemStatus.created,
                ManualCustodyAction.removeFromCustody =>
                  ManualCustodyItemStatus.removed,
                ManualCustodyAction.restoreRemoved =>
                  ManualCustodyItemStatus.restored,
              },
            ),
          ],
        );
  }
}
