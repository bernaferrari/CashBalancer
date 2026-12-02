import '../util/currency.dart';
import '../page_rebalance/rebalance_plan.dart';
import 'database.dart';

extension ItemValueX on Item {
  double get totalValue => price * quantity;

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
