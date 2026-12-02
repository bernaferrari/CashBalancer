import 'dart:ui' show SemanticsRole;

import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;

import '../l10n/l10n.dart';

import 'package:animations/animations.dart';
import 'package:go_router/go_router.dart';
import 'package:cash_balancer/page_analysis/analysis_page.dart';
import 'package:cash_balancer/page_crud/crud_item_page.dart';
import 'package:cash_balancer/page_crud/crud_wallet_page.dart';
import 'package:cash_balancer/page_crud/move_item_page.dart';
import 'package:cash_balancer/page_home/details_page.dart';
import 'package:cash_balancer/page_rebalance/rebalance_page.dart';
import 'package:cash_balancer/page_settings/settings_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/services.dart';

import '../blocs/data_bloc.dart';
import '../database/data.dart';
import '../database/database.dart';
import 'theme.dart';
import '../widgets/delete_actions.dart';

GoRouter _createRouter() => GoRouter(
  errorBuilder: (context, state) => const ErrorPage(),
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const HomePage(),
      routes: [
        GoRoute(
          path: 'settings',
          pageBuilder: (context, state) =>
              _screen(state, context.l10n.settings, const SettingsPage()),
        ),
        GoRoute(
          path: 'analysis',
          pageBuilder: (context, state) =>
              _screen(state, context.l10n.allItems, const AnalysisPage()),
          routes: [_itemRoute()],
        ),
        GoRoute(
          path: 'rebalance',
          pageBuilder: (context, state) => _screen(
            state,
            context.l10n.rebalanceCalculator,
            const RebalancePage(),
          ),
          routes: [_itemRoute(), _walletRoute()],
        ),
        _itemRoute(),
        _walletRoute(),
        GoRoute(
          path: 'addWallet/:userId',
          pageBuilder: (context, state) => _dataPage(
            context,
            'addWallet',
            state.pathParameters['userId'],
            context.l10n.addWallet,
            (context, state, id) {
              if (!state.portfolios.any((p) => p.id == id)) {
                return const ErrorPage();
              }
              return CRUDWalletPage(userId: id);
            },
          ),
        ),
        GoRoute(
          path: 'addItem/:walletId',
          pageBuilder: (context, state) => _dataPage(
            context,
            'addItem',
            state.pathParameters['walletId'],
            context.l10n.addAsset,
            (context, state, id) {
              if (!state.walletsMap.containsKey(id)) return const ErrorPage();
              return CRUDItemPage(
                userId: state.userId,
                walletId: id,
                colorName: state.walletsMap[id]!.colorName,
                totalValue: state.totalValue,
                currency: state.settings.currencySymbol,
              );
            },
            walletColor: (state, id) => state.walletsMap[id]?.colorName,
          ),
        ),
        GoRoute(
          path: 'moveItem/:itemId',
          pageBuilder: (context, state) => _dataPage(
            context,
            'moveItem',
            state.pathParameters['itemId'],
            context.l10n.move,
            (context, state, id) {
              final item = state.allItems
                  .where((item) => item.id == id)
                  .firstOrNull;
              if (item == null) return const ErrorPage();
              return MoveItemPage(
                item: item,
                wallets: state.walletsMap.values.toList(),
                bloc: context.read<DataCubit>(),
              );
            },
            walletColor: (state, id) => state.allItems
                .where((item) => item.id == id)
                .firstOrNull
                ?.colorName,
          ),
        ),
      ],
    ),
  ],
);

GoRoute _itemRoute() =>
    GoRoute(path: 'editItem/:itemId', pageBuilder: _editItem);
GoRoute _walletRoute() =>
    GoRoute(path: 'editWallet/:walletId', pageBuilder: _editWallet);

CustomTransitionPage<void> _screen(
  GoRouterState state,
  String title,
  Widget child,
) => CustomTransitionPage<void>(
  key: state.pageKey,
  name: title,
  child: child,
  transitionsBuilder: (context, animation, secondaryAnimation, child) =>
      SharedAxisTransition(
        animation: animation,
        secondaryAnimation: secondaryAnimation,
        transitionType: SharedAxisTransitionType.horizontal,
        child: child,
      ),
);

