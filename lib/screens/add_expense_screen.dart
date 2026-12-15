import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../app/app_router.dart';
import '../models/transaction_model.dart';
import '../services/auth_service.dart';
import '../services/moment_image_service.dart';
import '../services/receipt_ocr_service.dart';
import '../providers/transaction_provider.dart';
import '../theme/app_colors.dart';
import '../utils/currency_input_formatter.dart';
import '../widgets/app_bottom_nav.dart';
import '../services/local_notification_service.dart';
import '../widgets/finance_ui.dart';
import '../widgets/moment_image.dart';

class AddExpenseScreen extends StatefulWidget {
  const AddExpenseScreen({super.key});

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final MomentImageService _momentImages = MomentImageService();
  final ReceiptOcrService _ocrService = ReceiptOcrService();

  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  String _type = 'expense';
  String? _selectedCategoryId;
  String? _selectedWalletId;
  String? _imagePath;

  DateTime _selectedDate = DateTime.now();

  bool _loading = true;
  bool _saving = false;
  bool _scanningOcr = false;

  String? _loadError;

  List<Map<String, dynamic>> _categories = [];
  List<Map<String, dynamic>> _wallets = [];

  final ImagePicker _picker = ImagePicker();

  User? get _user => FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _titleController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  // Chụp / chọn và lưu ảnh local (hoặc data URL trên Web)
  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        maxWidth: 1200,
        imageQuality: 70,
      );

      if (pickedFile != null && mounted) {
        final savedPath = await MomentImageService.persistPickedImage(
          pickedFile,
        );

        if (!mounted) return;
        setState(() {
          _imagePath = savedPath;
        });
      }
    } on PlatformException catch (error) {
      debugPrint('[ADD_TRANSACTION] Image permission error: $error');
      if (source == ImageSource.camera &&
          error.code.toLowerCase().contains('denied')) {
        _showMessage(
          'Chưa có quyền camera. Hãy bật quyền Camera trong Cài đặt ứng dụng.',
        );
      } else {
        _showMessage('Không thể chọn ảnh: ${error.message ?? error.code}');
      }
    } catch (e) {
      debugPrint('[ADD_TRANSACTION] Image pick error: $e');
      _showMessage('Không thể chọn ảnh: $e');
    }
  }

  String _inferMimeType(XFile file) {
    final declared = file.mimeType?.toLowerCase();
    if (declared != null && declared.startsWith('image/')) {
      return declared;
    }
    final name = file.name.toLowerCase();
    if (name.endsWith('.png')) return 'image/png';
    if (name.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }

  Future<void> _showOcrSourceSheet() async {
    if (_saving || _scanningOcr) return;
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(
                    Icons.camera_alt_outlined,
                    color: AppColors.primary,
                  ),
                  title: const Text('Chụp ảnh hóa đơn'),
                  onTap: () => Navigator.pop(sheetContext, ImageSource.camera),
                ),
                ListTile(
                  leading: const Icon(
                    Icons.photo_library_outlined,
                    color: AppColors.primary,
                  ),
                  title: const Text('Chọn hóa đơn từ thư viện'),
                  onTap: () => Navigator.pop(sheetContext, ImageSource.gallery),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (source != null) {
      await _scanReceipt(source);
    }
  }

  Future<void> _scanReceipt(ImageSource source) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        imageQuality: 75,
      );
      if (pickedFile == null || !mounted) return;

      setState(() => _scanningOcr = true);

      final bytes = await pickedFile.readAsBytes();
      final mimeType = _inferMimeType(pickedFile);
      final categoryNames = _filteredCategories
          .map((c) => (c['name'] ?? '').toString())
          .where((name) => name.isNotEmpty)
          .toList();

      final ocrFuture = _ocrService.scanReceipt(
        imageBytes: bytes,
        mimeType: mimeType,
        availableCategories: categoryNames,
      );
      final saveFuture = MomentImageService.persistPickedImage(pickedFile);

      final result = await ocrFuture;
      final savedPath = await saveFuture;

      if (!mounted) return;

      setState(() {
        _imagePath = savedPath;
        if (result.amount != null && result.amount! > 0) {
          _amountController.text = CurrencyInputFormatter.formatInt(
            result.amount!,
          );
        }
        if (result.title != null && result.title!.isNotEmpty) {
          _titleController.text = result.title!;
        }
        if (result.note != null &&
            result.note!.isNotEmpty &&
            _noteController.text.trim().isEmpty) {
          _noteController.text = result.note!;
        }
        if (result.date != null) {
          _selectedDate = result.date!;
        }
        if (result.categoryName != null) {
          final target = result.categoryName!.toLowerCase();
          for (final cat in _filteredCategories) {
            final name = (cat['name'] ?? '').toString().toLowerCase();
            if (name == target ||
                name.contains(target) ||
                target.contains(name)) {
              _selectedCategoryId = cat['id'] as String?;
              break;
            }
          }
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Đã đọc hóa đơn bằng AI. Vui lòng kiểm tra lại thông tin.',
          ),
          backgroundColor: AppColors.income,
        ),
      );
    } on ReceiptOcrException catch (e) {
      if (!mounted) return;
      _showMessage(e.message);
    } catch (e) {
      if (!mounted) return;
      debugPrint('[ADD_TRANSACTION] OCR error: $e');
      _showMessage('Không thể quét hóa đơn: $e');
    } finally {
      if (mounted) {
        setState(() => _scanningOcr = false);
      }
    }
  }

  int _readAmount(dynamic value) {
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  String _formatMoney(int amount) {
    final negative = amount < 0;
    final text = amount.abs().toString();
    final buffer = StringBuffer();

    for (int i = 0; i < text.length; i++) {
      if (i > 0 && (text.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(text[i]);
    }

    return '${negative ? '-' : ''}${buffer.toString()} đ';
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _loadData() async {
    if (!mounted) return;

    setState(() {
      _loading = true;
      _loadError = null;
    });

    try {
      final user = _user;
      if (user == null) {
        throw StateError('Bạn chưa đăng nhập.');
      }

      await AuthService().retryDefaultData();

      final userRef = _firestore.collection('users').doc(user.uid);

      final results = await Future.wait([
        userRef.collection('categories').get(),
        userRef.collection('wallets').get(),
      ]);

      final categorySnapshot = results[0];
      final walletSnapshot = results[1];

      final categories = categorySnapshot.docs.map((doc) {
        return <String, dynamic>{...doc.data(), 'id': doc.id};
      }).toList();

      final wallets = walletSnapshot.docs.map((doc) {
        return <String, dynamic>{...doc.data(), 'id': doc.id};
      }).toList();

      if (!mounted) return;

      setState(() {
        _categories = categories;
        _wallets = wallets;

        final walletExists = _wallets.any(
          (wallet) => wallet['id'] == _selectedWalletId,
        );

        if (!walletExists) {
          final defaults = _wallets.where(
            (wallet) => wallet['isDefault'] == true,
          );

          _selectedWalletId = defaults.isNotEmpty
              ? defaults.first['id'] as String
              : (_wallets.isNotEmpty ? _wallets.first['id'] as String : null);
        }

        _updateSelectedCategory();
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _loadError = error.toString();
        _loading = false;
      });

      debugPrint('[ADD_TRANSACTION] Load error: $error');
    }
  }

  List<Map<String, dynamic>> get _filteredCategories {
    return _categories.where((category) {
      return category['type'] == _type;
    }).toList();
  }

  void _updateSelectedCategory() {
    final available = _filteredCategories;

    if (available.isEmpty) {
      _selectedCategoryId = null;
      return;
    }

    final exists = available.any(
      (category) => category['id'] == _selectedCategoryId,
    );

    if (!exists) {
      _selectedCategoryId = available.first['id'] as String;
    }
  }

  void _changeType(String type) {
    if (_saving) return;

    setState(() {
      _type = type;
      _selectedCategoryId = null;
      _updateSelectedCategory();
    });
  }

  Future<void> _pickDate() async {
    if (_saving) return;

    final result = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Chọn ngày giao dịch',
      cancelText: 'Hủy',
      confirmText: 'Chọn',
    );

    if (result != null && mounted) {
      setState(() {
        _selectedDate = DateTime(
          result.year,
          result.month,
          result.day,
          _selectedDate.hour,
          _selectedDate.minute,
        );
      });
    }
  }

  Future<void> _pickTime() async {
    if (_saving) return;

    final result = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_selectedDate),
      helpText: 'Chọn giờ giao dịch',
    );

    if (result != null && mounted) {
      setState(() {
        _selectedDate = DateTime(
          _selectedDate.year,
          _selectedDate.month,
          _selectedDate.day,
          result.hour,
          result.minute,
        );
      });
    }
  }

  Future<void> _saveTransaction() async {
    if (_saving || _loading) return;

    final user = _user;
    if (user == null) {
      _showMessage('Bạn cần đăng nhập trước.');
      return;
    }

    final amount = CurrencyInputFormatter.parseInt(_amountController.text);

    if (amount == null || amount <= 0) {
      _showMessage('Vui lòng nhập số tiền lớn hơn 0.');
      return;
    }

    if (_selectedCategoryId == null) {
      _showMessage('Vui lòng chọn danh mục.');
      return;
    }

    if (_selectedWalletId == null) {
      _showMessage('Vui lòng chọn ví.');
      return;
    }

    final selectedCategory = _filteredCategories.where(
      (category) => category['id'] == _selectedCategoryId,
    );

    final selectedWallet = _wallets.where(
      (wallet) => wallet['id'] == _selectedWalletId,
    );

    if (selectedCategory.isEmpty || selectedWallet.isEmpty) {
      _showMessage('Danh mục hoặc ví không hợp lệ.');
      return;
    }

    setState(() {
      _saving = true;
    });

    String? uploadedImageUrl;
    try {
      final userRef = _firestore.collection('users').doc(user.uid);
      final transactionRef = userRef.collection('transactions').doc();

      final categoryId = _selectedCategoryId!;
      final categoryName = selectedCategory.first['name']?.toString() ?? 'Khác';
      final walletId = _selectedWalletId!;
      final title = _titleController.text.trim();
      final note = _noteController.text.trim();

      if (_imagePath != null) {
        try {
          uploadedImageUrl = await _momentImages.upload(
            userId: user.uid,
            transactionId: transactionRef.id,
            localPath: _imagePath!,
          );
        } on FirebaseException catch (error) {
          // Nếu Firebase Storage chưa bật/chưa cấp quyền, giữ lại ảnh cục bộ để không mất khoảnh khắc.
          debugPrint(
            '[ADD_TRANSACTION] Storage upload failed (${error.code}), '
            'fallback to local image: ${error.message}',
          );
          uploadedImageUrl = _imagePath;
        }
      }

      if (!mounted) {
        await _cleanupUploadedImage(uploadedImageUrl);
        return;
      }
      await context.read<TransactionProvider>().addTransactionWithWalletUpdate(
        TransactionModel(
          id: transactionRef.id,
          userId: user.uid,
          categoryId: categoryId,
          walletId: walletId,
          amount: amount,
          type: _type,
          categoryName: categoryName,
          title: title,
          note: note,
          date: _selectedDate,
          imagePath: uploadedImageUrl,
        ),
        categoryName: categoryName,
      );

      if (_type == 'expense') {
        await _notifyIfBudgetThresholdCrossed(
          userRef: userRef,
          categoryId: categoryId,
          categoryName: categoryName,
          addedAmount: amount,
          transactionDate: _selectedDate,
        );
      }

      debugPrint(
        '[ADD_TRANSACTION] Saved: '
        '${transactionRef.id}, amount=$amount, type=$_type',
      );

      if (!mounted) return;

      _showMessage('Đã lưu giao dịch thành công!');
      context.go(AppRouter.home);
    } on FirebaseException catch (error) {
      await _cleanupUploadedImage(uploadedImageUrl);
      if (!mounted) return;
      _showMessage('Không lưu được giao dịch: ${error.message ?? error.code}');
    } catch (error) {
      await _cleanupUploadedImage(uploadedImageUrl);
      _showMessage('Không thể lưu giao dịch: $error');
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  Future<void> _cleanupUploadedImage(String? imageUrl) async {
    try {
      await _momentImages.deleteRemote(imageUrl);
    } on FirebaseException catch (error) {
      debugPrint('[ADD_TRANSACTION] Image cleanup failed: $error');
      _showMessage(
        'Giao dịch chưa được lưu và ảnh tạm chưa xóa được. '
        'Lỗi: ${error.message ?? error.code}',
      );
    }
  }

  Future<void> _notifyIfBudgetThresholdCrossed({
    required DocumentReference<Map<String, dynamic>> userRef,
    required String categoryId,
    required String categoryName,
    required int addedAmount,
    required DateTime transactionDate,
  }) async {
    try {
      final now = DateTime.now();

      // Chỉ cảnh báo cho giao dịch thuộc tháng hiện tại.
      if (transactionDate.year != now.year ||
          transactionDate.month != now.month) {
        return;
      }

      final year = transactionDate.year;
      final month = transactionDate.month.toString().padLeft(2, '0');

      // Các mã tài liệu phải khớp với cách SetBudget lưu dữ liệu.
      final budgetId = '${categoryId}_${year}_$month';
      final monthlyGoalId = '${year}_$month';

      final budgetSnapshot = await userRef
          .collection('budgets')
          .doc(budgetId)
          .get();

      final goalSnapshot = await userRef
          .collection('monthly_budget_totals')
          .doc(monthlyGoalId)
          .get();

      // Chỉ gửi cảnh báo nếu người dùng đã bật công tắc 90% và lưu mục tiêu.
      if (goalSnapshot.data()?['notifyAt90'] != true) return;
      if (!budgetSnapshot.exists) return;

      final limit = _readAmount(budgetSnapshot.data()?['amount']);
      if (limit <= 0) return;

      // Lấy các giao dịch sau khi giao dịch mới đã được lưu.
      final transactionsSnapshot = await userRef
          .collection('transactions')
          .get();

      var spentAfter = 0;

      for (final doc in transactionsSnapshot.docs) {
        final data = doc.data();

        if (data['type'] != 'expense' || data['categoryId'] != categoryId) {
          continue;
        }

        final rawDate = data['date'];
        final date = rawDate is Timestamp ? rawDate.toDate() : null;

        if (date == null || date.year != year || date.month != now.month) {
          continue;
        }

        spentAfter += _readAmount(data['amount']);
      }

      // Giao dịch vừa lưu đã nằm trong spentAfter, nên trừ nó để tính mức trước đó.
      final spentBefore = spentAfter - addedAmount;

      final reached90 =
          spentBefore * 10 < limit * 9 && spentAfter * 10 >= limit * 9;
      final crossedLimit = spentBefore <= limit && spentAfter > limit;

      if (!reached90 && !crossedLimit) return;

      final isOver = spentAfter > limit;
      final percent = (spentAfter * 100 / limit).round();

      final title = isOver
          ? 'Đã vượt ngân sách $categoryName'
          : 'Sắp đạt giới hạn $categoryName';

      final message = isOver
          ? 'Đã chi ${formatVnd(spentAfter)} trên hạn mức ${formatVnd(limit)}.'
          : 'Đã sử dụng $percent% hạn mức $categoryName.';

      await LocalNotificationService.showBudgetWarning(
        id: budgetId.hashCode & 0x7fffffff,
        title: title,
        message: message,
      );

      final noticeId = 'budget_$budgetId';

      await userRef.collection('notifications').doc(noticeId).set({
        'id': noticeId,
        'userId': userRef.id,
        'title': title,
        'message': message,
        'type': 'budget_warning',
        'isRead': false,
        'budgetId': budgetId,
        'categoryId': categoryId,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      // Giao dịch đã được lưu; lỗi cảnh báo không được làm báo nhầm là lưu giao dịch thất bại.
      debugPrint('[BUDGET_NOTIFICATION] Không gửi được cảnh báo: $error');
    }
  }

  // =========================================
  // 5. NÚT CHỌN THU / CHI
  // =========================================

  Widget _typeChip({required String text, required String type}) {
    final active = _type == type;
    final theme = Theme.of(context);

    return InkWell(
      onTap: _saving ? null : () => _changeType(type),
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 46,
        decoration: BoxDecoration(
          color: active ? AppColors.primary : theme.scaffoldBackgroundColor,
          borderRadius: BorderRadius.circular(14),
        ),
        alignment: Alignment.center,
        child: Text(
          text,
          style: TextStyle(
            color: active ? Colors.white : theme.colorScheme.onSurface,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
  }) {
    final theme = Theme.of(context);

    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
      ),
      prefixIcon: Icon(icon, color: AppColors.primary),
      filled: true,
      fillColor: theme.colorScheme.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: theme.dividerColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: theme.dividerColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
    );
  }

  Widget _buildForm() {
    final categories = _filteredCategories;
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: _typeChip(text: 'Chi tiêu', type: 'expense'),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _typeChip(text: 'Thu nhập', type: 'income'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: (_saving || _scanningOcr) ? null : _showOcrSourceSheet,
            icon: _scanningOcr
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.document_scanner_outlined, size: 20),
            label: Text(
              _scanningOcr
                  ? 'Đang đọc hóa đơn bằng AI...'
                  : 'Quét hóa đơn tự động (AI OCR)',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: BorderSide(
                color: AppColors.primary.withValues(alpha: 0.45),
              ),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _amountController,
            enabled: !_saving,
            keyboardType: TextInputType.number,
            inputFormatters: const [CurrencyInputFormatter()],
            decoration: _inputDecoration(
              hint: 'Ví dụ: 1.000.000 đ',
              icon: Icons.payments_outlined,
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _titleController,
            enabled: !_saving,
            textCapitalization: TextCapitalization.sentences,
            decoration: _inputDecoration(
              hint: 'Tên món / nội dung',
              icon: Icons.receipt_long_outlined,
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _noteController,
            enabled: !_saving,
            maxLines: 2,
            minLines: 1,
            decoration: _inputDecoration(
              hint: 'Ghi chú',
              icon: Icons.edit_note,
            ),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            key: ValueKey('category_$_type'),
            initialValue: _selectedCategoryId,
            isExpanded: true,
            decoration: _inputDecoration(
              hint: 'Danh mục',
              icon: Icons.category_outlined,
            ),
            items: categories.map((category) {
              return DropdownMenuItem<String>(
                value: category['id'] as String,
                child: Text(
                  category['name']?.toString() ?? 'Danh mục',
                  overflow: TextOverflow.ellipsis,
                ),
              );
            }).toList(),
            onChanged: _saving
                ? null
                : (value) {
                    setState(() {
                      _selectedCategoryId = value;
                    });
                  },
          ),
          if (categories.isEmpty) ...[
            const SizedBox(height: 8),
            const Text(
              'Chưa có danh mục cho loại giao dịch này.',
              style: TextStyle(color: Colors.redAccent, fontSize: 12),
            ),
          ],
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: _selectedWalletId,
            isExpanded: true,
            decoration: _inputDecoration(
              hint: 'Chọn ví',
              icon: Icons.account_balance_wallet_outlined,
            ),
            items: _wallets.map((wallet) {
              final balance = _readAmount(wallet['balance']);
              final name = wallet['name']?.toString() ?? 'Ví';

              return DropdownMenuItem<String>(
                value: wallet['id'] as String,
                child: Text(
                  '$name (${_formatMoney(balance)})',
                  overflow: TextOverflow.ellipsis,
                ),
              );
            }).toList(),
            onChanged: _saving
                ? null
                : (value) {
                    setState(() {
                      _selectedWalletId = value;
                    });
                  },
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(14),
                  child: InputDecorator(
                    decoration: _inputDecoration(
                      hint: 'Ngày',
                      icon: Icons.calendar_today_outlined,
                    ),
                    child: Text(
                      _formatDate(_selectedDate),
                      style: TextStyle(
                        fontSize: 15,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: InkWell(
                  onTap: _pickTime,
                  borderRadius: BorderRadius.circular(14),
                  child: InputDecorator(
                    decoration: _inputDecoration(
                      hint: 'Giờ',
                      icon: Icons.access_time,
                    ),
                    child: Text(
                      '${_selectedDate.hour.toString().padLeft(2, '0')}:'
                      '${_selectedDate.minute.toString().padLeft(2, '0')}',
                      style: TextStyle(
                        fontSize: 15,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            'Ảnh khoảnh khắc',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          _imagePath == null
              ? Container(
                  height: 120,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: theme.scaffoldBackgroundColor,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: theme.dividerColor),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Chụp món bạn vừa chi tiêu',
                        style: TextStyle(
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: 0.65,
                          ),
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          ElevatedButton.icon(
                            onPressed: _saving
                                ? null
                                : () => _pickImage(ImageSource.camera),
                            icon: const Icon(Icons.camera_alt, size: 18),
                            label: const Text('Máy ảnh'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          OutlinedButton.icon(
                            onPressed: _saving
                                ? null
                                : () => _pickImage(ImageSource.gallery),
                            icon: const Icon(Icons.photo_library, size: 18),
                            label: const Text('Thư viện'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.primary,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                )
              : Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: SizedBox(
                        height: 160,
                        width: double.infinity,
                        child: MomentImage(
                          imagePath: _imagePath!,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: CircleAvatar(
                        backgroundColor: Colors.black54,
                        radius: 18,
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          icon: const Icon(
                            Icons.close,
                            color: Colors.white,
                            size: 18,
                          ),
                          onPressed: _saving
                              ? null
                              : () => setState(() => _imagePath = null),
                        ),
                      ),
                    ),
                  ],
                ),
          const SizedBox(height: 22),
          SizedBox(
            height: 52,
            child: ElevatedButton(
              onPressed: _saving ? null : _saveTransaction,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: _saving
                  ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'Lưu giao dịch',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptySetupState(BuildContext context) {
    final missingCategories = _categories.isEmpty;
    final missingWallets = _wallets.isEmpty;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.account_balance_wallet_outlined,
              size: 52,
              color: AppColors.primary,
            ),
            const SizedBox(height: 12),
            const Text(
              'Chưa thể thêm giao dịch',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              [
                if (missingCategories) 'Bạn cần có ít nhất một danh mục.',
                if (missingWallets) 'Bạn cần tạo ít nhất một ví.',
              ].join('\n'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            if (missingCategories)
              FilledButton.icon(
                onPressed: () async {
                  await context.push(AppRouter.categories);
                  if (mounted) _loadData();
                },
                icon: const Icon(Icons.category_outlined),
                label: const Text('Quản lý danh mục'),
              ),
            if (missingWallets)
              OutlinedButton.icon(
                onPressed: () async {
                  await context.push(AppRouter.wallets);
                  if (mounted) _loadData();
                },
                icon: const Icon(Icons.account_balance_wallet_outlined),
                label: const Text('Tạo ví'),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(title: const Text('Thêm giao dịch')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
          child: _loading
              ? const Padding(
                  padding: EdgeInsets.only(top: 80),
                  child: Center(child: CircularProgressIndicator()),
                )
              : _loadError != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: Colors.redAccent,
                          size: 48,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Không tải được dữ liệu',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(_loadError!, textAlign: TextAlign.center),
                        const SizedBox(height: 20),
                        ElevatedButton.icon(
                          onPressed: _loadData,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Thử lại'),
                        ),
                      ],
                    ),
                  ),
                )
              : (_categories.isEmpty || _wallets.isEmpty)
              ? _emptySetupState(context)
              : _buildForm(),
        ),
      ),
      bottomNavigationBar: AppBottomNav(
        currentIndex: 1,
        onTap: (index) {
          if (_saving) return;

          if (index == 0) context.go(AppRouter.home);
          if (index == 1) context.go(AppRouter.addExpense);
          if (index == 2) context.go(AppRouter.notifications);
          if (index == 3) context.go(AppRouter.profile);
        },
      ),
    );
  }
}
