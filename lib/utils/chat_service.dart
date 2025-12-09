import 'package:cloud_firestore/cloud_firestore.dart' hide Transaction;
import 'package:dacn_app/model/category.dart';
import 'package:dacn_app/model/transaction.dart';
import 'package:flutter/material.dart';

class ChatService {
  final String userId;
  final Function(String) onMessage;

  ChatService({required this.userId, required this.onMessage});

  Future<String> startNewConversation() async {
    final docRef = await FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('conversations')
        .add({
          'createdAt': FieldValue.serverTimestamp(),
          'lastMessage': 'Bắt đầu cuộc trò chuyện mới',
          'updatedAt': FieldValue.serverTimestamp(),
        });
    return docRef.id;
  }

  Future<void> processMessage(String text, String conversationId) async {
    // Save user message
    await _saveMessage(text, 'user', conversationId);

    final lowerText = text.toLowerCase().trim();

    // Check for pending action
    final conversationDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('conversations')
        .doc(conversationId)
        .get();

    if (conversationDoc.exists) {
      final data = conversationDoc.data();
      if (data != null && data.containsKey('pending_action')) {
        await _handlePendingAction(
          text,
          conversationId,
          data['pending_action'],
        );
        return;
      }
    }

    // 0. Check for "Help" / "Support" first
    if (_isHelpRequest(lowerText)) {
      await _sendHelpMessage(conversationId);
      return;
    }

    // 1. Check for "Create Category"
    if (_isCreateCategoryRequest(lowerText)) {
      final name = _extractCategoryName(lowerText);
      if (name != null) {
        await _addCategory(name);
        final response = 'Đã tạo danh mục mới: "$name"';
        await _saveReply(conversationId, response);
        return;
      }
    }

    // 2. Flexible Transaction Parsing
    // Step A: Extract Amount
    final amountResult = _parseFlexibleAmount(lowerText);
    if (amountResult == null) {
      // No amount found, and not a help/create command -> Unknown
      await _sendUnknownMessage(conversationId);
      return;
    }

    final double amount = amountResult.amount;
    final String amountString = amountResult.originalString;

    // Step B: Determine Intent (Income vs Expense)
    final type = _determineTransactionType(lowerText);

    // Step C: Extract Note
    String note = _extractNote(lowerText, amountString, type);
    if (note.isEmpty) {
      note = type == TransactionType.expense ? 'Chi tiêu' : 'Thu nhập';
    }

    // Execute
    await _addTransaction(amount, note, type, conversationId);
  }

  Future<void> _handlePendingAction(
    String text,
    String conversationId,
    Map<String, dynamic> pendingAction,
  ) async {
    final lowerText = text.toLowerCase().trim();
    final type = pendingAction['type'];

    if (type == 'confirm_category') {
      if (lowerText == 'tạo' || lowerText == 'tao') {
        final note = pendingAction['note'];
        await _addCategory(note);

        // Add transaction with new category
        // We need to fetch the new category ID, which is a bit tricky since we just added it.
        // For simplicity, we'll search for it by name.
        final catsSnapshot = await FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .collection('categories')
            .where('title', isEqualTo: note)
            .get();

        if (catsSnapshot.docs.isNotEmpty) {
          final categoryId = catsSnapshot.docs.first.id;
          await _executeAddTransaction(
            pendingAction['amount'],
            note,
            TransactionType.values.firstWhere(
              (e) => e.toString() == pendingAction['transaction_type'],
            ),
            categoryId,
          );
          await _saveReply(
            conversationId,
            'Đã tạo danh mục "$note" và thêm giao dịch.',
          );
        } else {
          await _saveReply(
            conversationId,
            'Đã tạo danh mục nhưng có lỗi khi thêm giao dịch.',
          );
        }

        await _clearPendingAction(conversationId);
      } else if (lowerText == 'khác' ||
          lowerText == 'khac' ||
          lowerText == 'other') {
        // Find 'Other' category
        final catsSnapshot = await FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .collection('categories')
            .get();

        String categoryId = 'c6';
        for (var doc in catsSnapshot.docs) {
          final name = removeAccents(
            (doc.data()['title'] as String).toLowerCase(),
          );
          if (name == 'khac' || name == 'other') {
            categoryId = doc.id;
            break;
          }
        }

        await _executeAddTransaction(
          pendingAction['amount'],
          pendingAction['note'],
          TransactionType.values.firstWhere(
            (e) => e.toString() == pendingAction['transaction_type'],
          ),
          categoryId,
        );
        await _saveReply(conversationId, 'Đã thêm vào danh mục "Khác".');
        await _clearPendingAction(conversationId);
      } else if (lowerText == 'hủy' ||
          lowerText == 'huy' ||
          lowerText == 'cancel') {
        await _saveReply(conversationId, 'Đã hủy giao dịch.');
        await _clearPendingAction(conversationId);
      } else {
        await _saveReply(
          conversationId,
          'Vui lòng chọn "Tạo" hoặc "Khác", hoặc gõ "Hủy" để bỏ qua.',
        );
      }
    }
  }

