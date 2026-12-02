import 'package:cash_balancer/database/data.dart';
import 'package:cash_balancer/database/database.dart';
import 'package:cash_balancer/page_rebalance/rebalance_plan.dart';
import 'package:cash_balancer/util/numbers.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'a decimal-priced liquidation settles in full and leaves zero units',
    () {
      const asset = Item(
        id: 1,
        name: 'Stock',
        userId: 1,
        walletId: 1,
        price: 4.10,
        quantity: 3,
        targetPercent: 0,
        isBalance: false,
      );
      final holding = ItemData(item: asset, colorName: 'sky');
      final state = FullData(
        userId: 1,
        totalValue: holding.totalValue,
        allItems: [holding],
        walletsItems: {
          1: [holding],
        },
        walletsMap: const {},
        settings: const SettingsData(
          relativeTarget: false,
          currencySymbol: r'$',
          sortBy: 0,
        ),
      );
      final preview = RebalancePreview(state, '');
      expect(preview.canApply, isTrue);
      expect(preview.plan.sells, 12.30);
      expect(preview.changes[holding]!.quantity, 0);
      expect(RebalancePreview(state, 'invalid').canApply, isFalse);
      expect(holdingValue(0.29, 0.3), 0.087);
      expect(holdingValue(1e-18, 3e12), 0.000003);
    },
  );

  test('unit quotes keep sub-cent precision and local currency placement', () {
    expect(formatUnitPrice(0.004, 'en', r'$'), r'$0.004');
    expect(formatUnitPrice(2, 'en', r'$'), r'$2.00');
    expect(formatUnitPrice(0.004, 'de', '€'), '0,004\u00a0€');
  });

  test('bitcoin trades preserve satoshis in settlement and display', () {
    const holdings = [
      (id: 1, value: 0.008, target: 50.0),
      (id: 2, value: 0.002, target: 50.0),
    ];
    final plan = TradePlan.rounded(
      holdings,
      allocate(holdings, total: 0.01, cash: 0, buyOnly: false),
      0,
      decimalDigits: 8,
    );
    expect(plan.deltas, {1: -0.003, 2: 0.003});
    expect(plan.saleProceeds, 0);
    expect(formatMoney(plan.buys, 'en', '₿'), '₿0.00300000');
    expect(formatMoney(1e-8, 'en', '₿'), '₿0.00000001');
  });

  test('relative targets spend the deposit once, according to wallet gaps', () {
    final wallets = {
      1: (
        value: 500.0,
        weight: 25.0,
        holdings: [(id: 11, value: 500.0, target: 100.0)],
      ),
      2: (
        value: 500.0,
        weight: 75.0,
        holdings: [(id: 22, value: 500.0, target: 100.0)],
      ),
    };
    for (final buyOnly in [false, true]) {
      expect(allocateRelative(wallets, cash: 1000, buyOnly: buyOnly), {
        11: 0,
        22: 1000,
      });
    }
    expect(allocateRelative(wallets, cash: 0, buyOnly: false), {
      11: -250,
      22: 250,
    });
  });

  test('relative targets keep a wallet without asset targets in the portfolio base', () {
    final wallets = {
      1: (value: 500.0, weight: 25.0, holdings: <Holding>[]),
      2: (
        value: 500.0,
        weight: 75.0,
        holdings: [(id: 22, value: 500.0, target: 100.0)],
      ),
    };
    expect(allocateRelative(wallets, cash: 1000, buyOnly: true), {22: 1000});
    expect(allocateRelative(wallets, cash: 0, buyOnly: false), {22: 250});
  });

  test('buy-only caps each gap and leaves excess cash alone', () {
    const holdings = [(id: 1, value: 50.0, target: 10.0)];
    expect(allocate(holdings, total: 1000, cash: 500, buyOnly: true), {1: 100});
    expect(allocate(holdings, total: 1000, cash: 50, buyOnly: true), {1: 50});
    expect(allocate(holdings, total: 1000, cash: 0, buyOnly: true), {1: 0});
  });

  test('zero targets sell in sell mode, while unset targets are skipped', () {
    const holdings = [
      (id: 1, value: 100.0, target: 0.0),
      (id: 2, value: 100.0, target: -1.0),
    ];
    expect(allocate(holdings, total: 200, cash: 0, buyOnly: false), {1: -100});
    expect(allocate(holdings, total: 200, cash: 0, buyOnly: true), {1: 0});
    expect(minimumBuyOnlyCash(holdings, 200), isNull);
  });

  test(
    'minimum deposit accounts for the untargeted share of the portfolio',
    () {
      const holdings = [
        (id: 1, value: 100.0, target: -1.0),
        (id: 2, value: 0.0, target: 50.0),
      ];
      expect(minimumBuyOnlyCash(holdings, 100), 100);
      expect(allocate(holdings, total: 100, cash: 100, buyOnly: true), {
        2: 100,
      });

      const incomplete = [(id: 1, value: 100.0, target: 50.0)];
      expect(minimumBuyOnlyCash(incomplete, 100), isNull);
      const full = [
        (id: 1, value: 100.0, target: -1.0),
        (id: 2, value: 0.0, target: 100.0),
      ];
      expect(minimumBuyOnlyCash(full, 100), isNull);
    },
  );

  test('sub-cent sales and buys reconcile as a funded cent trade', () {
    const holdings = [
      (id: 1, value: 1.0, target: 33.2),
      (id: 2, value: 1.0, target: 33.2),
      (id: 3, value: 1.0, target: 33.6),
    ];
    final plan = TradePlan.rounded(
      holdings.reversed,
      allocate(holdings, total: 3, cash: 0, buyOnly: false),
      0,
    );
    expect(plan.deltas, {1: -0.01, 2: 0, 3: 0.01});
    expect(plan.buys, 0.01);
    expect(plan.sells, 0.01);
    expect(plan.unallocated, 0);
  });

  test('buy-only allocates the rounded deposit without overspending', () {
    const holdings = [
      (id: 1, value: 0.0, target: 50.0),
      (id: 2, value: 0.0, target: 50.0),
    ];
    final plan = TradePlan.rounded(
      holdings,
      allocate(holdings, total: 0, cash: 0.01, buyOnly: true),
      0.01,
    );
    expect(plan.deltas.values, unorderedEquals([0, 0.01]));
    expect(plan.unallocated, 0);
  });

  test(
    'rounding respects available holdings and reports actual shortfalls',
    () {
      const holdings = [
        (id: 1, value: 0.004, target: 0.0),
        (id: 2, value: 0.004, target: 0.0),
        (id: 3, value: 0.0, target: 100.0),
      ];
      final plan = TradePlan.rounded(holdings, {
        1: -0.004,
        2: -0.004,
        3: 0.008,
      }, 0);
      expect(plan.deltas.values, everyElement(0));
      expect(plan.unallocated, 0);
      final underfunded = TradePlan.rounded(holdings, {3: 1.02}, 1);
      expect(underfunded.unallocated, -0.02);
    },
  );

  test('a sale can use the full balance when it is already an exact cent', () {
    const holdings = [(id: 1, value: 1.13, target: 0.0)];
    final plan = TradePlan.rounded(holdings, {1: -1.13}, 0);
    expect(plan.deltas, {1: -1.13});
    expect(plan.unallocated, 1.13);
  });

  test('currency format handles scientific notation and locale separators', () {
    expect(formatMoney(1e-7, 'en', r'$'), r'$0.00');
    expect(formatMoney(-1e-7, 'en', r'$'), r'$0.00');
    expect(formatMoney(1e21, 'en', r'$'), r'$1,000,000,000,000,000,000,000.00');
    expect(formatMoney(1234.5, 'de', '€'), '1.234,50\u00a0€');
    expect(editableNumber(0.00002), '0.00002');
    expect(double.parse(editableNumber(5e-324)), 5e-324);
  });
}
