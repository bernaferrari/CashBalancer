import 'dart:math' as math;

typedef Holding = ({int id, double value, double target});

const targetPercentagePrecision = 6;
const targetTotalTolerance = 0.000001;

bool targetTotalIsComplete(double total) =>
    (total - 100).abs() <= targetTotalTolerance;

/// Targets are percentages of the group total. A negative target is unset.
/// Cash with no remaining target gap is left unallocated.
Map<int, double> allocate(
  Iterable<Holding> holdings, {
  required double total,
  required double cash,
  required bool buyOnly,
}) {
  final deltas = {
    for (final h in holdings)
      if (h.target >= 0) h.id: (total + cash) * (h.target / 100) - h.value,
  };
  if (!buyOnly) return deltas;
  final gap = deltas.values.fold(0.0, (a, b) => a + math.max(0, b));
  final scale = gap > cash ? cash / gap : 1.0;
  return deltas.map((id, delta) => MapEntry(id, math.max(0, delta) * scale));
}

/// Splits a single deposit among wallets before computing local targets.
Map<int, double> allocateRelative(
  Map<int, ({double value, double weight, List<Holding> holdings})> wallets, {
  required double cash,
  required bool buyOnly,
}) {
  final walletTargets = [
    for (final entry in wallets.entries)
      (id: entry.key, value: entry.value.value, target: entry.value.weight),
  ];
  final walletTotal = walletTargets.fold(
    0.0,
    (sum, wallet) => sum + wallet.value,
  );
  final walletDeltas = allocate(
    walletTargets,
    total: walletTotal,
    cash: cash,
    buyOnly: buyOnly,
  );
  final eligible = wallets.values.where((wallet) => wallet.holdings.isNotEmpty);
  final eligibleTotal = eligible.fold(0.0, (sum, wallet) => sum + wallet.value);
  double walletCash(int id) {
    final wallet = wallets[id]!;
    if (walletDeltas.isNotEmpty) return walletDeltas[id] ?? 0;
    if (wallet.holdings.isEmpty) return 0;
    return eligibleTotal > 0
        ? cash * (wallet.value / eligibleTotal)
        : cash / eligible.length;
  }

  return {
    for (final entry in wallets.entries)
      ...allocate(
        entry.value.holdings,
        total: entry.value.value,
        cash: walletCash(entry.key),
        buyOnly: buyOnly,
      ),
  };
}

double? minimumBuyOnlyCash(Iterable<Holding> holdings, double total) {
  final targeted = holdings.where((h) => h.target >= 0);
  if (targeted.isEmpty) return null;
  var required = total;
  var targetSum = 0.0;
  final untargetedValue = holdings
      .where((h) => h.target < 0)
      .fold(0.0, (sum, h) => sum + h.value);
  for (final h in targeted) {
    targetSum += h.target;
    if (h.target == 0 && h.value > 0) return null;
    if (h.target > 0) required = math.max(required, h.value / (h.target / 100));
  }
  if (targetSum > 100 + targetTotalTolerance || !required.isFinite) return null;
  // The untargeted holdings keep their value and must fill the untargeted share
  // of the final portfolio. Cash that remains unallocated isn't part of it.
  if (targetSum < 100 &&
      (untargetedValue > 0 || !targetTotalIsComplete(targetSum))) {
    final finalTotal = untargetedValue / ((100 - targetSum) / 100);
    if (!finalTotal.isFinite || finalTotal < required - 0.000001) return null;
    required = math.max(required, finalTotal);
  } else if (untargetedValue > 0) {
    return null;
  }
  final cash = required - total;
  final plan = allocate(targeted, total: total, cash: cash, buyOnly: false);
  final cost = plan.values.fold(0.0, (a, b) => a + math.max(0, b));
  return cost <= cash + 0.000001 ? cash : null;
}

/// Multiply the decimal values entered for price and quantity before rounding
/// to a double. Binary multiplication can put an exact cent one ULP below the
/// sell limit (for example 3 × 4.10).
double holdingValue(double price, double quantity) {
  if (price == 1 ||
      quantity == 1 ||
      price == 0 ||
      quantity == 0 ||
      !price.isFinite ||
      !quantity.isFinite) {
    return price * quantity;
  }

  (BigInt, int) decimalParts(double value) {
    final parts = value.toString().toLowerCase().split('e');
    final mantissa = parts.first;
    final decimal = mantissa.indexOf('.');
    final places = decimal < 0 ? 0 : mantissa.length - decimal - 1;
    final exponent = parts.length == 2 ? int.parse(parts.last) : 0;
    return (
      BigInt.parse(mantissa.replaceAll('.', ''), radix: 10),
      exponent - places,
    );
  }

  final (a, aExponent) = decimalParts(price);
  final (b, bExponent) = decimalParts(quantity);
  return double.parse('${a * b}e${aExponent + bExponent}');
}

double? quantityAfterTrade(double price, double value, double delta) =>
    price > 0 ? math.max(0, value + delta) / price : null;

