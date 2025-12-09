// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Expense Manager';

  @override
  String get login => 'Login';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get noAccount => 'No account? Register now!';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get loginError => 'Login Error';

  @override
  String get wrongCredentials => 'Wrong Email or Password.';

  @override
  String get transactions => 'Transactions';

  @override
  String get reports => 'Reports';

  @override
  String get settings => 'Settings';

  @override
  String get personalProfile => 'Personal Profile';

  @override
  String get displayName => 'Display Name';

  @override
  String get saveProfile => 'Save Profile';

  @override
  String get appearance => 'Appearance';

  @override
  String get darkMode => 'Dark Mode';

  @override
  String get on => 'On';

  @override
  String get off => 'Off';

  @override
  String get customization => 'Customization';

  @override
  String get categoryManagement => 'Category Management';

  @override
  String get budgetSetup => 'Budget Setup';

  @override
  String get restoreDefaults => 'Restore Default Categories';

  @override
  String get account => 'Account';

  @override
  String get changePassword => 'Change Password';

  @override
  String get logout => 'Logout';

  @override
  String get language => 'Language';

  @override
  String get selectLanguage => 'Select Language';

  @override
  String get cancel => 'Cancel';

  @override
  String get ok => 'OK';

  @override
  String get saveSuccess => 'Saved successfully';

  @override
  String get restoreSuccess => 'Restored successfully';

  @override
  String get error => 'Error';

  @override
  String get deleteTransaction => 'Delete Transaction';

  @override
  String get undo => 'Undo';

  @override
  String get week => 'Week';

  @override
  String get month => 'Month';

  @override
  String get year => 'Year';

  @override
  String get custom => 'Options';

  @override
  String get spendingWeek => 'Weekly Spending';

  @override
  String spendingYear(Object year) {
    return 'Spending in $year';
  }

  @override
  String get spendingTrends => '6-Month Trends';

  @override
  String get income => 'Income';

  @override
  String get expense => 'Expense';

  @override
  String get balance => 'Balance';

  @override
  String get budgetStatus => 'Budget Status';

  @override
  String get allBudgets => 'All Budgets';

  @override
  String get viewAll => 'View All';

  @override
  String get noSpending => 'No spending';

  @override
  String get exportCSV => 'Export CSV';

  @override
  String get exporting => 'Exporting...';

  @override
  String get noDataExport => 'No data to export.';

  @override
  String exportError(Object error) {
    return 'Export error: $error';
  }

  @override
  String overBudget(Object amount) {
    return 'Over budget: $amount';
  }

  @override
  String get csvDate => 'Date';

  @override
  String get csvTitle => 'Title';

  @override
  String get csvCategory => 'Category';

  @override
  String get csvType => 'Type';

  @override
  String get csvAmount => 'Amount';

  @override
  String get csvNote => 'Note';

  @override
  String get assistant => 'Assistant';

  @override
  String get chatWelcome => 'Hello! How can I help you?';

  @override
  String get chatHint => 'Type \'Spent 50k for breakfast\'...';

  @override
  String get adminPortal => 'Admin Portal';

  @override
  String get userManagement => 'User Management';

  @override
  String get supportRequests => 'Support Requests';

  @override
  String get sendSupport => 'Contact Support';

  @override
  String get supportHint => 'Enter your request...';

  @override
  String get sentSuccess => 'Sent successfully!';

  @override
  String get adminLogin => 'Admin Login';

  @override
  String get adminPassword => 'Admin Password';

  @override
  String get monthLabel => 'Month';

  @override
  String get currentMonthBalance => 'Current Month Balance';

  @override
  String get searchTransaction => 'Search transactions...';

  @override
  String get allCategories => 'All Categories';

  @override
  String get delete => 'Xóa';
}
