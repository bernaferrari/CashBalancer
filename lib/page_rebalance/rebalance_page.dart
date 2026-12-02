import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../app/theme.dart';
import '../blocs/data_bloc.dart';
import '../database/data.dart';
import '../database/database.dart' show Item;
import '../l10n/l10n.dart';
import '../util/currency.dart';
import '../util/numbers.dart';
import '../util/wallet_colors.dart';
import '../widgets/delete_actions.dart';
import '../widgets/dialog_screen_base.dart';
import '../widgets/ledger.dart';
import '../widgets/expressive.dart';
import '../util/error_handler.dart';
import 'rebalance_plan.dart';

class const RebalancePage({super.key}) extends StatefulWidget {
  @override
  State<RebalancePage> createState() => _RebalancePageState();
}

class _RebalancePageState extends State<RebalancePage> {
  final TextEditingController _amountController = TextEditingController();

  bool _applying = false;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DataCubit, FullData?>(
      builder: (context, state) {
        if (state == null) {
          return const SizedBox.shrink();
        }

        final l = context.ledger;
        final currency = state.settings.currencySymbol;
        final digits = currencyDigits(currency);
        final scale = math.pow(10, digits).toDouble();
        final wide = DialogScreenBase.supportsColumns(context);
        final buyOnly = state.settings.buyOnly;

        final parsedDeposit = double.tryParse(_amountController.text);
        final explicitDeposit =
            _amountController.text.isEmpty ||
            (parsedDeposit != null &&
                parsedDeposit.isFinite &&
                parsedDeposit >= 0 &&
                (state.totalValue + parsedDeposit).isFinite);
        final deposit = parsedDeposit != null && explicitDeposit
            ? parsedDeposit
            : 0.0;
        final byItem = state.hasAssetTargets;
        final relative = state.settings.relativeTarget && byItem;
        final targetedItems = state.allItems.where(
          (item) => item.targetPercent >= 0,
        );
        final targetedWallets = state.walletsMap.values.where(
          (wallet) => wallet.targetPercent >= 0,
        );
        final hasTargets = byItem || targetedWallets.isNotEmpty;
        final holdings = byItem ? state.assetHoldings : state.walletHoldings;
        final autoFillCash = relative
            ? null
            : minimumBuyOnlyCash(holdings, state.totalValue);
        final plan = state.rebalance(deposit);
        final activeDeltas = plan.deltas;
        final changes = {
          for (final item in targetedItems)
            if ((activeDeltas[item.id] ?? 0) != 0)
              item: item.afterTrade(activeDeltas[item.id]!),
        };
        final invalidTrade = changes.containsValue(null);
        final walletTargetsIncomplete =
            (relative || !byItem) &&
            targetsIncomplete(
              targetedWallets.map((wallet) => wallet.targetPercent),
            );
        final assetTargetsIncomplete =
            !relative &&
            byItem &&
            targetsIncomplete(targetedItems.map((item) => item.targetPercent));

        final notices = [
          if (!explicitDeposit || !plan.isFinite) context.l10n.invalidValue,
          if (walletTargetsIncomplete)
            '${context.l10n.walletsLabel}: ${context.l10n.targetTotalWarning}',
          if (assetTargetsIncomplete)
            '${context.l10n.allItems}: ${context.l10n.targetTotalWarning}',
          if (relative)
            for (final wallet in state.walletsMap.values)
              if (targetsIncomplete(
                (state.walletsItems[wallet.id] ?? const <ItemData>[]).map(
                  (item) => item.targetPercent,
                ),
              ))
                '${wallet.name}: ${context.l10n.targetTotalWarning}',
          if (invalidTrade) context.l10n.tradeRequiresPrice,
        ];

        final rows = <_AllocationTile>[
          if (!byItem)
            for (final wallet in targetedWallets)
              _AllocationTile(
                name: wallet.name,
                color: walletSeed(wallet.colorName),
                share: state.totalValue > 0
                    ? wallet.totalValue / state.totalValue
                    : 0,
                delta: activeDeltas[wallet.id] ?? 0,
                targetPercent: wallet.targetPercent,
                currency: currency,
                onTap: () => context.go('/rebalance/editWallet/${wallet.id}'),
              )
          else
            for (final item in targetedItems)
              _AllocationTile(
                name: item.name,
                color: item.colorIn(context),
                share: () {
                  final base = relative
                      ? state.walletsMap[item.walletId]?.totalValue ?? 0
                      : state.totalValue;
                  return base > 0 ? item.totalValue / base : 0.0;
                }(),
                delta: activeDeltas[item.id] ?? 0,
                quantity: item.quantity,
                nextQuantity: item.isBalance ? null : changes[item]?.quantity,
                targetPercent: item.targetPercent,
                currency: currency,
                onTap: () => context.go('/rebalance/editItem/${item.id}'),
              ),
        ];
        rows.sort((a, b) {
          final amount = b.delta.abs().compareTo(a.delta.abs());
          return amount != 0 ? amount : a.name.compareTo(b.name);
        });
        final tradeSections = [
          (context.l10n.buy, rows.where((row) => row.delta > 0).toList()),
          (context.l10n.sell, rows.where((row) => row.delta < 0).toList()),
          (context.l10n.hold, rows.where((row) => row.delta == 0).toList()),
        ];

        return DialogScreenBase(
          appBarTitle: context.l10n.rebalanceCalculator,
          bottom: [
            if (changes.isNotEmpty)
              FilledButton(
                onPressed:
                    _applying ||
                        !explicitDeposit ||
                        !plan.isFinite ||
                        invalidTrade ||
                        plan.unallocated < 0
                    ? null
                    : () => _reviewAndApply(state, plan, changes),
                child: Text(context.l10n.reviewTrades),
              ),
          ],
          sidePanel: [
            if (hasTargets) ...[
              _PlanTotals(plan: plan, currency: currency),
              const SizedBox(height: 12),
            ],
            LedgerCard(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 4,
                children: [
                  Row(
                    spacing: 12,
                    children: [
                      Expanded(
                        child: Text(
                          context.l10n.amountToInvest,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                      Expanded(
                        child: TonalNumberField(
                          controller: _amountController,
                          label: context.l10n.amountToInvest,
                          onChanged: () => setState(() {}),
                          decimalRange: digits,
                          prefix: currency,
                          size: 18,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    spacing: 6,
                    children: [
                      for (final preset
                          in digits == 8
                              ? const [0.001, 0.005, 0.01]
                              : const [100.0, 500.0, 1000.0])
                        Expanded(
                          child: PresetChip(
                            label:
                                '+${money(context, currency, preset, decimalDigits: digits == 8 ? 3 : 0)}',
                            onPressed: () {
                              final current =
                                  double.tryParse(_amountController.text) ?? 0;
                              final next = current + preset;
                              setState(() {
                                _amountController.text = editableNumber(
                                  next < 1e15
                                      ? double.parse(
                                          next.toStringAsFixed(digits),
                                        )
                                      : next,
                                );
                              });
                            },
                          ),
                        ),
                    ],
                  ),
                  SwitchListTile(
                    contentPadding: const EdgeInsets.only(left: 4),
                    title: Text(
                      context.l10n.buyOnlyRebalance,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    value: buyOnly,
                    onChanged: (val) async {
                      try {
                        await context
                            .read<DataCubit>()
                            .db
                            .setPortfolioRebalanceSettings(
                              state.userId,
                              buyOnly: val,
                            );
                      } catch (_) {
                        if (context.mounted) {
                          showErrorSnackbar(
                            context,
                            context.l10n.operationFailed,
                          );
                        }
                      }
                    },
                  ),
                  _Reveal(
                    child:
                        buyOnly &&
                            autoFillCash != null &&
                            autoFillCash >= 0.5 / scale
                        ? _MinimumCashSuggestion(
                            amount: autoFillCash,
                            currency: currency,
                            applied:
                                parsedDeposit != null &&
                                (parsedDeposit - autoFillCash).abs() <
                                    1 / scale,
                            onUse: () => setState(() {
                              _amountController.text = editableNumber(
                                autoFillCash < 1e15
                                    ? (autoFillCash * scale).ceilToDouble() /
                                          scale
                                    : autoFillCash,
                              );
                            }),
                          )
                        : null,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (wide && hasTargets) ...[
              SectionLabel(context.l10n.allocationComparison),
              LedgerCard(
                padding: const EdgeInsets.all(16),
                child: _AllocationComparison(
                  state: state,
                  changes: changes,
                  plan: plan,
                ),
              ),
            ],
          ],
          children: [
            if (!hasTargets)
              LedgerCard(
                padding: const EdgeInsets.all(20),
                child: Text(
                  context.l10n.noTargetsSet,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: l.muted),
                ),
              )
            else
              for (final (label, trades) in tradeSections)
                if (trades.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SectionLabel(label),
                        SegmentedColumn(children: trades),
                      ],
                    ),
                  ),
            for (final notice in notices)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 8,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: Icon(
                        Icons.info_outline_rounded,
                        size: 16,
                        color: l.muted,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        notice,
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: l.muted),
                      ),
                    ),
                  ],
                ),
              ),
            if (hasTargets && !wide)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: LedgerCard(
                  child: ExpansionTile(
                    internalAddSemanticForOnTap: true,
                    expansionAnimationStyle:
                        MediaQuery.disableAnimationsOf(context)
                        ? AnimationStyle.noAnimation
                        : null,
                    title: Text(context.l10n.allocationComparison),
                    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    children: [
                      _AllocationComparison(
                        state: state,
                        changes: changes,
                        plan: plan,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Future<void> _reviewAndApply(
    FullData state,
    TradePlan plan,
    Map<ItemData, Item?> changes,
  ) async {
    if (_applying) return;
    setState(() => _applying = true);
    try {
      final cubit = context.read<DataCubit>();
      final currency = state.settings.currencySymbol;
      var proceedsWallet = changes.keys
          .firstWhere(
            (item) => (plan.deltas[item.id] ?? 0) < 0,
            orElse: () => changes.keys.first,
          )
          .walletId;
      final cashName = context.l10n.unallocatedCash;
      final accepted = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: Text(context.l10n.reviewTrades),
          content: SizedBox(
            width: 390,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                Text(context.l10n.reviewTradeChanges),
                _PlanTotals(plan: plan, currency: currency),
                if (plan.saleProceeds > 0)
                  DropdownButtonFormField<int>(
                    initialValue: proceedsWallet,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: context.l10n.saleProceedsWallet,
                    ),
                    items: [
                      for (final wallet in state.walletsMap.values)
                        DropdownMenuItem(
                          value: wallet.id,
                          child: Text(
                            wallet.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (id) {
                      if (id != null) proceedsWallet = id;
                    },
                  ),
                for (final entry
                    in changes.entries.toList()..sort((a, b) {
                      final aDelta = plan.deltas[a.key.id]!;
                      final bDelta = plan.deltas[b.key.id]!;
                      final direction = bDelta.sign.compareTo(aDelta.sign);
                      if (direction != 0) return direction;
                      return bDelta.abs().compareTo(aDelta.abs());
                    }))
                  _ReviewedTrade(
                    before: entry.key,
                    after: entry.value!,
                    delta: plan.deltas[entry.key.id]!,
                    wallet: state.walletsMap[entry.key.walletId]?.name,
                    currency: currency,
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(context.l10n.dialogCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(context.l10n.applyInvestment),
            ),
          ],
        ),
      );
      if (!mounted || accepted != true) return;
      final current = cubit.state;
      if (current?.userId != state.userId ||
          current?.settings.currencySymbol != currency ||
          current?.settings.buyOnly != state.settings.buyOnly ||
          current?.settings.relativeTarget != state.settings.relativeTarget) {
        throw StateError('Portfolio or rebalance mode changed');
      }
      final undo = await cubit.db.applyTrades(
        state.allItems,
        plan.deltas,
        proceeds: plan.saleProceeds > 0
            ? (
                amount: plan.saleProceeds,
                walletId: proceedsWallet,
                name: cashName,
              )
            : null,
        expectedWallets: state.walletsMap.values,
        expectedMode: (
          relativeTarget: state.settings.relativeTarget,
          buyOnly: state.settings.buyOnly,
        ),
      );
      if (mounted) {
        showUndo(
          context,
          context.l10n.tradesApplied,
          undo,
          duration: const Duration(seconds: 10),
        );
        if (ModalRoute.of(context)?.isCurrent == true) {
          Navigator.of(context).pop();
        }
      }
    } catch (_) {
      if (mounted) showErrorSnackbar(context, context.l10n.operationFailed);
    } finally {
      if (mounted) setState(() => _applying = false);
    }
  }
}

class const _PlanTotals({
  required final TradePlan plan,
  required final String currency,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l = context.ledger;
    final strings = context.l10n;
    return LedgerCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 12,
        runSpacing: 6,
        children: [
          for (final (label, value, color) in [
            (strings.buy, plan.buys, l.buy),
            (strings.sell, plan.sells, l.sell),
            if (plan.unallocated >= 0)
              (strings.unallocatedCash, plan.unallocated, l.ink)
            else
              (strings.additionalCash, -plan.unallocated, l.sell),
          ])
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(label, style: Theme.of(context).textTheme.bodySmall),
                Text(
                  money(context, currency, value),
                  style: figures(14, weight: FontWeight.w600, color: color),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class const _ReviewedTrade({
  required final ItemData before,
  required final Item after,
  required final double delta,
  required final String? wallet,
  required final String currency,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l = context.ledger;
    String value(Item item, {int digits = 6}) => item.isBalance
        ? money(context, currency, item.totalValue)
        : formatQuantity(context, item.quantity, digits: digits);
    var previousValue = value(before);
    var nextValue = value(after);
    if (!before.isBalance && previousValue == nextValue) {
      previousValue = value(before, digits: 12);
      nextValue = value(after, digits: 12);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 3,
      children: [
        Text(
          wallet == null ? before.name : '$wallet · ${before.name}',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        DeltaText(delta: delta, currency: currency, size: 14),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text:
                    '${before.isBalance ? context.l10n.balance : context.l10n.quantity}  $previousValue',
              ),
              towards(l),
              TextSpan(text: nextValue),
            ],
          ),
          style: figures(12, color: l.muted),
        ),
      ],
    );
  }
}

class const _AllocationComparison({
  required final FullData state,
  required final Map<ItemData, Item?> changes,
  required final TradePlan plan,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final byItem = state.hasAssetTargets;
    final entries = [
      if (byItem)
        for (final item in state.allItems)
          (
            id: item.id,
            name: item.name,
            color: item.colorIn(context),
            now: item.totalValue,
            after: changes[item]?.totalValue ?? item.totalValue,
          ),
      if (byItem && plan.saleProceeds > 0)
        (
          id: -1,
          name: context.l10n.unallocatedCash,
          color: context.ledger.muted,
          now: 0.0,
          after: plan.saleProceeds,
        ),
      if (!byItem)
        for (final wallet in state.walletsMap.values)
          (
            id: wallet.id,
            name: wallet.name,
            color: walletSeed(wallet.colorName),
            now: wallet.totalValue,
            after: wallet.totalValue + (plan.deltas[wallet.id] ?? 0),
          ),
    ];
    final nowTotal = entries.fold(0.0, (sum, entry) => sum + entry.now);
    final afterTotal = entries.fold(0.0, (sum, entry) => sum + entry.after);
    return AllocationBars(
      [context.l10n.now, context.l10n.after],
      [
        for (final entry in entries)
          (
            id: entry.id,
            name: entry.name,
            color: entry.color,
            shares: [
              nowTotal > 0 ? entry.now / nowTotal * 100 : 0,
              afterTotal > 0 ? entry.after / afterTotal * 100 : 0,
            ],
          ),
      ],
    );
  }
}

class const _AllocationTile({
  required final String name,
  required final Color color,
  required final double share,
  required final double delta,
  required final double targetPercent,
  required final String currency,
  required final VoidCallback onTap,
  final double quantity = 0,
  final double? nextQuantity,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l = context.ledger;

    return TextButton(
      style: TextButton.styleFrom(
        padding: EdgeInsets.zero,
        shape: const RoundedRectangleBorder(),
        alignment: Alignment.centerLeft,
      ),
      onPressed: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 13, 16, 13),
        child: Row(
          children: [
            AssetMark(color: color, sell: delta < 0),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(color: l.ink),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  ShareText(share: share, targetPercent: targetPercent),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                DeltaText(delta: delta, currency: currency, size: 14),
                if (nextQuantity != null) ...[
                  const SizedBox(height: 3),
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: '${_quantity(context, quantity)}×'),
                        towards(l),
                        TextSpan(
                          text: '${_quantity(context, nextQuantity!)}×',
                          style: TextStyle(color: l.ink),
                        ),
                      ],
                    ),
                    style: figures(12, color: l.muted),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

String _quantity(BuildContext context, double value) =>
    formatQuantity(context, value, digits: value.abs() >= 1 ? 3 : 4);

/// Grows and fades [child] in, and folds it away when it becomes null, so the
/// content below slides instead of jumping.
class const _Reveal({final Widget? child}) extends StatelessWidget {
  static const _duration = Duration(milliseconds: 260);

  @override
  Widget build(BuildContext context) => AnimatedSize(
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : _duration,
    curve: Curves.easeOutCubic,
    alignment: Alignment.topCenter,
    child: AnimatedSwitcher(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : _duration,
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.topCenter,
        children: [
          for (final old in previous)
            IgnorePointer(
              child: ExcludeFocus(child: ExcludeSemantics(child: old)),
            ),
          ?current,
        ],
      ),
      child: child ?? const SizedBox(width: double.infinity),
    ),
  );
}

/// The least new cash that reaches every target without a single sale.
class const _MinimumCashSuggestion({
  required final double amount,
  required final String currency,
  required final bool applied,
  required final VoidCallback onUse,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l = context.ledger;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 180);
    return Container(
      key: const ValueKey('minimum-cash'),
      margin: const EdgeInsets.fromLTRB(10, 0, 10, 10),
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
      decoration: BoxDecoration(
        color: l.sunken,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(color: l.surface, shape: BoxShape.circle),
            child: Icon(Icons.auto_awesome_rounded, size: 17, color: l.ink),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(
                  context.l10n.autoFillBuyOnly,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: l.muted),
                ),
                Text(
                  money(context, currency, amount),
                  style: figures(15, weight: FontWeight.w600, color: l.ink),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Stack(
            alignment: Alignment.center,
            children: [
              AnimatedOpacity(
                opacity: applied ? 0 : 1,
                duration: duration,
                child: ExcludeSemantics(
                  excluding: applied,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 38),
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                    ),
                    onPressed: applied ? null : onUse,
                    child: Text(context.l10n.useAmount),
                  ),
                ),
              ),
              AnimatedOpacity(
                opacity: applied ? 1 : 0,
                duration: duration,
                alwaysIncludeSemantics: true,
                child: IgnorePointer(
                  child: ExcludeSemantics(
                    excluding: !applied,
                    child: Semantics(
                      label: context.l10n.amountEntered,
                      liveRegion: true,
                      child: Icon(Icons.check_rounded, color: l.buy, size: 22),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
