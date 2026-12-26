import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:smart_runner/core/localization/l10n_extension.dart';
import 'package:smart_runner/core/theme/app_spacing.dart';
import 'package:smart_runner/features/cards/domain/entities/card_summary.dart';
import 'package:smart_runner/features/cards/domain/repositories/cards_repository.dart';
import 'package:smart_runner/features/cards/presentation/cubit/cards_cubit.dart';
import 'package:smart_runner/features/cards/presentation/cubit/cards_state.dart';
import 'package:smart_runner/features/cards/presentation/widgets/card_list_item.dart';
import 'package:smart_runner/features/cards/presentation/widgets/cards_filter_bar.dart';
import 'package:smart_runner/features/cards/presentation/widgets/cards_summary_bar.dart';

/// Cards / Custody tab body. Its title comes from the app shell.
///
/// The [CardsCubit] is created here through `BlocProvider`, so it is closed
/// automatically. The repository is supplied by the app root through
/// `RepositoryProvider`; opening a card is delegated to [onOpenCard] so this
/// feature does not depend on the router.
class CardsPage extends StatelessWidget {
  const CardsPage({required this.onOpenCard, super.key});

  final ValueChanged<int> onOpenCard;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<CardsCubit>(
      create: (context) =>
          CardsCubit.fromRepository(context.read<CardsRepository>())..start(),
      child: _CardsView(onOpenCard: onOpenCard),
    );
  }
}

class _CardsView extends StatefulWidget {
  const _CardsView({required this.onOpenCard});

  final ValueChanged<int> onOpenCard;

  @override
  State<_CardsView> createState() => _CardsViewState();
}

