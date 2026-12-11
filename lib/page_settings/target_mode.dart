import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../blocs/data_bloc.dart';
import '../database/data.dart';
import '../l10n/l10n.dart';
import '../util/error_handler.dart';

Future<void> changeTargetMode(BuildContext context, FullData data) async {
  final db = context.read<DataCubit>().db;
  final strings = context.l10n;
  var convert = false;
  if (data.hasAssetTargets) {
    final available = data.convertedTargets != null;
    final choice = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(strings.relativeTarget),
        content: Text(
          [
            data.settings.relativeTarget
                ? strings.globalBasis
                : strings.walletBasis,
            available ? strings.convertExplanation : strings.keepExplanation,
          ].join('\n\n'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(strings.dialogCancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(strings.keepNumbers),
          ),
          if (available)
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(strings.convertTargets),
            ),
        ],
      ),
    );
    if (choice == null || !context.mounted) return;
    convert = choice;
  }
  try {
    await db.changeTargetMode(data, convert: convert);
  } catch (_) {
    if (context.mounted) showErrorSnackbar(context, strings.operationFailed);
  }
}
