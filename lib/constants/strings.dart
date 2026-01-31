class Strings {
  Strings._();

  // App
  static const appTitle = 'ネコペディア';

  // Home Screen
  static const homeTitle = '猫の種類一覧リスト';
  static const searchHint = '猫の種類を検索...';
  static const scrollToTop = 'トップに戻る';
  static const loadMore = 'もっと読み込む';
  static const noData = 'データがありません';
  static const pullToRefresh = '引っ張って更新してください';
  static const retry = '再試行';
  static const defaultError = 'データの取得に失敗しました。後でもう一度お試しください';
  static String noSearchResults(String query) => '「$query」に一致する結果がありません';

  // Detail Screen
  static const detailTitle = '猫の種類詳細';
  static const back = '戻る';

  // Errors
  static const errorNoNetwork = 'ネットワーク接続がありません';
  static const errorTimeout = '接続がタイムアウトしました';
  static const errorServer = 'サーバーに接続できませんでした';
  static const errorUnexpected = 'データの取得に失敗しました。後でもう一度お試しください';
}