class _CardsViewState extends State<_CardsView> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  final Set<int> _selectedCardIds = {};
  CardsState? _selectionState;
  bool _isRemovingSelected = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _syncSelection(BuildContext context, CardsState state) {
    final previous = _selectionState;
    _selectionState = state;
    final queryChanged =
        previous != null &&
        state.query.copyWith(limit: previous.query.limit) != previous.query;
    final eligibleIds = state.cards
        .where((card) => card.custodyStatus == CustodyStatus.notInLatestFile)
        .map((card) => card.id)
        .toSet();
    final nextSelection = queryChanged
        ? <int>{}
        : _selectedCardIds.intersection(eligibleIds);
    if (queryChanged || nextSelection.length != _selectedCardIds.length) {
      setState(() {
        _selectedCardIds
          ..clear()
          ..addAll(nextSelection);
      });
    }
  }

  void _toggleSelection(int cardId, bool selected) {
    setState(() {
      if (selected) {
        _selectedCardIds.add(cardId);
      } else {
        _selectedCardIds.remove(cardId);
      }
    });
  }

  void _toggleSelectAll(List<CardSummary> eligibleCards) {
    final ids = eligibleCards.map((card) => card.id).toSet();
    final allSelected = ids.isNotEmpty && ids.every(_selectedCardIds.contains);
    setState(() {
      if (allSelected) {
        _selectedCardIds.removeAll(ids);
      } else {
        _selectedCardIds.addAll(ids);
      }
    });
  }

  Future<void> _removeSelectedCards() async {
    if (_isRemovingSelected) return;
    final cardsCubit = context.read<CardsCubit>();
    final eligibleIds = cardsCubit.state.cards
        .where((card) => card.custodyStatus == CustodyStatus.notInLatestFile)
        .map((card) => card.id)
        .toSet();
    final selectedIds = _selectedCardIds
        .where(eligibleIds.contains)
        .toList(growable: false);
    if (selectedIds.isEmpty) return;

    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.cardsRemoveSelectedTitle),
        content: Text(l10n.cardsRemoveSelectedConfirmation(selectedIds.length)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.notesCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.cardsRemoveSelected),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isRemovingSelected = true);
    try {
      final removedCount = await context
          .read<CardsRepository>()
          .removeMissingCardsFromCustody(selectedIds);
      if (!mounted) return;
      setState(() {
        _isRemovingSelected = false;
        _selectedCardIds.removeAll(selectedIds);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.cardsRemovedSelected(removedCount))),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isRemovingSelected = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.cardsRemoveSelectedFailed)));
    }
  }

  void _onScroll() {
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 400) {
      context.read<CardsCubit>().loadMore();
    }
  }

  void _reset() {
    _searchController.clear();
    context.read<CardsCubit>().resetFilters();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: BlocListener<CardsCubit, CardsState>(
          listenWhen: (previous, current) =>
              previous.query != current.query ||
              !identical(previous.cards, current.cards),
          listener: _syncSelection,
          child: CustomScrollView(
            controller: _scrollController,
            slivers: [
              const SliverToBoxAdapter(child: CardsSummaryBar()),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    0,
                    AppSpacing.md,
                    AppSpacing.xs,
                  ),
                  child: TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    onChanged: context.read<CardsCubit>().setSearchText,
                    decoration: InputDecoration(
                      hintText: l10n.cardsSearchHint,
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: ValueListenableBuilder<TextEditingValue>(
                        valueListenable: _searchController,
                        builder: (context, value, _) => value.text.isEmpty
                            ? const SizedBox.shrink()
                            : IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  _searchController.clear();
                                  context.read<CardsCubit>().setSearchText('');
                                },
                              ),
                      ),
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(child: CardsFilterBar(onReset: _reset)),
              _CardsSlivers(
                onOpenCard: widget.onOpenCard,
                onReset: _reset,
                selectedCardIds: _selectedCardIds,
                isRemovingSelected: _isRemovingSelected,
                onToggleSelection: _toggleSelection,
                onToggleSelectAll: _toggleSelectAll,
                onRemoveSelected: _removeSelectedCards,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CardsSlivers extends StatelessWidget {
  const _CardsSlivers({
    required this.onOpenCard,
    required this.onReset,
    required this.selectedCardIds,
    required this.isRemovingSelected,
    required this.onToggleSelection,
    required this.onToggleSelectAll,
    required this.onRemoveSelected,
  });

  final ValueChanged<int> onOpenCard;
  final VoidCallback onReset;
  final Set<int> selectedCardIds;
  final bool isRemovingSelected;
  final void Function(int cardId, bool selected) onToggleSelection;
  final ValueChanged<List<CardSummary>> onToggleSelectAll;
  final VoidCallback onRemoveSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocBuilder<CardsCubit, CardsState>(
      buildWhen: (p, c) =>
          p.status != c.status ||
          !identical(p.cards, c.cards) ||
          p.isLoadingMore != c.isLoadingMore ||
          p.query.hasActiveCriteria != c.query.hasActiveCriteria,
      builder: (context, state) {
        switch (state.status) {
          case CardsStatus.loading:
            return const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: CircularProgressIndicator()),
            );
          case CardsStatus.failure:
            return SliverFillRemaining(
              hasScrollBody: false,
              child: _Message(
                icon: Icons.error_outline,
                title: l10n.errorUnexpected,
                action: FilledButton.tonal(
                  onPressed: context.read<CardsCubit>().retry,
                  child: Text(l10n.cardsRetry),
                ),
              ),
            );
          case CardsStatus.success:
            if (state.cards.isEmpty) {
              return SliverFillRemaining(
                hasScrollBody: false,
                child: state.query.hasActiveCriteria
                    ? _Message(
                        icon: Icons.search_off_outlined,
                        title: l10n.cardsNoResultsTitle,
                        description: l10n.cardsNoResultsDescription,
                        action: TextButton(
                          onPressed: onReset,
                          child: Text(l10n.cardsResetFilters),
                        ),
                      )
                    : _Message(
                        icon: Icons.credit_card_off_outlined,
                        title: l10n.cardsEmptyTitle,
                        description: l10n.cardsEmptyDescription,
                      ),
              );
            }
            final eligibleCards = state.cards
                .where(
                  (card) => card.custodyStatus == CustodyStatus.notInLatestFile,
                )
                .toList(growable: false);
            final eligibleIds = eligibleCards.map((card) => card.id).toSet();
            final allEligibleSelected =
                eligibleIds.isNotEmpty &&
                eligibleIds.every(selectedCardIds.contains);
            final selectedCount = selectedCardIds
                .intersection(eligibleIds)
                .length;
            return SliverMainAxisGroup(
              slivers: [
                if (selectedCount > 0)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.xs,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.cardsSelectedCount(selectedCount),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ),
                          TextButton(
                            onPressed: isRemovingSelected
                                ? null
                                : () => onToggleSelectAll(eligibleCards),
                            child: Text(
                              allEligibleSelected
                                  ? l10n.cardsDeselectAll
                                  : l10n.cardsSelectAll,
                            ),
                          ),
                          IconButton(
                            tooltip: l10n.cardsRemoveSelected,
                            onPressed: isRemovingSelected
                                ? null
                                : onRemoveSelected,
                            icon: isRemovingSelected
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.remove_circle_outline),
                          ),
                        ],
                      ),
                    ),
                  ),
                SliverPadding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        if (index >= state.cards.length) {
                          return const Padding(
                            padding: EdgeInsets.all(AppSpacing.md),
                            child: Center(child: CircularProgressIndicator()),
                          );
                        }
                        final card = state.cards[index];
                        final isSelectable =
                            card.custodyStatus == CustodyStatus.notInLatestFile;
                        final isSelected = selectedCardIds.contains(card.id);
                        return CardListItem(
                          key: ValueKey(card.id),
                          card: card,
                          onTap: () {
                            if (selectedCount > 0 && isSelectable) {
                              if (!isRemovingSelected) {
                                onToggleSelection(card.id, !isSelected);
                              }
                            } else {
                              onOpenCard(card.id);
                            }
                          },
                          isSelectable: isSelectable,
                          isSelected: isSelected,
                          onSelectionChanged:
                              isSelectable && !isRemovingSelected
                              ? (selected) =>
                                    onToggleSelection(card.id, selected)
                              : null,
                        );
                      },
                      childCount:
                          state.cards.length + (state.isLoadingMore ? 1 : 0),
                    ),
                  ),
                ),
              ],
            );
        }
      },
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    this.description,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? description;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: theme.colorScheme.primary),
            const SizedBox(height: AppSpacing.md),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            if (description != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                description!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
            ],
            if (action != null) ...[
              const SizedBox(height: AppSpacing.md),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}
