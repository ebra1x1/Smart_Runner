import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smart_runner/core/localization/l10n_extension.dart';
import 'package:smart_runner/core/theme/app_spacing.dart';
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
/// `RepositoryProvider`; opening a card and opening manual custody are
/// delegated to [onOpenCard] and [onManageCustody] so this feature does not
/// depend on the router.
class CardsPage extends StatelessWidget {
  const CardsPage({
    required this.onOpenCard,
    required this.onManageCustody,
    super.key,
  });

  final ValueChanged<int> onOpenCard;
  final VoidCallback onManageCustody;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<CardsCubit>(
      create: (context) =>
          CardsCubit.fromRepository(context.read<CardsRepository>())..start(),
      child: _CardsView(
        onOpenCard: onOpenCard,
        onManageCustody: onManageCustody,
      ),
    );
  }
}

class _CardsView extends StatefulWidget {
  const _CardsView({required this.onOpenCard, required this.onManageCustody});

  final ValueChanged<int> onOpenCard;
  final VoidCallback onManageCustody;

  @override
  State<_CardsView> createState() => _CardsViewState();
}

class _CardsViewState extends State<_CardsView> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();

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
        child: Column(
          children: [
            Expanded(
              child: CustomScrollView(
                controller: _scrollController,
                slivers: [
                  const SliverToBoxAdapter(child: CardsSummaryBar()),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        AppSpacing.md,
                        0,
                        AppSpacing.md,
                        AppSpacing.xs,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              textInputAction: TextInputAction.search,
                              onChanged: context
                                  .read<CardsCubit>()
                                  .setSearchText,
                              decoration: InputDecoration(
                                hintText: l10n.cardsSearchHint,
                                prefixIcon: const Icon(Icons.search),
                                suffixIcon:
                                    ValueListenableBuilder<TextEditingValue>(
                                      valueListenable: _searchController,
                                      builder: (context, value, _) =>
                                          value.text.isEmpty
                                          ? const SizedBox.shrink()
                                          : IconButton(
                                              icon: const Icon(Icons.clear),
                                              onPressed: () {
                                                _searchController.clear();
                                                context
                                                    .read<CardsCubit>()
                                                    .setSearchText('');
                                              },
                                            ),
                                    ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(
                                    AppSpacing.radiusInput,
                                  ),
                                ),
                                isDense: true,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          CardsFilterButton(onReset: _reset),
                        ],
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(child: CardsFilterBar(onReset: _reset)),
                  _CardsSlivers(onOpenCard: widget.onOpenCard, onReset: _reset),
                ],
              ),
            ),
            _ManageCustodyBar(onPressed: widget.onManageCustody),
          ],
        ),
      ),
    );
  }
}

class _ManageCustodyBar extends StatelessWidget {
  const _ManageCustodyBar({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: AppSpacing.md),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            0,
          ),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: onPressed,
              child: Text(context.l10n.cardsManageCustody),
            ),
          ),
        ),
      ),
    );
  }
}

class _CardsSlivers extends StatelessWidget {
  const _CardsSlivers({required this.onOpenCard, required this.onReset});

  final ValueChanged<int> onOpenCard;
  final VoidCallback onReset;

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
            return SliverPadding(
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
                    return CardListItem(
                      key: ValueKey(card.id),
                      card: card,
                      onTap: () => onOpenCard(card.id),
                    );
                  },
                  childCount:
                      state.cards.length + (state.isLoadingMore ? 1 : 0),
                ),
              ),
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
