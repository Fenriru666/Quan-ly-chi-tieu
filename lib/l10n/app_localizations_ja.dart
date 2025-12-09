// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get appTitle => '経費管理';

  @override
  String get login => 'ログイン';

  @override
  String get email => 'メールアドレス';

  @override
  String get password => 'パスワード';

  @override
  String get noAccount => 'アカウントがありませんか？登録';

  @override
  String get forgotPassword => 'パスワードをお忘れですか？';

  @override
  String get loginError => 'ログインエラー';

  @override
  String get wrongCredentials => 'メールアドレスまたはパスワードが間違っています。';

  @override
  String get transactions => '取引';

  @override
  String get reports => 'レポート';

  @override
  String get settings => '設定';

  @override
  String get personalProfile => '個人プロフィール';

  @override
  String get displayName => '表示名';

  @override
  String get saveProfile => 'プロフィールを保存';

  @override
  String get appearance => '外観';

  @override
  String get darkMode => 'ダークモード';

  @override
  String get on => 'オン';

  @override
  String get off => 'オフ';

  @override
  String get customization => 'カスタマイズ';

  @override
  String get categoryManagement => 'カテゴリ管理';

  @override
  String get budgetSetup => '予算設定';

  @override
  String get restoreDefaults => 'デフォルトのカテゴリを復元';

  @override
  String get account => 'アカウント';

  @override
  String get changePassword => 'パスワードの変更';

  @override
  String get logout => 'ログアウト';

  @override
  String get language => '言語';

  @override
  String get selectLanguage => '言語を選択';

  @override
  String get cancel => 'キャンセル';

  @override
  String get ok => 'OK';

  @override
  String get saveSuccess => '正常に保存されました';

  @override
  String get restoreSuccess => '正常に復元されました';

  @override
  String get error => 'エラー';

  @override
  String get deleteTransaction => '取引を削除';

  @override
  String get undo => '元に戻す';

  @override
  String get week => '週';

  @override
  String get month => '月';

  @override
  String get year => '年';

  @override
  String get custom => 'オプション';

  @override
  String get spendingWeek => '今週の支出';

  @override
  String spendingYear(Object year) {
    return '$year年の支出';
  }

  @override
  String get spendingTrends => '過去6ヶ月の傾向';

  @override
  String get income => '収入';

  @override
  String get expense => '支出';

  @override
  String get balance => '残高';

  @override
  String get budgetStatus => '予算状況';

  @override
  String get allBudgets => 'すべての予算';

  @override
  String get viewAll => 'すべて表示';

  @override
  String get noSpending => '支出なし';

  @override
  String get exportCSV => 'CSV出力';

  @override
  String get exporting => '出力中...';

  @override
  String get noDataExport => '出力するデータがありません。';

  @override
  String exportError(Object error) {
    return '出力エラー: $error';
  }

  @override
  String overBudget(Object amount) {
    return '予算超過: $amount';
  }

  @override
  String get csvDate => '日付';

  @override
  String get csvTitle => 'タイトル';

  @override
  String get csvCategory => 'カテゴリ';

  @override
  String get csvType => 'タイプ';

  @override
  String get csvAmount => '金額';

  @override
  String get csvNote => 'メモ';

  @override
  String get assistant => 'アシスタント';

  @override
  String get chatWelcome => 'こんにちは！どのようにお手伝いできますか？';

  @override
  String get chatHint => '「朝食に50k使った」と入力...';

  @override
  String get adminPortal => '管理ポータル';

  @override
  String get userManagement => 'ユーザー管理';

  @override
  String get supportRequests => 'サポートリクエスト';

  @override
  String get sendSupport => 'サポートに連絡';

  @override
  String get supportHint => 'リクエストを入力...';

  @override
  String get sentSuccess => '送信しました！';

  @override
  String get adminLogin => '管理者ログイン';

  @override
  String get adminPassword => '管理者パスワード';

  @override
  String get monthLabel => '月';

  @override
  String get currentMonthBalance => '今月の残高';

  @override
  String get searchTransaction => '取引を検索...';

  @override
  String get allCategories => 'すべてのカテゴリ';

  @override
  String get delete => 'Xóa';
}