bool targetsIncomplete(Iterable<double> values) {
  final targets = values.where((target) => target >= 0);
  return targets.isNotEmpty &&
      !targetTotalIsComplete(
        targets.fold(0.0, (total, target) => total + target),
      );
}

class TradePlan {
  factory rounded(
    Iterable<Holding> holdings,
    Map<int, double> deltas,
    double deposit, {
    int decimalDigits = 2,
  }) {
    final unit = _SettlementUnit(decimalDigits);
    final trades = [
      for (final holding in holdings)
        if (deltas[holding.id] case final delta? when delta.isFinite)
          _RoundedTrade(holding, delta, unit),
    ];
    final idealNet = trades.fold(
      BigInt.zero,
      (sum, trade) => sum + trade.whole,
    );
    final fraction = trades.fold(0.0, (sum, trade) => sum + trade.fraction);
    final net = trades.fold(BigInt.zero, (sum, trade) => sum + trade.units);
    final depositUnits =
        unit.whole(deposit) + BigInt.from(unit.fraction(deposit).round());
    final expectedNet = idealNet + BigInt.from(fraction.round());
    var remaining = expectedNet - net;
    if (remaining != BigInt.zero) {
      final direction = BigInt.from(remaining.sign);
      final candidates =
          trades.where((trade) => trade.canAdjust(direction)).toList()
            ..sort((a, b) {
              final error = (b.error * direction.sign).compareTo(
                a.error * direction.sign,
              );
              return error == 0 ? a.id.compareTo(b.id) : error;
            });
      for (final trade in candidates) {
        if (remaining == BigInt.zero) break;
        trade.units += direction;
        remaining -= direction;
      }
      // A fractional holding may be too small to sell one settlement unit. Reduce
      // purchases when those sales cannot fund the rounded plan.
      if (remaining.isNegative) {
        for (final trade in trades.where(
          (trade) => trade.units > BigInt.zero,
        )) {
          final reduction = trade.units < -remaining ? trade.units : -remaining;
          trade.units -= reduction;
          remaining += reduction;
          if (remaining == BigInt.zero) break;
        }
      }
    }

    var buys = BigInt.zero;
    var sells = BigInt.zero;
    final rounded = <int, double>{};
    for (final trade in trades) {
      rounded[trade.id] = unit.cash(trade.units);
      if (trade.units.isNegative) {
        sells -= trade.units;
      } else {
        buys += trade.units;
      }
    }
    return TradePlan._internal(
      Map.unmodifiable(rounded),
      unit.cash(buys),
      unit.cash(sells),
      unit.cash(depositUnits + sells - buys),
      sells > buys ? unit.cash(sells - buys) : 0,
      deltas.values.every((value) => value.isFinite),
    );
  }

  const new _internal(
    this.deltas,
    this.buys,
    this.sells,
    this.unallocated,
    this.saleProceeds,
    this.isFinite,
  );

  final Map<int, double> deltas;
  final double buys;
  final double sells;
  final double unallocated;
  final double saleProceeds;
  final bool isFinite;
}

class _SettlementUnit {
  new(int digits) : scale = BigInt.from(10).pow(digits);
  final BigInt scale;
  static final _exactIntegerLimit = BigInt.one << 53;

  BigInt whole(double value) {
    final amount = ((value.abs() % 1) * scale.toDouble()).truncate();
    return BigInt.from(value.truncateToDouble()) * scale +
        BigInt.from(value.isNegative ? -amount : amount);
  }

  double fraction(double value) {
    final part = (value.abs() % 1) * scale.toDouble();
    return (part - part.truncate()) * value.sign;
  }

  double cash(BigInt units) => units.abs() < _exactIntegerLimit
      ? units.toDouble() / scale.toDouble()
      : (units ~/ scale).toDouble() +
            units.remainder(scale).toDouble() / scale.toDouble();

  BigInt sellable(double value) {
    final units = whole(value);
    final next = units + BigInt.one;
    return cash(next) <= value ? next : units;
  }
}

class _RoundedTrade {
  new(Holding holding, double delta, _SettlementUnit unit)
    : id = holding.id,
      whole = unit.whole(delta),
      fraction = unit.fraction(delta),
      sellLimit = -unit.sellable(holding.value) {
    final adjacent = whole + BigInt.from(fraction.sign.toInt());
    lower = adjacent < whole ? adjacent : whole;
    upper = adjacent > whole ? adjacent : whole;
    units = whole + BigInt.from(fraction.round());
    if (units < sellLimit) units = sellLimit;
  }

  final int id;
  final BigInt whole;
  final double fraction;
  final BigInt sellLimit;
  late final BigInt lower;
  late final BigInt upper;
  late BigInt units;

  double get error => fraction - (units - whole).toDouble();
  bool canAdjust(BigInt direction) =>
      direction.isNegative ? units > lower && units > sellLimit : units < upper;
}
