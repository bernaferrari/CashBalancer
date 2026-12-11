import 'package:cash_balancer/database/data.dart';
import 'package:cash_balancer/database/database.dart';
import 'package:cash_balancer/page_rebalance/rebalance_plan.dart';
import 'package:cash_balancer/util/shade_by_quantile.dart';
import 'package:cash_balancer/util/wallet_colors.dart';
import 'package:cash_balancer/widgets/decimal_text_input_formatter.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('Database initialization and CRUD operations', () async {
    SharedPreferences.setMockInitialValues({});
    final db = Database(NativeDatabase.memory());
    addTearDown(db.close);

    // beforeOpen creates a default user on first open.
    expect((await db.userExists().getSingle()), 1);
    final userId = await db.getDefaultUser();
    expect(userId, greaterThan(0));

    // Create a wallet and items.
    await db.createGroup(
      id: userId,
      name: 'Stocks',
      colorName: 'emerald',
      targetPercent: 60,
    );
    final fullDataAfterWallet = await db.watchWallets(userId).first;
    expect(fullDataAfterWallet.walletsMap.length, 1);
    final wallet = fullDataAfterWallet.walletsMap.values.first;
    expect(wallet.name, 'Stocks');

    await db.createItem(
      walletId: wallet.id,
      userId: userId,
      name: 'AAPL',
      value: '1500',
      target: '50',
    );
    final fullDataAfterItem = await db.watchWallets(userId).first;
    expect(fullDataAfterItem.allItems.length, 1);
    expect(fullDataAfterItem.allItems.first.name, 'AAPL');
    expect(fullDataAfterItem.allItems.first.price, 1500);

    await db.deleteWallet(wallet.id);
    await db.delete(db.users).go();

    expect(await db.select(db.users).getSingleOrNull(), null);
    expect(await db.select(db.wallets).getSingleOrNull(), null);
    expect(await db.select(db.items).getSingleOrNull(), null);
    expect((await db.userExists().getSingle()), 0);

    // getDefaultUser safely recreates a user if none exists.
    final recreatedUserId = await db.getDefaultUser();
    expect(recreatedUserId, greaterThan(0));
  });

  test('getShadeByQuantile ranks items within each wallet', () {
    const item1 = Item(
      isBalance: false,
      id: 1,
      name: 'AAPL',
      quantity: 1,
      price: 100,
      targetPercent: -1,
      walletId: 1,
      userId: 1,
    );
    const item2 = Item(
      isBalance: false,
      id: 2,
      name: 'MSFT',
      quantity: 1,
      price: 300,
      targetPercent: -1,
      walletId: 1,
      userId: 1,
    );
    const item3 = Item(
      isBalance: false,
      id: 3,
      name: 'BTC',
      quantity: 1,
      price: 50,
      targetPercent: -1,
      walletId: 2,
      userId: 1,
    );
    final itemsMap = <int, List<Item>>{
      1: [item1, item2],
      2: [item3],
    };

    final shades = getShadeByQuantile(itemsMap);
    expect(shades.keys, containsAll([1, 2, 3]));
    // The largest holding keeps the wallet color; smaller ones fade.
    expect(shades[2], 0);
    expect(shades[1], greaterThan(0));
    // A wallet's only item is its largest.
    expect(shades[3], 0);

    // Saved color names resolve via asNameMap.
    expect(WalletColor.fromName('sky'), WalletColor.sky);
    expect(WalletColor.fromName('stone'), WalletColor.stone);
    expect(WalletColor.fromName('slate'), WalletColor.slate);
  });

  test('DecimalTextInputFormatter supports dot and comma cents', () {
    const formatter = DecimalTextInputFormatter();
    const empty = TextEditingValue.empty;

    expect(
      formatter
          .formatEditUpdate(empty, const TextEditingValue(text: '1234.56'))
          .text,
      '1234.56',
    );
    expect(
      formatter
          .formatEditUpdate(empty, const TextEditingValue(text: '1234,56'))
          .text,
      '1234.56',
    );
    expect(
      formatter
          .formatEditUpdate(empty, const TextEditingValue(text: '1,234.56'))
          .text,
      '1234.56',
    );
    expect(
      formatter
          .formatEditUpdate(
            const TextEditingValue(text: '12.34'),
            const TextEditingValue(text: '12.345'),
          )
          .text,
      '12.34',
    );
  });

  test(
    'pasting editor decimals preserves fractional quantities and prices',
    () {
      for (final locale in ['pt', 'de', 'it', 'tr']) {
        for (final input in ['0.125', '1.234', '123.456', '0.00000001']) {
          final formatter = DecimalTextInputFormatter(
            locale: locale,
            decimalRange: 324,
          );
          expect(
            formatter
                .formatEditUpdate(
                  TextEditingValue.empty,
                  TextEditingValue(text: input),
                )
                .text,
            input,
          );
        }
      }
    },
  );

  test(
    'an over-precision fractional paste is never treated as a whole amount',
    () {
      const formatter = DecimalTextInputFormatter(locale: 'pt');
      expect(
        formatter
            .formatEditUpdate(
              TextEditingValue.empty,
              const TextEditingValue(text: '0.125'),
            )
            .text,
        isEmpty,
      );
    },
  );

  test('pasted digit groups follow the active locale', () {
    const examples = [
      ('de', '1.234,56', '1234.56'),
      ('fr', '1\u202f234,56', '1234.56'),
      ('hi', '12,34,567.89', '1234567.89'),
      ('tr', '1.234', '1234'),
    ];
    for (final (locale, input, expected) in examples) {
      expect(
        DecimalTextInputFormatter(locale: locale)
            .formatEditUpdate(
              TextEditingValue.empty,
              TextEditingValue(text: input),
            )
            .text,
        expected,
      );
    }
  });

  test('Buy-only rebalancing calculates required total without selling', () {
    const w1 = Wallet(
      id: 1,
      userId: 1,
      name: 'Stocks',
      colorName: 'emerald',
      targetPercent: 60,
    );
    const w2 = Wallet(
      id: 2,
      userId: 1,
      name: 'Crypto',
      colorName: 'amber',
      targetPercent: 40,
    );
    final data = FullData(
      userId: 1,
      totalValue: 1000,
      allItems: [
        ItemData(
          item: const Item(
            isBalance: false,
            id: 1,
            walletId: 1,
            userId: 1,
            name: 'BOVA11',
            quantity: 1,
            price: 400,
            targetPercent: 60,
          ),
          colorName: 'emerald',
        ),
        ItemData(
          item: const Item(
            isBalance: false,
            id: 2,
            walletId: 2,
            userId: 1,
            name: 'BTC',
            quantity: 1,
            price: 600,
            targetPercent: 40,
          ),
          colorName: 'amber',
        ),
      ],
      walletsItems: const {},
      walletsMap: {1: WalletData(w1, 400), 2: WalletData(w2, 600)},
      settings: const SettingsData(
        relativeTarget: false,
        buyOnly: true,
        currencySymbol: '\$',
        sortBy: 0,
      ),
    );

    // BTC is $600 with a 40% target, so total portfolio must reach $1500
    // ($600 / 0.40) to avoid selling BTC, requiring $500 of BOVA11 ($900 total).
    expect(minimumBuyOnlyCash(data.walletHoldings, data.totalValue), 500);
    expect(minimumBuyOnlyCash(data.assetHoldings, data.totalValue), 500);
  });

  test(
    'Sample portfolio seeding, quantity × price, and JSON export/import',
    () async {
      SharedPreferences.setMockInitialValues({});
      final db = Database(NativeDatabase.memory());
      addTearDown(db.close);

      final userId = await db.getDefaultUser();
      await db.seedSamplePortfolio(userId);

      final seeded = await db.watchWallets(userId).first;
      expect(seeded.walletsMap.length, 3);
      expect(seeded.allItems.length, 5);
      expect(seeded.totalValue, closeTo(10460, 0.01));

      // Export and import into a second portfolio.
      final exportedJson = await db.exportPortfolioJson(userId);
      final secondUserId = await db.createUser('Imported');
      await db.importPortfolioJson(secondUserId, exportedJson);

      final imported = await db.watchWallets(secondUserId).first;
      expect(imported.walletsMap.length, 3);
      expect(imported.allItems.length, 5);
      expect(imported.totalValue, closeTo(10460, 0.01));
    },
  );
}
