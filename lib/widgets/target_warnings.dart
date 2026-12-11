import 'package:material_ui/material_ui.dart';

import '../database/data.dart';
import '../l10n/l10n.dart';

class const TargetWarnings(final RebalancePreview preview, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final strings = context.l10n;
    final conflicts = preview.portfolio.conflictingWallets.toList();
    final incomplete = [
      if (preview.incompleteWalletTargets) strings.walletsLabel,
      if (preview.incompleteAssetTargets) strings.allItems,
      ...preview.incompleteWalletNames,
    ];
    final messages = [
      if (conflicts.isNotEmpty)
        '${conflicts.join(', ')} — ${strings.targetConflict}',
      if (incomplete.isNotEmpty)
        '${incomplete.join(', ')} — ${strings.targetTotalWarning}',
    ];
    if (messages.isEmpty) return const SizedBox.shrink();
    final colors = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.errorContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Icon(
            Icons.warning_amber_rounded,
            size: 19,
            color: colors.onErrorContainer,
          ),
          Expanded(
            child: Text(
              messages.join('\n'),
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: colors.onErrorContainer),
            ),
          ),
        ],
      ),
    );
  }
}
