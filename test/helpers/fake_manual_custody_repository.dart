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
    this.outSearchError,
    this.outSearchResults = const [],
    this.restoreSearchError,
    this.restoreSearchResults = const [],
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
  Object? outSearchError;
  List<ManualCustodyCardOption> outSearchResults;
  Object? restoreSearchError;
  List<ManualCustodyCardOption> restoreSearchResults;
  Future<List<ManualCustodyCardOption>> Function(String query, int limit)?
  onOutSearch;
  Future<List<ManualCustodyCardOption>> Function(String query, int limit)?
  onRestoreSearch;
  String? lastLookupZip;
  int lookupCallCount = 0;
  int applyCallCount = 0;
  int outSearchCallCount = 0;
  String? lastOutSearchQuery;
  int? lastOutSearchLimit;
  int restoreSearchCallCount = 0;
  String? lastRestoreSearchQuery;
  int? lastRestoreSearchLimit;

  ManualCustodyAction? lastPreviewAction;
  String? lastPreviewInput;
  DateTime? lastPreviewStartDate;
  ManualCardInput? lastPreviewCard;
  String? lastPreviewRunnerCode;
  String? lastPreviewReceivingCode;
  ManualCustodyAction? lastApplyAction;
  String? lastApplyInput;
  DateTime? lastApplyStartDate;
  ManualCardInput? lastApplyCard;
  String? lastApplyRunnerCode;
  String? lastApplyReceivingCode;
  List<String>? lastApplyExpectedEligibleZip5s;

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
  Future<List<ManualCustodyCardOption>> searchOutEligibleCards(
    String query, {
    int limit = manualCustodyOutSearchLimit,
  }) async {
    outSearchCallCount++;
    lastOutSearchQuery = query;
    lastOutSearchLimit = limit;
    if (onOutSearch != null) return onOutSearch!(query, limit);
    if (outSearchError != null) throw outSearchError!;
    return outSearchResults;
  }

  @override
  Future<List<ManualCustodyCardOption>> searchRemovedCards(
    String query, {
    int limit = manualCustodyOutSearchLimit,
  }) async {
    restoreSearchCallCount++;
    lastRestoreSearchQuery = query;
    lastRestoreSearchLimit = limit;
    if (onRestoreSearch != null) return onRestoreSearch!(query, limit);
    if (restoreSearchError != null) throw restoreSearchError!;
    return restoreSearchResults;
  }

  @override
  Future<ManualCustodyPreview> preview({
    required ManualCustodyAction action,
    required String zip5Input,
    DateTime? custodyStart,
    ManualCardInput? card,
    String? runnerCode,
    String? receivingDistributorCode,
  }) async {
    lastPreviewAction = action;
    lastPreviewInput = zip5Input;
    lastPreviewStartDate = custodyStart;
    lastPreviewCard = card;
    lastPreviewRunnerCode = runnerCode;
    lastPreviewReceivingCode = receivingDistributorCode;
    if (previewError != null) throw previewError!;
    return previewResult ??
        ManualCustodyPreview(
          action: action,
          receivingDistributorCode:
              action == ManualCustodyAction.removeFromCustody
              ? receivingDistributorCode
              : null,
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
    String? runnerCode,
    String? receivingDistributorCode,
    List<String>? expectedEligibleZip5s,
  }) async {
    applyCallCount++;
    lastApplyAction = action;
    lastApplyInput = zip5Input;
    lastApplyStartDate = custodyStart;
    lastApplyCard = card;
    lastApplyRunnerCode = runnerCode;
    lastApplyReceivingCode = receivingDistributorCode;
    lastApplyExpectedEligibleZip5s = expectedEligibleZip5s;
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
