import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/budget_model.dart';
import 'month_summary_logic.dart';
import 'receipt_ocr_service.dart';

class ApiConfigException implements Exception {
  final String message;

  const ApiConfigException(this.message);

  @override
  String toString() => 'ApiConfigException: $message';
}

class ApiException implements Exception {
  final int statusCode;
  final String code;
  final String message;

  const ApiException(this.statusCode, this.code, this.message);

  @override
  String toString() => 'ApiException($statusCode, $code): $message';
}

class ApiHealthStatus {
  final bool ok;
  final String service;
  final String version;
  final String environment;
  final String? firebaseProjectId;
  final bool ocrBackendConfigured;
  final DateTime? timestamp;

  const ApiHealthStatus({
    required this.ok,
    required this.service,
    required this.version,
    required this.environment,
    required this.firebaseProjectId,
    required this.ocrBackendConfigured,
    required this.timestamp,
  });

  factory ApiHealthStatus.fromJson(Map<String, dynamic> json) {
    final timestampRaw = json['timestamp'];
    return ApiHealthStatus(
      ok: json['ok'] as bool? ?? false,
      service: json['service'] as String? ?? '',
      version: json['version'] as String? ?? '',
      environment: json['environment'] as String? ?? '',
      firebaseProjectId: json['firebaseProjectId'] as String?,
      ocrBackendConfigured: json['ocrBackendConfigured'] as bool? ?? false,
      timestamp: timestampRaw is String
          ? DateTime.tryParse(timestampRaw)
          : null,
    );
  }
}

class ApiFirebasePublicConfig {
  final String projectId;
  final String authDomain;
  final String storageBucket;

  const ApiFirebasePublicConfig({
    required this.projectId,
    required this.authDomain,
    required this.storageBucket,
  });

  factory ApiFirebasePublicConfig.fromJson(Map<String, dynamic> json) {
    return ApiFirebasePublicConfig(
      projectId: json['projectId'] as String? ?? '',
      authDomain: json['authDomain'] as String? ?? '',
      storageBucket: json['storageBucket'] as String? ?? '',
    );
  }
}

class ApiFeatureFlags {
  final bool apiBudgetSummary;
  final bool apiOcrProxy;

  const ApiFeatureFlags({
    required this.apiBudgetSummary,
    required this.apiOcrProxy,
  });

  factory ApiFeatureFlags.fromJson(Map<String, dynamic> json) {
    return ApiFeatureFlags(
      apiBudgetSummary: json['apiBudgetSummary'] as bool? ?? false,
      apiOcrProxy: json['apiOcrProxy'] as bool? ?? false,
    );
  }
}

class ApiPublicConfig {
  final bool ok;
  final String appName;
  final String environment;
  final ApiFirebasePublicConfig firebase;
  final ApiFeatureFlags features;

  const ApiPublicConfig({
    required this.ok,
    required this.appName,
    required this.environment,
    required this.firebase,
    required this.features,
  });

  factory ApiPublicConfig.fromJson(Map<String, dynamic> json) {
    final firebaseRaw = json['firebase'];
    final featuresRaw = json['features'];
    return ApiPublicConfig(
      ok: json['ok'] as bool? ?? false,
      appName: json['appName'] as String? ?? '',
      environment: json['environment'] as String? ?? '',
      firebase: ApiFirebasePublicConfig.fromJson(
        firebaseRaw is Map<String, dynamic> ? firebaseRaw : const {},
      ),
      features: ApiFeatureFlags.fromJson(
        featuresRaw is Map<String, dynamic> ? featuresRaw : const {},
      ),
    );
  }
}

class ApiClientService {
  static const String defaultBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const Duration defaultTimeout = Duration(seconds: 15);

  final http.Client _client;
  final String _baseUrl;
  final Duration _timeout;
  final bool _isWeb;
  final Uri? webBaseUri;

  ApiClientService({
    http.Client? client,
    String? baseUrl,
    Duration? timeout,
    @visibleForTesting bool? isWeb,
    @visibleForTesting this.webBaseUri,
  }) : _client = client ?? http.Client(),
       _baseUrl = (baseUrl ?? defaultBaseUrl).trim(),
       _timeout = timeout ?? defaultTimeout,
       _isWeb = isWeb ?? kIsWeb;

  Uri resolveUri(String path) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    if (_baseUrl.isNotEmpty) {
      final trimmedBase = _baseUrl.replaceFirst(RegExp(r'/+$'), '');
      final parsed = Uri.tryParse('$trimmedBase$normalizedPath');
      if (parsed == null || !parsed.hasScheme || parsed.host.isEmpty) {
        throw ApiConfigException('API_BASE_URL không hợp lệ: "$_baseUrl".');
      }
      return parsed;
    }

    if (_isWeb) {
      final originUri = webBaseUri ?? Uri.base;
      return originUri.resolve(normalizedPath);
    }

