import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_runner/app/router/route_names.dart';
import 'package:smart_runner/core/localization/l10n_extension.dart';

/// PROVISIONAL entry point to the pages whose navigation placement Task 1 has
/// not decided yet (OQ-043): Excel import, Route, Closing. Settings is here
/// only because the foundation needs a place for language and theme.
class ProvisionalMenuButton extends StatelessWidget {
  const ProvisionalMenuButton({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return PopupMenuButton<String>(
      tooltip: l10n.menuMore,
      onSelected: (routeName) => context.pushNamed(routeName),
      itemBuilder: (context) => [
        PopupMenuItem(
          value: RouteNames.excelImport,
          child: Text(l10n.titleExcelImport),
        ),
        PopupMenuItem(
          value: RouteNames.manualCustody,
          child: Text(l10n.titleManualCustody),
        ),
        PopupMenuItem(value: RouteNames.route, child: Text(l10n.titleRoute)),
        PopupMenuItem(
          value: RouteNames.closing,
          child: Text(l10n.titleClosing),
        ),
        PopupMenuItem(
          value: RouteNames.settings,
          child: Text(l10n.titleSettings),
        ),
      ],
    );
  }
}
