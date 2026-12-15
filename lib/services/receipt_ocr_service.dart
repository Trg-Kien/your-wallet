import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'api_client_service.dart';

class ReceiptOcrException implements Exception {
  final String message;
  const ReceiptOcrException(this.message);

  @override
  String toString() => message;
}

class ReceiptScanResult {
  final int? amount;
  final String? title;
  final DateTime? date;
  final String? categoryName;
  final String? note;

  const ReceiptScanResult({
    this.amount,
    this.title,
    this.date,
    this.categoryName,
    this.note,
  });

  bool get hasUsefulData =>
      (amount != null && amount! > 0) ||
      (title != null && title!.trim().isNotEmpty);
}

class ReceiptOcrService {
  static const String defaultModelName = 'gemini-3.5-flash-lite';
  static const bool defaultUseBackendOcr = bool.fromEnvironment(
    'USE_BACKEND_OCR',
    defaultValue: false,
  );

  final GenerativeModel? _customModel;
  final ApiClientService? _customApiClient;
  final bool _preferBackendProxy;
  final Future<String?> Function()? _customIdTokenProvider;

  ReceiptOcrService({
    GenerativeModel? model,
    ApiClientService? apiClient,
    bool? preferBackendProxy,
    Future<String?> Function()? idTokenProvider,
  }) : _customModel = model,
       _customApiClient = apiClient,
       _preferBackendProxy = preferBackendProxy ?? defaultUseBackendOcr,
       _customIdTokenProvider = idTokenProvider;

  GenerativeModel _getModel() {
    if (_customModel != null) return _customModel;
    final ai = FirebaseAI.googleAI();
    return ai.generativeModel(
      model: defaultModelName,
      generationConfig: GenerationConfig(
        temperature: 0.1,
        maxOutputTokens: 256,
        responseMimeType: 'application/json',
      ),
    );
  }

  /// Quét ảnh hóa đơn bằng Firebase AI Logic (Gemini) và trích xuất thông tin giao dịch.
  Future<ReceiptScanResult> scanReceipt({
    required Uint8List imageBytes,
    required String mimeType,
    List<String> availableCategories = const [],
  }) async {
    if (imageBytes.isEmpty) {
      throw const ReceiptOcrException('Ảnh hóa đơn trống hoặc không hợp lệ.');
    }

    if (_preferBackendProxy && _customModel == null) {
      return _scanViaBackendProxy(
        imageBytes: imageBytes,
        mimeType: mimeType,
        availableCategories: availableCategories,
      );
    }

    final categoriesText = availableCategories.isEmpty
        ? 'Không có danh sách cố định'
        : availableCategories.join(', ');

    final prompt = '''
Bạn là trợ lý OCR đọc hóa đơn chi tiêu tiếng Việt/tiếng Anh.
Hãy phân tích hình ảnh hóa đơn và trả về DUY NHẤT một đối tượng JSON hợp lệ (không thêm giải thích) theo cấu trúc sau:
{
  "amount": <số nguyên tổng tiền thanh toán cuối cùng theo VNĐ, ví dụ 125000, hoặc null nếu không rõ>,
  "title": "<tên cửa hàng hoặc mô tả ngắn gọn món chính bằng tiếng Việt, tối đa 40 ký tự, hoặc null>",
  "date": "<ngày trên hóa đơn định dạng YYYY-MM-DD, hoặc null nếu không có>",
  "categoryName": "<chọn 1 tên khớp nhất từ danh sách: [$categoriesText], hoặc null nếu không khớp>",
  "note": "<tóm tắt ngắn các món chính nếu có, tối đa 80 ký tự, hoặc null>"
}

Quy tắc:
- Nếu hóa đơn dùng dấu chấm/phẩy phân cách hàng nghìn (ví dụ 55.000đ hoặc 55,000 VND), hãy quy đổi thành số nguyên 55000.
- Ưu tiên tổng tiền phải trả (Tổng cộng / Total / Thành tiền / Khách phải trả) thay vì tiền khách đưa hoặc tiền thừa.
''';

    try {
      final model = _getModel();
      final response = await model.generateContent([
        Content.multi([
          TextPart(prompt),
          InlineDataPart(mimeType, imageBytes),
        ]),
      ]).timeout(const Duration(seconds: 25));

      final text = response.text;
      if (text == null || text.trim().isEmpty) {
        throw const ReceiptOcrException(
          'Không nhận được phản hồi từ AI. Vui lòng thử ảnh rõ nét hơn.',
        );
      }

      final result = parseResponse(text);
      if (!result.hasUsefulData) {
        throw const ReceiptOcrException(
          'Không tìm thấy số tiền hoặc nội dung hóa đơn trong ảnh.',
        );
      }
      return result;
    } on ReceiptOcrException {
      rethrow;
    } catch (e) {
      final raw = e.toString();
      if (raw.contains('API') ||
          raw.contains('permission') ||
          raw.contains('PERMISSION_DENIED')) {
        throw const ReceiptOcrException(
          'Chưa bật Firebase AI Logic (Gemini API) trên Firebase Console cho dự án này.',
        );
      }
      throw ReceiptOcrException('Lỗi quét hóa đơn: $raw');
    }
  }