  Future<void> _clearPendingAction(String conversationId) async {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('conversations')
        .doc(conversationId)
        .update({'pending_action': FieldValue.delete()});
  }

  Future<void> _saveReply(String conversationId, String text) async {
    await _saveMessage(text, 'bot', conversationId);
    onMessage(text);
    _updateConversation(conversationId, text);
  }

  bool _isHelpRequest(String text) {
    final helpRegex = RegExp(
      r'(hỗ trợ|ho tro|help|hướng dẫn|huong dan|tôi cần hỗ trợ|làm sao|như thế nào)',
    );
    return helpRegex.hasMatch(text);
  }

  Future<void> _sendHelpMessage(String conversationId) async {
    const response = '''
Tôi có thể giúp bạn:
- Thêm chi tiêu: "Chi 50k ăn sáng", "Ăn lẩu hết 200k"
- Thêm thu nhập: "Thu 10tr lương", "Vừa nhận 500k tiền thưởng"
- Tạo danh mục: "Tạo danh mục Xăng xe"
- Xem báo cáo: Vào tab Báo cáo
''';
    await _saveReply(conversationId, response);
  }

  Future<void> _sendUnknownMessage(String conversationId) async {
    const response =
        'Xin lỗi, tôi chưa hiểu rõ. Bạn hãy thử nhập số tiền cụ thể, ví dụ: "50k ăn sáng" hoặc gõ "Hỗ trợ".';
    await _saveReply(conversationId, response);
  }

  bool _isCreateCategoryRequest(String text) {
    return text.contains('tạo danh mục') ||
        text.contains('tao danh muc') ||
        text.contains('thêm danh mục') ||
        text.contains('them danh muc');
  }

  String? _extractCategoryName(String text) {
    final regex = RegExp(r'(tạo|tao|thêm|them)\s+danh (mục|muc)\s+(.*)');
    final match = regex.firstMatch(text);
    return match?.group(3)?.trim();
  }

  _AmountResult? _parseFlexibleAmount(String text) {
    // Matches: 50k, 50.5k, 50000, 1tr, 1.5 tr, 100 ngàn
    // Group 1: Number part
    // Group 2: Unit part (optional)
    final regex = RegExp(
      r'(\d+(?:[.,]\d+)?)\s*(k|tr|ngàn|ngan|triệu|trieu|d|đ|vnd)?\b',
      caseSensitive: false,
    );

    final match = regex.firstMatch(text);
    if (match == null) return null;

    final numberStr = match.group(1)!.replaceAll(',', '.'); // Normalize decimal
    final unit = match.group(2)?.toLowerCase() ?? '';
    final originalString = match.group(0)!;

    double amount = double.tryParse(numberStr) ?? 0;

    if (unit == 'k' || unit == 'ngàn' || unit == 'ngan') {
      amount *= 1000;
    } else if (unit == 'tr' ||
        unit == 'triệu' ||
        unit == 'trieu' ||
        unit == 'm') {
      amount *= 1000000;
    }

    return _AmountResult(amount, originalString);
  }

