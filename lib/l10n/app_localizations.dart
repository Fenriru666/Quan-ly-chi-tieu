import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_vi.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ja'),
    Locale('vi'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In vi, this message translates to:
  /// **'Quản Lý Chi Tiêu'**
  String get appTitle;

  /// No description provided for @login.
  ///
  /// In vi, this message translates to:
  /// **'Đăng nhập'**
  String get login;

  /// No description provided for @email.
  ///
  /// In vi, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @password.
  ///
  /// In vi, this message translates to:
  /// **'Mật khẩu'**
  String get password;

  /// No description provided for @noAccount.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có tài khoản? Đăng ký ngay!'**
  String get noAccount;

  /// No description provided for @forgotPassword.
  ///
  /// In vi, this message translates to:
  /// **'Quên mật khẩu?'**
  String get forgotPassword;

  /// No description provided for @loginError.
  ///
  /// In vi, this message translates to:
  /// **'Lỗi đăng nhập'**
  String get loginError;

  /// No description provided for @wrongCredentials.
  ///
  /// In vi, this message translates to:
  /// **'Sai Email hoặc Mật khẩu.'**
  String get wrongCredentials;

  /// No description provided for @transactions.
  ///
  /// In vi, this message translates to:
  /// **'Giao dịch'**
  String get transactions;

  /// No description provided for @reports.
  ///
  /// In vi, this message translates to:
  /// **'Báo cáo'**
  String get reports;

  /// No description provided for @settings.
  ///
  /// In vi, this message translates to:
  /// **'Cài đặt'**
  String get settings;

  /// No description provided for @personalProfile.
  ///
  /// In vi, this message translates to:
  /// **'Hồ Sơ Cá Nhân'**
  String get personalProfile;

  /// No description provided for @displayName.
  ///
  /// In vi, this message translates to:
  /// **'Tên hiển thị'**
  String get displayName;

  /// No description provided for @saveProfile.
  ///
  /// In vi, this message translates to:
  /// **'Lưu Hồ Sơ'**
  String get saveProfile;

  /// No description provided for @appearance.
  ///
  /// In vi, this message translates to:
  /// **'Giao Diện'**
  String get appearance;

  /// No description provided for @darkMode.
  ///
  /// In vi, this message translates to:
  /// **'Chế độ Tối'**
  String get darkMode;

  /// No description provided for @on.
  ///
  /// In vi, this message translates to:
  /// **'Đang bật'**
  String get on;

  /// No description provided for @off.
  ///
  /// In vi, this message translates to:
  /// **'Đang tắt'**
  String get off;

  /// No description provided for @customization.
  ///
  /// In vi, this message translates to:
  /// **'Tùy Chỉnh'**
  String get customization;

  /// No description provided for @categoryManagement.
  ///
  /// In vi, this message translates to:
  /// **'Quản lý Danh mục'**
  String get categoryManagement;

  /// No description provided for @budgetSetup.
  ///
  /// In vi, this message translates to:
  /// **'Thiết lập Ngân sách'**
  String get budgetSetup;

  /// No description provided for @restoreDefaults.
  ///
  /// In vi, this message translates to:
  /// **'Khôi phục Danh mục Gốc'**
  String get restoreDefaults;

  /// No description provided for @account.
  ///
  /// In vi, this message translates to:
  /// **'Tài Khoản'**
  String get account;

  /// No description provided for @changePassword.
  ///
  /// In vi, this message translates to:
  /// **'Đổi Mật Khẩu'**
  String get changePassword;

  /// No description provided for @logout.
  ///
  /// In vi, this message translates to:
  /// **'Đăng Xuất'**
  String get logout;

  /// No description provided for @language.
  ///
  /// In vi, this message translates to:
  /// **'Ngôn ngữ'**
  String get language;

  /// No description provided for @selectLanguage.
  ///
  /// In vi, this message translates to:
  /// **'Chọn ngôn ngữ'**
  String get selectLanguage;

  /// No description provided for @cancel.
  ///
  /// In vi, this message translates to:
  /// **'Hủy'**
  String get cancel;

  /// No description provided for @ok.
  ///
  /// In vi, this message translates to:
  /// **'Đồng ý'**
  String get ok;

  /// No description provided for @saveSuccess.
  ///
  /// In vi, this message translates to:
  /// **'Đã lưu thành công'**
  String get saveSuccess;

  /// No description provided for @restoreSuccess.
  ///
  /// In vi, this message translates to:
  /// **'Đã khôi phục thành công'**
  String get restoreSuccess;

  /// No description provided for @error.
  ///
  /// In vi, this message translates to:
  /// **'Lỗi'**
  String get error;

  /// No description provided for @deleteTransaction.
  ///
  /// In vi, this message translates to:
  /// **'Xóa giao dịch'**
  String get deleteTransaction;

  /// No description provided for @undo.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn tác'**
  String get undo;

  /// No description provided for @week.
  ///
  /// In vi, this message translates to:
  /// **'Tuần'**
  String get week;

  /// No description provided for @month.
  ///
  /// In vi, this message translates to:
  /// **'Tháng'**
  String get month;

  /// No description provided for @year.
  ///
  /// In vi, this message translates to:
  /// **'Năm'**
  String get year;

  /// No description provided for @custom.
  ///
  /// In vi, this message translates to:
  /// **'Tùy chọn'**
  String get custom;

  /// No description provided for @spendingWeek.
  ///
  /// In vi, this message translates to:
  /// **'Chi tiêu trong tuần'**
  String get spendingWeek;

  /// No description provided for @spendingYear.
  ///
  /// In vi, this message translates to:
  /// **'Chi tiêu năm {year}'**
  String spendingYear(Object year);

  /// No description provided for @spendingTrends.
  ///
  /// In vi, this message translates to:
  /// **'Xu hướng 6 tháng gần nhất'**
  String get spendingTrends;

  /// No description provided for @income.
  ///
  /// In vi, this message translates to:
  /// **'Thu nhập'**
  String get income;

  /// No description provided for @expense.
  ///
  /// In vi, this message translates to:
  /// **'Chi tiêu'**
  String get expense;

  /// No description provided for @balance.
  ///
  /// In vi, this message translates to:
  /// **'Cân đối'**
  String get balance;

  /// No description provided for @budgetStatus.
  ///
  /// In vi, this message translates to:
  /// **'Tình hình Ngân sách'**
  String get budgetStatus;

  /// No description provided for @allBudgets.
  ///
  /// In vi, this message translates to:
  /// **'Tất cả ngân sách'**
  String get allBudgets;

  /// No description provided for @viewAll.
  ///
  /// In vi, this message translates to:
  /// **'Xem tất cả'**
  String get viewAll;

  /// No description provided for @noSpending.
  ///
  /// In vi, this message translates to:
  /// **'Không có chi tiêu'**
  String get noSpending;

  /// No description provided for @exportCSV.
  ///
  /// In vi, this message translates to:
  /// **'Xuất CSV'**
  String get exportCSV;

  /// No description provided for @exporting.
  ///
  /// In vi, this message translates to:
  /// **'Đang xuất...'**
  String get exporting;

  /// No description provided for @noDataExport.
  ///
  /// In vi, this message translates to:
  /// **'Không có dữ liệu để xuất.'**
  String get noDataExport;

  /// No description provided for @exportError.
  ///
  /// In vi, this message translates to:
  /// **'Lỗi xuất file: {error}'**
  String exportError(Object error);

  /// No description provided for @overBudget.
  ///
  /// In vi, this message translates to:
  /// **'Vượt quá: {amount}'**
  String overBudget(Object amount);

  /// No description provided for @csvDate.
  ///
  /// In vi, this message translates to:
  /// **'Ngày'**
  String get csvDate;

  /// No description provided for @csvTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tiêu đề'**
  String get csvTitle;

  /// No description provided for @csvCategory.
  ///
  /// In vi, this message translates to:
  /// **'Danh mục'**
  String get csvCategory;

  /// No description provided for @csvType.
  ///
  /// In vi, this message translates to:
  /// **'Loại'**
  String get csvType;

  /// No description provided for @csvAmount.
  ///
  /// In vi, this message translates to:
  /// **'Số tiền'**
  String get csvAmount;

  /// No description provided for @csvNote.
  ///
  /// In vi, this message translates to:
  /// **'Ghi chú'**
  String get csvNote;

  /// No description provided for @assistant.
  ///
  /// In vi, this message translates to:
  /// **'Trợ lý'**
  String get assistant;

  /// No description provided for @chatWelcome.
  ///
  /// In vi, this message translates to:
  /// **'Xin chào! Tôi có thể giúp gì cho bạn?'**
  String get chatWelcome;

  /// No description provided for @chatHint.
  ///
  /// In vi, this message translates to:
  /// **'Nhập \'Chi 50k ăn sáng\'...'**
  String get chatHint;

  /// No description provided for @adminPortal.
  ///
  /// In vi, this message translates to:
  /// **'Cổng Admin'**
  String get adminPortal;

  /// No description provided for @userManagement.
  ///
  /// In vi, this message translates to:
  /// **'Quản lý người dùng'**
  String get userManagement;

  /// No description provided for @supportRequests.
  ///
  /// In vi, this message translates to:
  /// **'Yêu cầu hỗ trợ'**
  String get supportRequests;

  /// No description provided for @sendSupport.
  ///
  /// In vi, this message translates to:
  /// **'Liên hệ hỗ trợ'**
  String get sendSupport;

  /// No description provided for @supportHint.
  ///
  /// In vi, this message translates to:
  /// **'Nhập nội dung cần hỗ trợ...'**
  String get supportHint;

  /// No description provided for @sentSuccess.
  ///
  /// In vi, this message translates to:
  /// **'Đã gửi thành công!'**
  String get sentSuccess;

  /// No description provided for @adminLogin.
  ///
  /// In vi, this message translates to:
  /// **'Đăng nhập Admin'**
  String get adminLogin;

  /// No description provided for @adminPassword.
  ///
  /// In vi, this message translates to:
  /// **'Mật khẩu Admin'**
  String get adminPassword;

  /// No description provided for @monthLabel.
  ///
  /// In vi, this message translates to:
  /// **'Tháng'**
  String get monthLabel;

  /// No description provided for @currentMonthBalance.
  ///
  /// In vi, this message translates to:
  /// **'Số dư tháng này'**
  String get currentMonthBalance;

  /// No description provided for @searchTransaction.
  ///
  /// In vi, this message translates to:
  /// **'Tìm kiếm giao dịch...'**
  String get searchTransaction;

  /// No description provided for @allCategories.
  ///
  /// In vi, this message translates to:
  /// **'Tất cả danh mục'**
  String get allCategories;

  /// No description provided for @delete.
  ///
  /// In vi, this message translates to:
  /// **'Xóa'**
  String get delete;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ja', 'vi'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ja':
      return AppLocalizationsJa();
    case 'vi':
      return AppLocalizationsVi();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
