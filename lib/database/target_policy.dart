part of 'data.dart';

/// The same portfolio can express an asset's share of its wallet or of the
/// whole portfolio. A conversion must preserve both levels of the allocation.
extension TargetPolicy on FullData {
  Iterable<ItemData> _targets(int walletId) =>
      (walletsItems[walletId] ?? const <ItemData>[]).where(
        (item) => item.targetPercent >= 0,
      );

  double _assigned(int id) =>
      _targets(id).fold(0.0, (sum, item) => sum + item.targetPercent);

  Iterable<String> get conflictingWallets sync* {
    if (settings.relativeTarget || !hasAssetTargets) return;
    for (final wallet in walletsMap.values) {
      if (wallet.targetPercent >= 0 &&
          (_assigned(wallet.id) - wallet.targetPercent).abs() >
              targetTotalTolerance) {
        yield wallet.name;
      }
    }
  }

  /// With no wallet targets the allocator preserves the existing split
  /// between participating wallets, splitting an empty portfolio equally.
  Map<int, double> get _weights {
    if (walletsMap.values.any((wallet) => wallet.targetPercent >= 0)) {
      return {for (final w in walletsMap.values) w.id: w.targetPercent};
    }
    final eligible = walletsMap.values
        .where((w) => _targets(w.id).isNotEmpty)
        .toList();
    final total = eligible.fold(0.0, (sum, w) => sum + w.totalValue);
    return {
      for (final w in eligible)
        w.id: total > 0 ? w.totalValue / total * 100 : 100 / eligible.length,
    };
  }

  /// Null means there is no unambiguous conversion. Never infer a new
  /// allocation by normalizing an incomplete set of targets.
  Map<int, double>? get convertedTargets {
    final weights = _weights;
    if (!targetTotalIsComplete(
      weights.values.where((w) => w > 0).fold(0.0, (a, b) => a + b),
    )) {
      return null;
    }
    final result = <int, double>{};
    for (final wallet in walletsMap.values) {
      final weight = weights[wallet.id] ?? -1;
      final assigned = _assigned(wallet.id);
      if (weight <= 0) {
        if (_targets(wallet.id).isNotEmpty || wallet.totalValue > 0) {
          return null;
        }
        continue;
      }
      final expected = settings.relativeTarget ? 100.0 : weight;
      if ((assigned - expected).abs() > targetTotalTolerance) return null;
      for (final item in _targets(wallet.id)) {
        final target = settings.relativeTarget
            ? item.targetPercent * weight / 100
            : item.targetPercent / weight * 100;
        result[item.id] = target.clamp(0.0, 100.0);
      }
    }
    return result;
  }

  // A 25% holding in a 40% wallet has a 10% portfolio target. For
  // complete groups, satisfying all such targets also funds every wallet.
  double? get minimumRelativeDeposit {
    final weights = _weights;
    final eligible = walletsMap.values.where((w) => weights.containsKey(w.id));
    final total = eligible.fold(0.0, (sum, w) => sum + w.totalValue);
    final holdings = <Holding>[];
    for (final wallet in eligible) {
      final weight = weights[wallet.id]!;
      if (weight < 0 || !targetTotalIsComplete(_assigned(wallet.id))) {
        return null;
      }
      for (final item in walletsItems[wallet.id] ?? const <ItemData>[]) {
        holdings.add((
          id: item.id,
          value: item.totalValue,
          target: item.targetPercent < 0
              ? -1.0
              : item.targetPercent * weight / 100,
        ));
      }
    }
    return minimumBuyOnlyCash(holdings, total);
  }
}
