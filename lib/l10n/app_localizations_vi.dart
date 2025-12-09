// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Vietnamese (`vi`).
class AppLocalizationsVi extends AppLocalizations {
  AppLocalizationsVi([String locale = 'vi']) : super(locale);

  @override
  String get appTitle => 'Quản Lý Chi Tiêu';

  @override
  String get login => 'Đăng nhập';

  @override
  String get email => 'Email';

  @override
  String get password => 'Mật khẩu';

  @override
  String get noAccount => 'Chưa có tài khoản? Đăng ký ngay!';

  @override
  String get forgotPassword => 'Quên mật khẩu?';

  @override
  String get loginError => 'Lỗi đăng nhập';

  @override
  String get wrongCredentials => 'Sai Email hoặc Mật khẩu.';

  @override
  String get transactions => 'Giao dịch';

  @override
  String get reports => 'Báo cáo';

  @override
  String get settings => 'Cài đặt';

  @override
  String get personalProfile => 'Hồ Sơ Cá Nhân';

  @override
  String get displayName => 'Tên hiển thị';

  @override
  String get saveProfile => 'Lưu Hồ Sơ';

  @override
  String get appearance => 'Giao Diện';

  @override
  String get darkMode => 'Chế độ Tối';

  @override
  String get on => 'Đang bật';

  @override
  String get off => 'Đang tắt';

  @override
  String get customization => 'Tùy Chỉnh';

  @override
  String get categoryManagement => 'Quản lý Danh mục';

  @override
  String get budgetSetup => 'Thiết lập Ngân sách';

  @override
  String get restoreDefaults => 'Khôi phục Danh mục Gốc';

  @override
  String get account => 'Tài Khoản';

  @override
  String get changePassword => 'Đổi Mật Khẩu';

  @override
  String get logout => 'Đăng Xuất';

  @override
  String get language => 'Ngôn ngữ';

  @override
  String get selectLanguage => 'Chọn ngôn ngữ';

  @override
  String get cancel => 'Hủy';

  @override
  String get ok => 'Đồng ý';

  @override
  String get saveSuccess => 'Đã lưu thành công';

  @override
  String get restoreSuccess => 'Đã khôi phục thành công';

  @override
  String get error => 'Lỗi';

  @override
  String get deleteTransaction => 'Xóa giao dịch';

  @override
  String get undo => 'Hoàn tác';

  @override
  String get week => 'Tuần';

  @override
  String get month => 'Tháng';

  @override
  String get year => 'Năm';

  @override
  String get custom => 'Tùy chọn';

  @override
  String get spendingWeek => 'Chi tiêu trong tuần';

  @override
  String spendingYear(Object year) {
    return 'Chi tiêu năm $year';
  }

  @override
  String get spendingTrends => 'Xu hướng 6 tháng gần nhất';

  @override
  String get income => 'Thu nhập';

  @override
  String get expense => 'Chi tiêu';

  @override
  String get balance => 'Cân đối';

  @override
  String get budgetStatus => 'Tình hình Ngân sách';

  @override
  String get allBudgets => 'Tất cả ngân sách';

  @override
  String get viewAll => 'Xem tất cả';

  @override
  String get noSpending => 'Không có chi tiêu';

  @override
  String get exportCSV => 'Xuất CSV';

  @override
  String get exporting => 'Đang xuất...';

  @override
  String get noDataExport => 'Không có dữ liệu để xuất.';

  @override
  String exportError(Object error) {
    return 'Lỗi xuất file: $error';
  }

  @override
  String overBudget(Object amount) {
    return 'Vượt quá: $amount';
  }

  @override
  String get csvDate => 'Ngày';

  @override
  String get csvTitle => 'Tiêu đề';

  @override
  String get csvCategory => 'Danh mục';

  @override
  String get csvType => 'Loại';

  @override
  String get csvAmount => 'Số tiền';

  @override
  String get csvNote => 'Ghi chú';

  @override
  String get assistant => 'Trợ lý';

  @override
  String get chatWelcome => 'Xin chào! Tôi có thể giúp gì cho bạn?';

  @override
  String get chatHint => 'Nhập \'Chi 50k ăn sáng\'...';

  @override
  String get adminPortal => 'Cổng Admin';

  @override
  String get userManagement => 'Quản lý người dùng';

  @override
  String get supportRequests => 'Yêu cầu hỗ trợ';

  @override
  String get sendSupport => 'Liên hệ hỗ trợ';

  @override
  String get supportHint => 'Nhập nội dung cần hỗ trợ...';

  @override
  String get sentSuccess => 'Đã gửi thành công!';

  @override
  String get adminLogin => 'Đăng nhập Admin';

  @override
  String get adminPassword => 'Mật khẩu Admin';

  @override
  String get monthLabel => 'Tháng';

  @override
  String get currentMonthBalance => 'Số dư tháng này';

  @override
  String get searchTransaction => 'Tìm kiếm giao dịch...';

  @override
  String get allCategories => 'Tất cả danh mục';

  @override
  String get delete => 'Xóa';
}
