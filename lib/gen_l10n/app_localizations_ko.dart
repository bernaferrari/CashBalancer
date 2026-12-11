// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class AppLocalizationsKo extends AppLocalizations {
  AppLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get appTitle => 'Cash Balancer';

  @override
  String get mainEmptyTitle => '첫 번째 지갑을 추가하세요.';

  @override
  String get mainEmptySubtitle =>
      '자산을 지갑으로 묶고 목표 비중을 정하면, 무엇을 사고팔아야 할지 정확히 알려드려요.';

  @override
  String get mainDialogValidator => '텍스트를 입력해 주세요';

  @override
  String get addWallet => '지갑 추가';

  @override
  String get addAWallet => '새 지갑 추가';

  @override
  String get editWallet => '지갑 편집';

  @override
  String get allItems => '모든 자산';

  @override
  String get targetSettings => '전체 지갑 합계가 아닌 각 지갑 내부에서 합계가 100%가 되도록 계산합니다.';

  @override
  String get assetNameHint => '저축, Bitcoin, AAPL…';

  @override
  String get walletNameHint => '주식, 암호화폐, 비상금…';

  @override
  String get pressToAdd => '+ 버튼을 눌러 추가하세요.';

  @override
  String get howMuchTarget => '원하는 목표 비중(%)을 설정하세요.';

  @override
  String get value => '금액';

  @override
  String get move => '이동';

  @override
  String assetMoved(String itemName, String walletName) {
    return '$itemName 항목을 $walletName 지갑으로 옮겼습니다';
  }

  @override
  String moveWallet(String itemName) {
    return '\"$itemName\" 이동';
  }

  @override
  String get addAsset => '자산 추가';

  @override
  String get editAsset => '자산 편집';

  @override
  String get dialogAssetName => '이름';

  @override
  String get dialogAssetTarget => '목표';

  @override
  String get dialogSave => '저장';

  @override
  String get dialogSaveAddMore => '저장 후 계속 추가';

  @override
  String get dialogCancel => '취소';

  @override
  String get dialogDelete => '삭제';

  @override
  String get settings => '설정';

  @override
  String get currencySymbol => '통화 기호';

  @override
  String get relativeTarget => '상대적 목표 비중';

  @override
  String get sortBy => '정렬 기준';

  @override
  String get sortBy0 => '금액순';

  @override
  String get sortBy1 => '이름순';

  @override
  String get pleaseEnterCurrency => '통화 기호를 입력하세요 (₩, \$, € 등)';

  @override
  String get invalidValue => '유효하지 않은 숫자 형식입니다';

  @override
  String get valueMustBePositive => '값은 0 이상이어야 합니다';

  @override
  String get targetMustBeBetween => '목표 비중은 0에서 100 사이여야 합니다';

  @override
  String get designedDeveloped => 'Bernardo Ferrari가 디자인하고 개발했습니다.';

  @override
  String get buyOnlyRebalance => '매수 전용 리밸런싱';

  @override
  String get buyOnlyRebalanceSubtitle => '초과 자산을 매도하지 않고 신규 투자금 매수만으로 리밸런싱합니다.';

  @override
  String get rebalanceCalculator => '투자 및 리밸런싱 계산기';

  @override
  String get amountToInvest => '투자할 금액';

  @override
  String get autoFillBuyOnly => '매도 없이 균형을 맞추는 최소 금액';

  @override
  String get applyInvestment => '포트폴리오에 반영';

  @override
  String get noTargetsSet => '투자금 배분을 계산하려면 지갑이나 자산에 목표 비중을 설정하세요.';

  @override
  String get hold => '유지';

  @override
  String get portfolios => '포트폴리오 및 목표';

  @override
  String get newPortfolio => '새 포트폴리오 / 목표';

  @override
  String get themeAuto => '자동';

  @override
  String get themeLight => '라이트';

  @override
  String get themeDark => '다크';

  @override
  String get quantity => '수량';

  @override
  String get loadSamplePortfolio => '샘플 포트폴리오 불러오기';

  @override
  String get language => '언어';

  @override
  String get exportBackup => '모든 포트폴리오 내보내기';

  @override
  String get importBackup => '백업 복원';

  @override
  String get total => '합계';

  @override
  String get unitPrice => '단가';

  @override
  String get unitPriceHelper => '한 단위의 가격입니다. 수량을 곱하면 총액이 됩니다.';

  @override
  String get defaultPortfolio => '포트폴리오 #1';

  @override
  String get operationFailed => '변경사항을 저장하지 못했습니다. 다시 시도해 주세요.';

  @override
  String get confirmSales =>
      '이 계획에는 매도가 포함됩니다. Cash Balancer의 잔액과 수량을 업데이트할까요?';

  @override
  String get targetTotalWarning => '목표의 합계가 100%가 아닙니다.';

  @override
  String get saleProceedsWallet => '매도 대금을 보관할 지갑';

  @override
  String get unallocatedCash => '미배정 현금';

  @override
  String get additionalCash => '추가로 필요한 현금';

  @override
  String get tradeRequiresPrice => '거래를 적용하기 전에 양수인 단가를 설정하세요.';

  @override
  String get confirmDeleteContents => '들어 있는 항목도 모두 삭제됩니다.';

  @override
  String deleted(String name) {
    return '$name 삭제 완료';
  }

  @override
  String get undo => '실행 취소';

  @override
  String get edit => '편집';

  @override
  String get pageNotFound => '페이지를 찾을 수 없음';

  @override
  String get goHome => '홈으로 돌아가기';

  @override
  String get chooseBackupFile => 'JSON 파일 선택';

  @override
  String get pasteBackup => '클립보드에서 붙여넣기';

  @override
  String get replace => '바꾸기';

  @override
  String get merge => '병합';

  @override
  String get restoreExplanation =>
      '병합은 기존 데이터를 유지하고 빠진 항목을 추가합니다. 바꾸기는 전체 백업이면 모든 포트폴리오를, 이전 형식이면 현재 포트폴리오를 덮어씁니다.';

  @override
  String get backupRestored => '백업을 복원했습니다.';

  @override
  String get invalidBackup => '올바른 Cash Balancer 백업 파일이 아닙니다.';

  @override
  String get legacyBackupSettings =>
      '이 백업에는 리밸런싱 설정이 저장되어 있지 않습니다. 설정이 없는 복원된 포트폴리오에는 현재 포트폴리오의 설정이 적용됩니다.';

  @override
  String get backupTargetModeConflict =>
      '이 백업은 기존 포트폴리오의 목표 모드와 다른 모드를 사용합니다. 병합하면 가져온 목표의 의미가 달라집니다. 교체하면 원래 설정을 복원할 수 있습니다.';

  @override
  String get sampleStocks => '주식';

  @override
  String get sampleCrypto => '암호화폐';

  @override
  String get sampleCash => '현금';

  @override
  String get sampleSavings => '고금리 저축';

  @override
  String get quickPrice => '가격 업데이트';

  @override
  String get walletsLabel => '지갑';

  @override
  String get enterAmountToApply => '비워 두면 지금 가진 자산만으로 리밸런싱해요.';

  @override
  String get balanceOnly => '현금 잔액으로 관리';

  @override
  String get balance => '잔액';

  @override
  String get updateBalance => '잔액 업데이트';

  @override
  String mergePreview(int added, int kept) {
    return '병합하면 $added개 항목을 추가하고 기존 항목 $kept개를 유지합니다. 일치하는 항목의 현재 값은 유지됩니다. 이전 백업은 포트폴리오와 지갑 안에서 이름으로 비교합니다.';
  }

  @override
  String get now => '현재';

  @override
  String get after => '조정 후';

  @override
  String get buy => '매수';

  @override
  String get sell => '매도';

  @override
  String get preferences => '환경설정';

  @override
  String get appearance => '모양';

  @override
  String get backup => '백업';

  @override
  String get sampleDescription => '주식, 암호화폐, 현금으로 둘러보기';

  @override
  String targetAssigned(String percent) {
    return '100% 중 $percent 배분됨';
  }

  @override
  String get amountEntered => '금액을 입력했습니다';

  @override
  String get useAmount => '적용';

  @override
  String get noTarget => '없음';

  @override
  String get balanceOnlySubtitle => '예금이나 현금용: 수량 없이 잔액만 기록해요.';

  @override
  String get currentWallet => '현재';

  @override
  String get reviewTrades => '거래 검토';

  @override
  String get reviewTradeChanges => '계획을 적용하면 Cash Balancer의 잔액과 수량이 업데이트됩니다.';

  @override
  String get tradesApplied => '거래 적용 완료';

  @override
  String get allocationComparison => '자산 배분 비교';

  @override
  String tradeEstimatesForDeposit(String amount) {
    return '예상 거래 금액은 추가 자금 $amount을 기준으로 계산됩니다.';
  }

  @override
  String get temporaryStorageWarning =>
      '임시 저장 중입니다. 페이지를 새로 고치거나 닫으면 변경 사항이 사라집니다. 설정에서 백업을 내보내 보관하세요.';

  @override
  String get assetEditConflict => '다른 곳에서 이 자산을 변경했습니다. 다시 열어 최신 값을 확인하세요.';

  @override
  String get netBuy => '순매수';

  @override
  String get netSell => '순매도';

  @override
  String get globalBasis => '자산 목표는 전체 포트폴리오에서 차지하는 비율입니다.';

  @override
  String get walletBasis => '자산 목표는 각 지갑 내에서 차지하는 비율입니다.';

  @override
  String get convertExplanation =>
      '배분을 유지하려면 목표를 변환하세요. 숫자를 유지하면 의미가 달라져 거래가 바뀔 수 있습니다.';

  @override
  String get keepExplanation =>
      '배분을 바꾸지 않고 목표를 변환할 수 없습니다. 숫자를 유지한다면 거래 전에 목표를 확인하세요.';

  @override
  String get keepNumbers => '숫자 유지';

  @override
  String get convertTargets => '목표 변환';

  @override
  String get targetConflict => '지갑과 자산 목표가 다릅니다. 거래에는 자산 목표가 적용됩니다.';

  @override
  String get tradeMath =>
      '거래 금액은 입금 후 목표 금액에서 현재 금액을 뺀 값입니다. 매수 전용 모드에서는 부족액에 비례해 자금을 배분합니다.';

  @override
  String get tradeHelp => '거래 금액 계산 방법';
}
