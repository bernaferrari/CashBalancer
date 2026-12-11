import '../util/currency.dart';
import '../page_rebalance/rebalance_plan.dart';
import 'database.dart';

part 'target_policy.dart';

extension ItemValueX on Item {
  double get totalValue => holdingValue(price, quantity);

  Item? afterTrade(double delta) {
    final value = totalValue + delta;
    if (delta == 0) return this;
    if (!value.isFinite || value < 0) return null;
    if (isBalance) return copyWith(price: value, quantity: 1);
    final nextQuantity = quantityAfterTrade(price, totalValue, delta);
    return nextQuantity != null && nextQuantity.isFinite
        ? copyWith(quantity: nextQuantity)
        : null;
  }
}

class ItemData({
  required Item item,
  required final String colorName,
  final int shade = 0,
}) extends Item {
  this
    : super(
        id: item.id,
        backupId: item.backupId,
        isBalance: item.isBalance,
        walletId: item.walletId,
        userId: item.userId,
        name: item.name,
        quantity: item.quantity,
        price: item.price,
        targetPercent: item.targetPercent,
      );
}

class WalletData(Wallet wallet, final double totalValue) extends Wallet {
  this
    : super(
        id: wallet.id,
        backupId: wallet.backupId,
        userId: wallet.userId,
        name: wallet.name,
        colorName: wallet.colorName,
        targetPercent: wallet.targetPercent,
      );
}

class const FullData({
  final bool temporaryStorage = false,
  required final int userId,
  final String userName = '',
  final List<User> portfolios = const [],
  required final double totalValue,
  required final List<ItemData> allItems,
  required final Map<int, List<ItemData>> walletsItems,
  required final Map<int, WalletData> walletsMap,
  required final SettingsData settings,
}) {
  List<Holding> get assetHoldings => [
    for (final item in allItems)
      (id: item.id, value: item.totalValue, target: item.targetPercent),
  ];

  List<Holding> get walletHoldings => [
    for (final wallet in walletsMap.values)
      (id: wallet.id, value: wallet.totalValue, target: wallet.targetPercent),
  ];

  bool get hasAssetTargets => allItems.any((item) => item.targetPercent >= 0);

  TradePlan rebalance([double deposit = 0]) {
    final byAsset = hasAssetTargets;
    final holdings = byAsset ? assetHoldings : walletHoldings;
    final deltas = byAsset && settings.relativeTarget
        ? allocateRelative(
            {
              for (final wallet in walletsMap.values)
                wallet.id: (
                  value: wallet.totalValue,
                  weight: wallet.targetPercent,
                  holdings: [
                    for (final item
                        in walletsItems[wallet.id] ?? const <ItemData>[])
                      if (item.targetPercent >= 0)
                        (
                          id: item.id,
                          value: item.totalValue,
                          target: item.targetPercent,
                        ),
                  ],
                ),
            },
            cash: deposit,
            buyOnly: settings.buyOnly,
          )
        : allocate(
            holdings,
            total: totalValue,
            cash: deposit,
            buyOnly: settings.buyOnly,
          );
    return TradePlan.rounded(
      holdings,
      deltas,
      deposit,
      decimalDigits: currencyDigits(settings.currencySymbol),
    );
  }
}

/// The preview and its eligibility checks share the same portfolio snapshot.
class RebalancePreview(final FullData portfolio, final String amount) {
  final double? parsedDeposit = double.tryParse(amount);
  late final bool validDeposit =
      amount.isEmpty ||
      (parsedDeposit != null &&
          parsedDeposit!.isFinite &&
          parsedDeposit! >= 0 &&
          (portfolio.totalValue + parsedDeposit!).isFinite);
  late final plan = portfolio.rebalance(validDeposit ? parsedDeposit ?? 0 : 0);
  late final targetedItems = portfolio.allItems
      .where((item) => item.targetPercent >= 0)
      .toList();
  late final targetedWallets = portfolio.walletsMap.values
      .where((wallet) => wallet.targetPercent >= 0)
      .toList();
  bool get byItem => targetedItems.isNotEmpty;
  bool get relative => byItem && portfolio.settings.relativeTarget;
  bool get hasTargets => byItem || targetedWallets.isNotEmpty;
  late final changes = {
    for (final item in targetedItems)
      if (plan.deltas[item.id] case final delta? when delta != 0)
        item: item.afterTrade(delta),
  };
  bool get invalidTrade => changes.containsValue(null);
  bool get invalidAmount => !validDeposit || !plan.isFinite;
  bool get canApply =>
      changes.isNotEmpty &&
      !invalidAmount &&
      !invalidTrade &&
      plan.unallocated >= 0;
  bool get incompleteWalletTargets =>
      (relative || !byItem) &&
      targetsIncomplete(targetedWallets.map((wallet) => wallet.targetPercent));
  bool get incompleteAssetTargets =>
      !relative &&
      byItem &&
      targetsIncomplete(targetedItems.map((item) => item.targetPercent));
  Iterable<String> get incompleteWalletNames sync* {
    if (!relative) return;
    for (final wallet in portfolio.walletsMap.values) {
      final items = portfolio.walletsItems[wallet.id] ?? const <ItemData>[];
      if ((wallet.targetPercent > 0 &&
              !items.any((item) => item.targetPercent >= 0)) ||
          targetsIncomplete(items.map((item) => item.targetPercent))) {
        yield wallet.name;
      }
    }
  }

  double? get minimumDeposit => !portfolio.settings.buyOnly
      ? null
      : relative
      ? portfolio.minimumRelativeDeposit
      : minimumBuyOnlyCash(
          byItem ? portfolio.assetHoldings : portfolio.walletHoldings,
          portfolio.totalValue,
        );
}

class const SettingsData({
  required final bool relativeTarget,
  final bool buyOnly = false,
  required final String currencySymbol,
  required final int sortBy,
  final int themeMode = 0,
  final String? languageCode,
}) {
  SettingsData forPortfolio(User? portfolio) => SettingsData(
    relativeTarget: portfolio?.relativeTarget ?? relativeTarget,
    buyOnly: portfolio?.buyOnly ?? buyOnly,
    currencySymbol: portfolio?.currencySymbol ?? currencySymbol,
    sortBy: sortBy,
    themeMode: themeMode,
    languageCode: languageCode,
  );
}
