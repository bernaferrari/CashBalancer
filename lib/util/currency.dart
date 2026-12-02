import 'package:intl/number_symbols_data.dart' show currencyFractionDigits;

/// Bitcoin settles in satoshis. ISO currency codes use intl's minor units.
/// The ambiguous ¥ symbol keeps its existing precision (use JPY for yen).
int currencyDigits(String symbol) => switch (symbol.trim().toUpperCase()) {
  '₿' || 'BTC' || 'XBT' => 8,
  final code => currencyFractionDigits[code] ?? 2,
};
