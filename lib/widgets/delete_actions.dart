import 'package:beamer/beamer.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../util/error_handler.dart';

Future<bool> confirmDelete(BuildContext context, String name) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.dialogDelete),
        content: Text('$name\n\n${context.l10n.confirmDeleteContents}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.dialogCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.dialogDelete),
          ),
        ],
      ),
    ) ==
    true;

void showDeleted(
  BuildContext context,
  String name,
  Future<void> Function() undo,
) => showUndo(context, context.l10n.deleted(name), undo);

void showUndo(
  BuildContext context,
  String message,
  Future<void> Function() undo, {
  Duration duration = const Duration(seconds: 4),
}) {
  final messenger = ScaffoldMessenger.of(context);
  final strings = context.l10n;
  var restoring = false;
  messenger.showSnackBar(
    SnackBar(
      content: Text(message, maxLines: 2, overflow: TextOverflow.ellipsis),
      duration: duration,
      persist: MediaQuery.accessibleNavigationOf(context),
      action: SnackBarAction(
        label: strings.undo,
        onPressed: () async {
          if (restoring) return;
          restoring = true;
          try {
            await undo();
          } catch (_) {
            if (messenger.mounted) {
              messenger.showSnackBar(
                SnackBar(content: Text(strings.operationFailed)),
              );
            }
          }
        },
      ),
    ),
  );
}

final _deletingRoutes = Expando<bool>();

bool isDeletingRoute(ModalRoute<dynamic> route) =>
    _deletingRoutes[route] == true;

Future<bool> deleteAndClose(
  BuildContext context,
  String name,
  Future<Future<void> Function()> Function() delete,
) async {
  final route = ModalRoute.of(context);
  if (route != null) _deletingRoutes[route] = true;
  final Future<void> Function() undo;
  try {
    undo = await delete();
  } catch (_) {
    if (route != null) _deletingRoutes[route] = null;
    if (context.mounted) {
      showErrorSnackbar(context, context.l10n.operationFailed);
    }
    return false;
  }

  if (context.mounted) {
    showDeleted(context, name, undo);
    if (route?.isCurrent == true) {
      Beamer.of(context).beamToReplacementNamed('/');
    }
  }
  return true;
}
