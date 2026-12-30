/// Route names, used with `context.goNamed` / `pushNamed`.
abstract final class RouteNames {
  static const String today = 'today';
  static const String cards = 'cards';
  static const String cardDetails = 'card-details';
  static const String followUps = 'follow-ups';
  static const String route = 'route';
  static const String closing = 'closing';
  static const String excelImport = 'excel-import';
  static const String manualCustody = 'manual-custody';
  static const String settings = 'settings';
}

/// Route paths. Only the three tab paths are CONFIRMED by Task 1
/// (Today, Cards/Custody, Follow-ups). The others are PROVISIONAL because
/// the navigation placement of Route, Closing and Import is open (OQ-043).
/// `cardDetails` is a full-screen page above the shell (Task 4).
abstract final class RoutePaths {
  static const String today = '/today';
  static const String cards = '/cards';
  static const String cardDetails = '/cards/:id';
  static const String followUps = '/follow-ups';
  static const String route = '/route';
  static const String closing = '/closing';
  static const String excelImport = '/excel-import';
  static const String manualCustody = '/manual-custody';
  static const String settings = '/settings';
}