class const App({super.key, final Database? db}) extends StatefulWidget {
  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  final _router = _createRouter();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider<Database>(
      create: (context) => widget.db ?? constructDb(),
      dispose: (db) {
        if (widget.db == null) {
          db.close();
        }
      },
      child: BlocProvider<DataCubit>(
        create: (context) {
          final db = RepositoryProvider.of<Database>(context);
          return DataCubit(db);
        },
        child: BlocSelector<DataCubit, FullData?, (ThemeMode, Locale?, bool)>(
          selector: (state) {
            final themeMode = switch (state?.settings.themeMode) {
              1 => ThemeMode.light,
              2 => ThemeMode.dark,
              _ => ThemeMode.system,
            };
            final langCode = state?.settings.languageCode;
            final locale = (langCode != null && langCode.isNotEmpty)
                ? Locale(langCode)
                : null;
            return (themeMode, locale, state?.temporaryStorage ?? false);
          },
          builder: (context, appPrefs) => MaterialApp.router(
            themeMode: appPrefs.$1,
            locale: appPrefs.$2,
            theme: buildTheme(Brightness.light),
            darkTheme: buildTheme(Brightness.dark),
            builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
              value: Theme.of(context).brightness == Brightness.dark
                  ? SystemUiOverlayStyle.light
                  : SystemUiOverlayStyle.dark,
              child: appPrefs.$3
                  ? Column(
                      // The Navigator blocks semantics painted before its route.
                      verticalDirection: VerticalDirection.up,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: child!),
                        Material(
                          color: Theme.of(context).colorScheme.errorContainer,
                          child: SafeArea(
                            bottom: false,
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Semantics(
                                container: true,
                                excludeSemantics: true,
                                role: SemanticsRole.status,
                                label: context.l10n.temporaryStorageWarning,
                                liveRegion: true,
                                child: Text(
                                  context.l10n.temporaryStorageWarning,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onErrorContainer,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    )
                  : child!,
            ),
            localizationsDelegates: [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            onGenerateTitle: (context) => context.l10n.appTitle,
            routerConfig: _router,
          ),
        ),
      ),
    );
  }
}

CustomTransitionPage<void> _editWallet(
  BuildContext context,
  GoRouterState state,
) => _dataPage(
  context,
  'editWallet',
  state.pathParameters['walletId'],
  context.l10n.editWallet,
  (context, state, id) {
    if (!state.walletsMap.containsKey(id)) return const ErrorPage();
    return CRUDWalletPage(
      userId: state.userId,
      previousWallet: state.walletsMap[id]!,
    );
  },
  walletColor: (state, id) => state.walletsMap[id]?.colorName,
);

CustomTransitionPage<void> _editItem(
  BuildContext context,
  GoRouterState state,
) => _dataPage(
  context,
  'editItem',
  state.pathParameters['itemId'],
  context.l10n.editAsset,
  (context, state, id) {
    final item = state.allItems.where((item) => item.id == id).firstOrNull;
    if (item == null) return const ErrorPage();
    return CRUDItemPage(
      userId: state.userId,
      previousItem: item,
      walletId: item.walletId,
      colorName: item.colorName,
      totalValue: state.totalValue,
      currency: state.settings.currencySymbol,
    );
  },
  walletColor: (state, id) =>
      state.allItems.where((item) => item.id == id).firstOrNull?.colorName,
);

CustomTransitionPage<void> _dataPage(
  BuildContext context,
  String route,
  String? parameter,
  String title,
  Widget Function(BuildContext, FullData, int) build, {
  String? Function(FullData, int)? walletColor,
}) {
  final id = int.tryParse(parameter ?? '');
  return CustomTransitionPage<void>(
    key: ValueKey('$route-$id'),
    name: title,
    child: _DataRouteContent(id, build, walletColor),
    transitionsBuilder: (context, animation, secondaryAnimation, child) =>
        child,
  );
}

class const _DataRouteContent(
  final int? id,
  final Widget Function(BuildContext, FullData, int) resolve,
  final String? Function(FullData, int)? walletColor,
) extends StatefulWidget {
  @override
  State<_DataRouteContent> createState() => _DataRouteContentState();
}

class _DataRouteContentState extends State<_DataRouteContent> {
  FullData? _lastAvailable;

  @override
  Widget build(BuildContext context) {
    final route = ModalRoute.of(context)!;
    final id = widget.id;
    return BlocBuilder<DataCubit, FullData?>(
      builder: (context, data) {
        final closing = route.animation!.status == AnimationStatus.reverse;
        // Drift can publish the deletion before Navigator starts reversing.
        if ((closing || isDeletingRoute(route)) && _lastAvailable != null) {
          data = _lastAvailable;
        }
        final child = id == null
            ? const ErrorPage()
            : data == null
            ? const Scaffold(body: Center(child: CircularProgressIndicator()))
            : widget.resolve(context, data, id);
        if (child is! ErrorPage && data != null) _lastAvailable = data;
        final color = id == null || data == null
            ? null
            : widget.walletColor?.call(data, id);
        final theme = color == null
            ? null
            : buildTheme(Theme.of(context).brightness, colorName: color);
        return SharedAxisTransition(
          animation: route.animation!,
          secondaryAnimation: route.secondaryAnimation!,
          transitionType: SharedAxisTransitionType.horizontal,
          fillColor: theme?.colorScheme.surfaceContainer,
          child: theme == null ? child : Theme(data: theme, child: child),
        );
      },
    );
  }
}

class const ErrorPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              context.l10n.pageNotFound,
              style: TextStyle(fontFamily: 'IBM Plex Mono', fontSize: 44),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              child: Text(context.l10n.goHome),
              onPressed: () {
                context.go('/');
              },
            ),
          ],
        ),
      ),
    );
  }
}