    throw const ApiConfigException(
      'Chưa cấu hình API_BASE_URL cho nền tảng này.',
    );
  }

  Future<ApiHealthStatus> fetchHealth() async {
    final decoded = await _requestJson(
      (uri) => _client.get(uri, headers: const {'Accept': 'application/json'}),
      '/api/health',
    );
    return ApiHealthStatus.fromJson(decoded);
  }

  Future<ApiPublicConfig> fetchPublicConfig() async {
    final decoded = await _requestJson(
      (uri) => _client.get(uri, headers: const {'Accept': 'application/json'}),
      '/api/config',
    );
    return ApiPublicConfig.fromJson(decoded);
  }

  Future<MonthSummary> computeBudgetSummary({
    required List<BudgetModel> budgets,
    required Map<String, int> spentByCategoryId,
    required Map<String, String> categoryNames,
    required int year,
    required int month,
    int? totalBudgetOverride,
  }) async {
    final payload = <String, dynamic>{
      'year': year,
      'month': month,
      'totalBudgetOverride': ?totalBudgetOverride,
      'budgets': budgets
          .map(
            (b) => {
              'categoryId': b.categoryId,
              'name': b.name,
              'amount': b.amount,
              'month': b.month,
              'year': b.year,
              'isActive': b.isActive,
            },
          )
          .toList(),
      'spentByCategoryId': spentByCategoryId,
      'categoryNames': categoryNames,
    };

    final decoded = await _requestJson(
      (uri) => _client.post(
        uri,
        headers: const {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode(payload),
      ),
      '/api/budget-summary',
    );

    final summaryRaw = decoded['summary'];
    if (summaryRaw is! Map<String, dynamic>) {
      throw const ApiException(
        200,
        'INVALID_RESPONSE',
        'Phản hồi tổng kết ngân sách không hợp lệ.',
      );
    }

    final categoriesRaw = summaryRaw['categories'];
    final categories = <CategoryProgress>[];
    if (categoriesRaw is List) {
      for (final item in categoriesRaw) {
        if (item is Map<String, dynamic>) {
          categories.add(
            CategoryProgress(
              categoryId: item['categoryId'] as String? ?? '',
              name: item['name'] as String? ?? '',
              spent: (item['spent'] as num?)?.toInt() ?? 0,
              limit: (item['limit'] as num?)?.toInt() ?? 0,
              status: _parseBudgetStatus(item['status']),
            ),
          );
        }
      }
    }

    return MonthSummary(
      totalBudget: (summaryRaw['totalBudget'] as num?)?.toInt() ?? 0,
      totalSpent: (summaryRaw['totalSpent'] as num?)?.toInt() ?? 0,
      categories: categories,
      topCategoryName: summaryRaw['topCategoryName'] as String?,
      topCategorySpent: (summaryRaw['topCategorySpent'] as num?)?.toInt() ?? 0,
    );
  }

  Future<ReceiptScanResult> scanReceiptViaApi({
    required Uint8List imageBytes,
    required String mimeType,
    List<String> availableCategories = const [],
    String? idToken,
  }) async {
    if (imageBytes.isEmpty) {
      throw const ApiException(
        400,
        'INVALID_INPUT',
        'Ảnh hóa đơn trống hoặc không hợp lệ.',
      );
    }

    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (idToken != null && idToken.trim().isNotEmpty)
        'Authorization': 'Bearer ${idToken.trim()}',
    };

    final payload = <String, dynamic>{
      'imageBase64': base64Encode(imageBytes),
      'mimeType': mimeType,
      'availableCategories': availableCategories,
    };

    final decoded = await _requestJson(
      (uri) =>
          _client.post(uri, headers: headers, body: jsonEncode(payload)),
      '/api/ocr-receipt',
    );

    final resultRaw = decoded['result'];
    if (resultRaw is! Map<String, dynamic>) {
      throw const ApiException(
        200,
        'INVALID_RESPONSE',
        'Phản hồi OCR không đúng định dạng.',
      );
    }

    return ReceiptOcrService.parseResultMap(resultRaw);
  }

  void close() {
    _client.close();
  }

  Future<Map<String, dynamic>> _requestJson(
    Future<http.Response> Function(Uri uri) send,
    String path,
  ) async {
    final uri = resolveUri(path);
    final http.Response response;
    try {
      response = await send(uri).timeout(_timeout);
    } on TimeoutException {
      throw const ApiException(
        504,
        'TIMEOUT',
        'Yêu cầu tới máy chủ quá thời gian chờ.',
      );
    } catch (e) {
      throw ApiException(0, 'NETWORK_ERROR', 'Không thể kết nối máy chủ: $e');
    }

    Map<String, dynamic>? decoded;
    if (response.body.trim().isNotEmpty) {
      try {
        final raw = jsonDecode(response.body);
        if (raw is Map<String, dynamic>) {
          decoded = raw;
        }
      } catch (_) {
        decoded = null;
      }
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final code =
          decoded?['error'] as String? ?? 'HTTP_${response.statusCode}';
      final message =
          decoded?['message'] as String? ??
          'Máy chủ trả về lỗi HTTP ${response.statusCode}.';
      throw ApiException(response.statusCode, code, message);
    }

    if (decoded == null) {
      throw ApiException(
        response.statusCode,
        'INVALID_RESPONSE',
        'Phản hồi từ máy chủ không đúng định dạng JSON.',
      );
    }

    if (decoded['ok'] == false) {
      final code = decoded['error'] as String? ?? 'API_ERROR';
      final message = decoded['message'] as String? ?? 'Yêu cầu thất bại.';
      throw ApiException(response.statusCode, code, message);
    }

    return decoded;
  }

  static BudgetStatus _parseBudgetStatus(dynamic value) {
    switch (value) {
      case 'exceeded':
        return BudgetStatus.exceeded;
      case 'nearLimit':
        return BudgetStatus.nearLimit;
      default:
        return BudgetStatus.normal;
    }
  }
}
