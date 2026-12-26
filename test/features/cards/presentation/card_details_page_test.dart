import 'package:flutter_test/flutter_test.dart';
import 'package:smart_runner/app/router/app_router.dart';
import 'package:smart_runner/features/cards/presentation/pages/card_details_page.dart';

import '../../../helpers/fake_cards_repository.dart';
import '../../../helpers/test_helpers.dart';

void main() {
  Future<FakeCardsRepository> openDetails(WidgetTester tester) async {
    useWideScreen(tester);
    final repo = FakeCardsRepository();
    repo.detailsById[1] = buildDetails();
    await pumpApp(
      tester,
      cardsRepository: repo,
      createRouter: () =>
          createAppRouter(initialLocation: '/cards/1'),
    );
    return repo;
  }

  testWidgets('card details page renders correctly',
      (tester) async {
    await openDetails(tester);
    expect(find.byType(CardDetailsPage), findsOneWidget);
  });
}