  Future<ReceiptScanResult> _scanViaBackendProxy({
    required Uint8List imageBytes,
    required String mimeType,
    required List<String> availableCategories,
  }) async {
    try {
      final token = _customIdTokenProvider != null
          ? await _customIdTokenProvider()
          : await FirebaseAuth.instance.currentUser?.getIdToken();

      if (token == null || token.trim().isEmpty) {
        throw const ReceiptOcrException(
          'Bạn cần đăng nhập để sử dụng tính năng quét hóa đơn qua máy chủ.',
        );
      }

      final client = _customApiClient ?? ApiClientService();
      final result = await client.scanReceiptViaApi(
        imageBytes: imageBytes,
        mimeType: mimeType,
        availableCategories: availableCategories,
        idToken: token,
      );

      if (!result.hasUsefulData) {
        throw const ReceiptOcrException(
          'Không tìm thấy số tiền hoặc nội dung hóa đơn trong ảnh.',
        );
      }
      return result;
    } on ReceiptOcrException {
      rethrow;
    } on ApiConfigException catch (e) {
      throw ReceiptOcrException(e.message);
    } on ApiException catch (e) {
      throw ReceiptOcrException(e.message);
    } catch (e) {
      throw ReceiptOcrException('Lỗi quét hóa đơn: $e');
    }
  }

  /// Parse JSON trả về từ Gemini (hỗ trợ cả trường hợp có markdown code fence).
  static ReceiptScanResult parseResponse(String rawText) {
    final cleaned = _stripMarkdownJsonFence(rawText).trim();
    if (cleaned.isEmpty) {
      throw const ReceiptOcrException('Dữ liệu OCR trả về bị rỗng.');
    }

    final dynamic decoded;
    try {
      decoded = jsonDecode(cleaned);
    } catch (_) {
      throw const ReceiptOcrException(
        'Không thể đọc định dạng dữ liệu từ ảnh hóa đơn.',
      );
    }

    if (decoded is! Map<String, dynamic>) {
      throw const ReceiptOcrException('Kết quả OCR không đúng định dạng.');
    }

    return parseResultMap(decoded);
  }

  static ReceiptScanResult parseResultMap(Map<String, dynamic> decoded) {
    final amount = _parseAmount(decoded['amount']);
    final title = _cleanString(decoded['title']);
    final date = _parseDate(decoded['date']);
    final categoryName = _cleanString(decoded['categoryName']);
    final note = _cleanString(decoded['note']);

    return ReceiptScanResult(
      amount: amount,
      title: title,
      date: date,
      categoryName: categoryName,
      note: note,
    );
  }

  static String _stripMarkdownJsonFence(String text) {
    var result = text.trim();
    if (result.startsWith('```')) {
      final firstNewline = result.indexOf('\n');
      if (firstNewline != -1) {
        result = result.substring(firstNewline + 1);
      }
      if (result.endsWith('```')) {
        result = result.substring(0, result.length - 3);
      }
    }
    return result.trim();
  }

  static int? _parseAmount(dynamic value) {
    if (value == null) return null;
    if (value is int) return value > 0 ? value : null;
    if (value is double) {
      final rounded = value.round();
      return rounded > 0 ? rounded : null;
    }
    if (value is String) {
      final digitsOnly = value.replaceAll(RegExp(r'[^0-9]'), '');
      if (digitsOnly.isEmpty) return null;
      final parsed = int.tryParse(digitsOnly);
      return (parsed != null && parsed > 0) ? parsed : null;
    }
    return null;
  }

  static DateTime? _parseDate(dynamic value) {
    if (value is! String || value.trim().isEmpty) return null;
    final trimmed = value.trim();
    final iso = DateTime.tryParse(trimmed);
    if (iso == null) return null;
    // Bỏ qua ngày quá vô lý (ví dụ trước năm 2000 hoặc quá xa tương lai)
    if (iso.year < 2000 || iso.year > DateTime.now().year + 1) return null;
    return DateTime(iso.year, iso.month, iso.day);
  }

  static String? _cleanString(dynamic value) {
    if (value is! String) return null;
    final trimmed = value.trim();
    if (trimmed.isEmpty || trimmed.toLowerCase() == 'null') return null;
    return trimmed;
  }
}