  TransactionType _determineTransactionType(String text) {
    // Keywords for Income
    final incomeKeywords = [
      'thu',
      'nhận',
      'nhan',
      'lương',
      'luong',
      'thưởng',
      'thuong',
      'bán',
      'ban',
      'được',
      'duoc',
    ];

    for (final word in incomeKeywords) {
      if (text.contains(word)) return TransactionType.income;
    }

    // Default to expense if any expense keyword is found OR if no keyword found (assume spending)
    return TransactionType.expense;
  }

  String _extractNote(String text, String amountString, TransactionType type) {
    // Remove the amount string
    String note = text.replaceAll(amountString, '');

    // Remove common stop words and intent keywords
    final stopWords = [
      'tôi',
      'toi',
      'vừa',
      'vua',
      'đang',
      'dang',
      'mới',
      'moi',
      'là',
      'la',
      'hết',
      'het',
      'khoảng',
      'khoang',
      'vào',
      'vao',
      'cho',
      'của',
      'cua',
      'từ',
      'tu',
      'chi',
      'tiêu',
      'thu',
      'nhận',
      'mua',
    ];

    for (final word in stopWords) {
      // Remove whole words only
      note = note.replaceAll(RegExp(r'\b' + word + r'\b'), '');
    }

    // Clean up extra spaces
    return note.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  Future<void> _saveMessage(
    String text,
    String role,
    String conversationId,
  ) async {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('conversations')
        .doc(conversationId)
        .collection('messages')
        .add({
          'text': text,
          'role': role,
          'timestamp': FieldValue.serverTimestamp(),
        });
  }

  Future<void> _updateConversation(
    String conversationId,
    String lastMessage,
  ) async {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('conversations')
        .doc(conversationId)
        .update({
          'lastMessage': lastMessage,
          'updatedAt': FieldValue.serverTimestamp(),
        });
  }

  Future<void> deleteConversation(String conversationId) async {
    // Delete all messages in the conversation
    final messages = await FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('conversations')
        .doc(conversationId)
        .collection('messages')
        .get();

    for (var doc in messages.docs) {
      await doc.reference.delete();
    }

    // Delete the conversation document itself
    await FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('conversations')
        .doc(conversationId)
        .delete();
  }

  String removeAccents(String str) {
    var withDia =
        'áàảãạăắằẳẵặâấầẩẫậéèẻẽẹêếềểễệíìỉĩịóòỏõọôốồổỗộơớờởỡợúùủũụưứừửữựýỳỷỹỵđ';
    var withoutDia =
        'aaaaaaaaaaaaaaaaaeeeeeeeeeeeiiiiiooooooooooooooooouuuuuuuuuuuyyyyyd';
    for (int i = 0; i < withDia.length; i++) {
      str = str.replaceAll(withDia[i], withoutDia[i]);
    }
    return str;
  }

  String _formatCurrency(double amount) {
    return '${amount.toStringAsFixed(0)} VNĐ';
  }

  Future<void> _addTransaction(
    double amount,
    String note,
    TransactionType type,
    String conversationId,
  ) async {
    // Fetch all categories
    final catsSnapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('categories')
        .get();

    // Smart Category Matching
    final categoryId = _findBestCategory(note, catsSnapshot.docs);

    if (categoryId == null) {
      // Ask user for confirmation
      await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('conversations')
          .doc(conversationId)
          .update({
            'pending_action': {
              'type': 'confirm_category',
              'amount': amount,
              'note': note,
              'transaction_type': type.toString(),
            },
          });

      final response =
          'Chưa có danh mục phù hợp cho "$note". Bạn muốn tạo danh mục mới hay thêm vào "Khác"? (Gõ "Tạo" hoặc "Khác")';
      await _saveReply(conversationId, response);
      return;
    }

    await _executeAddTransaction(amount, note, type, categoryId);

    final response = type == TransactionType.expense
        ? 'Đã thêm chi tiêu: ${_formatCurrency(amount)} cho "$note"'
        : 'Đã thêm thu nhập: ${_formatCurrency(amount)} từ "$note"';
    await _saveReply(conversationId, response);
  }

  Future<void> _executeAddTransaction(
    double amount,
    String note,
    TransactionType type,
    String categoryId,
  ) async {
    final newTx = Transaction(
      title: note,
      amount: amount,
      type: type,
      date: DateTime.now(),
      categoryId: categoryId,
      note: note,
    );

    await FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('transactions')
        .add(newTx.toJson());
  }

  String? _findBestCategory(
    String note,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> categories,
  ) {
    final noteLower = removeAccents(note.toLowerCase());
    String? bestCategoryId;
    int maxScore = 0;

    // 1. Define keywords for common category types
    final Map<String, List<String>> categoryKeywords = {
      'eating': [
        'an',
        'uong',
        'com',
        'pho',
        'bun',
        'mien',
        'lau',
        'nuong',
        'cafe',
        'tra',
        'banh',
        'keo',
        'nhau',
        'party',
        'tiec',
        'sang',
        'trua',
        'toi',
        'coffee',
        'beer',
        'ruou',
      ],
      'transport': [
        'di',
        'lai',
        'xang',
        'xe',
        'grab',
        'taxi',
        'bus',
        've',
        'gui',
        'rua',
        'bao',
        'duong',
        'dau',
        'nhot',
      ],
      'shopping': [
        'mua',
        'sam',
        'quan',
        'ao',
        'giay',
        'dep',
        'my',
        'pham',
        'shopee',
        'lazada',
        'tiki',
        'sieu',
        'thi',
      ],
      'bills': [
        'dien',
        'nuoc',
        'mang',
        'wifi',
        '4g',
        'nap',
        'the',
        'nha',
        'internet',
        'cap',
      ],
      'health': ['thuoc', 'kham', 'benh', 'bac', 'si', 'vien', 'phi'],
      'entertainment': [
        'xem',
        'phim',
        've',
        'game',
        'netflix',
        'spotify',
        'du',
        'lich',
        'choi',
      ],
      'income': ['luong', 'thuong', 'ban', 'lai', 'loi', 'nhuan'],
    };

    for (var doc in categories) {
      final catData = doc.data();
      final catNameOriginal = (catData['title'] as String).toLowerCase();
      final catName = removeAccents(catNameOriginal);
      int score = 0;

      // Rule 1: Direct containment (Category name is in note)
      // e.g. Note: "tiền xăng", Cat: "Xăng xe" -> "xang" matches
      if (noteLower.contains(catName)) {
        score += 10;
      }

      // Rule 2: Reverse containment (Note is in category name) - rare but possible
      if (catName.contains(noteLower)) {
        score += 5;
      }

      // Rule 3: Keyword Matching
      // Identify which type this category likely belongs to
      String? catType;
      categoryKeywords.forEach((type, keywords) {
        // If category name contains any keyword of a type, assume it's that type
        // e.g. Cat "Ăn uống" contains "an" -> type 'eating'
        for (final kw in keywords) {
          if (catName.contains(kw)) {
            catType = type;
            break;
          }
        }
      });

      // If we identified the category type, check if the note contains keywords of that type
      if (catType != null) {
        final keywords = categoryKeywords[catType]!;
        for (final kw in keywords) {
          // Use word boundary check for better accuracy
          if (noteLower.contains(kw)) {
            score += 2; // Each keyword match adds score
          }
        }
      }

      if (score > maxScore) {
        maxScore = score;
        bestCategoryId = doc.id;
      }
    }

    // Return null if no match found
    if (bestCategoryId == null) {
      // Check if we have a default match like "Khác" or "Other" just in case user wants to skip
      // But for this logic, we return null to trigger the question.
      // Unless the score is 0, meaning absolutely no relation.

      // Actually, let's look for "Khác" as a fallback ONLY if we want to force a category.
      // But here we want to ask. So return null.
      return null;
    }

    return bestCategoryId;
  }

  Future<void> _addCategory(String name) async {
    final newCat = Category(
      title: name,
      icon: Icons.category, // Icon mặc định
      color: Colors.blue, // Màu mặc định
    );

    await FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('categories')
        .add(newCat.toFirestore());
  }
}

class _AmountResult {
  final double amount;
  final String originalString;

  _AmountResult(this.amount, this.originalString);
}
