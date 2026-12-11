// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get appTitle => 'Cash Balancer';

  @override
  String get mainEmptyTitle => 'Adicione a sua primeira carteira';

  @override
  String get mainEmptySubtitle =>
      'Agrupe seus ativos em carteiras, defina uma meta para cada uma e veja exatamente o que comprar ou vender.';

  @override
  String get mainDialogValidator => 'Por favor digite algo';

  @override
  String get addWallet => 'Adicionar Carteira';

  @override
  String get addAWallet => 'Adicionar uma Carteira';

  @override
  String get editWallet => 'Editar Carteira';

  @override
  String get allItems => 'Todos os itens';

  @override
  String get targetSettings =>
      'Somar até 100% em cada carteira, em vez de considerar a soma total de todas as carteiras.';

  @override
  String get assetNameHint => 'Poupança, Bitcoin, AAPL…';

  @override
  String get walletNameHint => 'Ações, Cripto, Reserva de emergência…';

  @override
  String get pressToAdd => 'Toque no + para adicionar.';

  @override
  String get howMuchTarget => 'A porcentagem alvo que você desejar.';

  @override
  String get value => 'Valor';

  @override
  String get move => 'Mover';

  @override
  String assetMoved(String itemName, String walletName) {
    return '$itemName foi movido para $walletName';
  }

  @override
  String moveWallet(String itemName) {
    return 'Mover \"$itemName\"';
  }

  @override
  String get addAsset => 'Adicionar Ativo';

  @override
  String get editAsset => 'Editar Ativo';

  @override
  String get dialogAssetName => 'Nome';

  @override
  String get dialogAssetTarget => 'Alvo';

  @override
  String get dialogSave => 'Salvar';

  @override
  String get dialogSaveAddMore => 'Salvar e adicionar mais';

  @override
  String get dialogCancel => 'Cancelar';

  @override
  String get dialogDelete => 'Deletar';

  @override
  String get settings => 'Configurações';

  @override
  String get currencySymbol => 'Moeda';

  @override
  String get relativeTarget => 'Alvo relativo';

  @override
  String get sortBy => 'Ordenar por';

  @override
  String get sortBy0 => 'Valor';

  @override
  String get sortBy1 => 'Nome';

  @override
  String get pleaseEnterCurrency => 'Por favor digite uma moeda (\$, €, etc.)';

  @override
  String get invalidValue => 'Formato de número inválido';

  @override
  String get valueMustBePositive => 'O valor deve ser positivo';

  @override
  String get targetMustBeBetween => 'O alvo deve estar entre 0 e 100';

  @override
  String get designedDeveloped =>
      'Desenhado e desenvolvido por Bernardo Ferrari.';

  @override
  String get buyOnlyRebalance => 'Apenas Comprar (Sem Vendas)';

  @override
  String get buyOnlyRebalanceSubtitle =>
      'Rebalanceie usando apenas novos aportes, sem vender ativos acima do alvo.';

  @override
  String get rebalanceCalculator => 'Investir e Rebalancear';

  @override
  String get amountToInvest => 'Valor para investir';

  @override
  String get autoFillBuyOnly => 'Mín. para equilibrar sem vender';

  @override
  String get applyInvestment => 'Aplicar aporte';

  @override
  String get noTargetsSet =>
      'Defina porcentagens alvo nas suas carteiras ou ativos para calcular a distribuição do aporte.';

  @override
  String get hold => 'Manter';

  @override
  String get portfolios => 'Portfólios e Objetivos';

  @override
  String get newPortfolio => 'Novo Portfólio / Objetivo';

  @override
  String get themeAuto => 'Auto';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeDark => 'Escuro';

  @override
  String get quantity => 'Quantidade';

  @override
  String get loadSamplePortfolio => 'Carregar carteira de exemplo';

  @override
  String get language => 'Idioma';

  @override
  String get exportBackup => 'Exportar todos os portfólios';

  @override
  String get importBackup => 'Restaurar backup';

  @override
  String get total => 'Total';

  @override
  String get unitPrice => 'Preço unitário';

  @override
  String get unitPriceHelper =>
      'Preço de uma unidade. Multiplique pela quantidade para obter o total.';

  @override
  String get defaultPortfolio => 'Portfólio #1';

  @override
  String get operationFailed => 'Não foi possível salvar. Tente novamente.';

  @override
  String get confirmSales =>
      'Este plano inclui vendas. Aplicar o plano para atualizar saldos e quantidades no Cash Balancer?';

  @override
  String get targetTotalWarning => 'As metas não somam 100%.';

  @override
  String get saleProceedsWallet => 'Carteira para o saldo das vendas';

  @override
  String get unallocatedCash => 'Saldo não alocado';

  @override
  String get additionalCash => 'Saldo adicional necessário';

  @override
  String get tradeRequiresPrice =>
      'Defina um preço unitário positivo antes de aplicar as operações.';

  @override
  String get confirmDeleteContents => 'Isso também exclui todo o conteúdo.';

  @override
  String deleted(String name) {
    return 'Você excluiu $name';
  }

  @override
  String get undo => 'Desfazer';

  @override
  String get edit => 'Editar';

  @override
  String get pageNotFound => 'Página não encontrada';

  @override
  String get goHome => 'Voltar ao início';

  @override
  String get chooseBackupFile => 'Selecionar arquivo JSON';

  @override
  String get pasteBackup => 'Colar da área de transferência';

  @override
  String get replace => 'Substituir';

  @override
  String get merge => 'Mesclar';

  @override
  String get restoreExplanation =>
      'Mesclar mantém os dados e adiciona os registros que faltam. Substituir sobrescreve todos os portfólios em um backup completo, ou apenas o ativo em um backup antigo.';

  @override
  String get backupRestored => 'Backup restaurado';

  @override
  String get invalidBackup =>
      'Este arquivo não é um backup válido do Cash Balancer.';

  @override
  String get legacyBackupSettings =>
      'Este backup é anterior ao salvamento das configurações de rebalanceamento. Portfólios restaurados sem configurações usam as do portfólio ativo.';

  @override
  String get backupTargetModeConflict =>
      'Este backup usa um modo de metas diferente para um portfólio existente. Mesclar mudaria o significado das metas importadas. Substituir permite restaurar as configurações originais.';

  @override
  String get sampleStocks => 'Ações';

  @override
  String get sampleCrypto => 'Cripto';

  @override
  String get sampleCash => 'Dinheiro';

  @override
  String get sampleSavings => 'Poupança de alto rendimento';

  @override
  String get quickPrice => 'Atualizar preço';

  @override
  String get walletsLabel => 'Carteiras';

  @override
  String get enterAmountToApply =>
      'Deixe vazio para rebalancear o que você já tem.';

  @override
  String get balanceOnly => 'Registrar como saldo em dinheiro';

  @override
  String get balance => 'Saldo';

  @override
  String get updateBalance => 'Atualizar saldo';

  @override
  String mergePreview(int added, int kept) {
    return 'Mesclar adiciona $added registros e mantém $kept existentes. Seus valores atuais são mantidos quando os registros coincidem. Backups antigos usam os nomes de cada portfólio e carteira.';
  }

  @override
  String get now => 'Agora';

  @override
  String get after => 'Depois';

  @override
  String get buy => 'Comprar';

  @override
  String get sell => 'Vender';

  @override
  String get preferences => 'Preferências';

  @override
  String get appearance => 'Aparência';

  @override
  String get backup => 'Backup';

  @override
  String get sampleDescription => 'Ações, cripto e caixa para explorar';

  @override
  String targetAssigned(String percent) {
    return '$percent de 100% definidos';
  }

  @override
  String get amountEntered => 'Valor preenchido';

  @override
  String get useAmount => 'Usar';

  @override
  String get noTarget => 'Nenhum';

  @override
  String get balanceOnlySubtitle =>
      'Para dinheiro ou poupança. Informe apenas o saldo.';

  @override
  String get currentWallet => 'Atual';

  @override
  String get reviewTrades => 'Revisar operações';

  @override
  String get reviewTradeChanges =>
      'Aplicar o plano atualiza os saldos e as quantidades no Cash Balancer.';

  @override
  String get tradesApplied => 'Operações aplicadas';

  @override
  String get allocationComparison => 'Comparação da alocação';

  @override
  String tradeEstimatesForDeposit(String amount) {
    return 'Os valores estimados consideram um aporte de $amount.';
  }

  @override
  String get temporaryStorageWarning =>
      'Armazenamento temporário. Recarregar ou fechar esta página descarta as alterações. Exporte um backup nas configurações para guardá-las.';

  @override
  String get assetEditConflict =>
      'Este ativo foi alterado em outro lugar. Reabra-o para conferir os valores atuais.';

  @override
  String get netBuy => 'Compra líquida';

  @override
  String get netSell => 'Venda líquida';

  @override
  String get globalBasis =>
      'As metas dos ativos são percentuais do portfólio inteiro.';

  @override
  String get walletBasis =>
      'As metas dos ativos são percentuais de cada carteira.';

  @override
  String get convertExplanation =>
      'Converta as metas para manter a alocação. Manter os números muda o significado deles e pode alterar as operações.';

  @override
  String get keepExplanation =>
      'Não é possível converter essas metas sem mudar a alocação. Se mantiver os números, revise as metas antes de negociar.';

  @override
  String get keepNumbers => 'Manter números';

  @override
  String get convertTargets => 'Converter metas';

  @override
  String get targetConflict =>
      'As metas das carteiras e dos ativos divergem. As operações seguem as metas dos ativos.';

  @override
  String get tradeMath =>
      'Cada operação é a diferença entre o valor desejado após o aporte e o valor atual. No modo só de compras, o aporte é dividido proporcionalmente ao que falta.';

  @override
  String get tradeHelp => 'Como as operações são calculadas';
}
