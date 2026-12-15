import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:chi_tieu/models/budget_model.dart';
import 'package:chi_tieu/services/api_client_service.dart';
import 'package:chi_tieu/services/month_summary_logic.dart';
import 'package:chi_tieu/services/receipt_ocr_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('ApiClientService.resolveUri', () {
    test('throws ApiConfigException on non-web when baseUrl is empty', () {
      final service = ApiClientService(
        client: MockClient((_) async => http.Response('{}', 200)),
        baseUrl: '',
        isWeb: false,
      );

      expect(
        () => service.resolveUri('/api/health'),
        throwsA(isA<ApiConfigException>()),
      );
    });

    test('throws ApiConfigException on invalid baseUrl', () {
      final service = ApiClientService(
        client: MockClient((_) async => http.Response('{}', 200)),
        baseUrl: 'not-a-valid-url',
        isWeb: false,
      );

      expect(
        () => service.resolveUri('/api/health'),
        throwsA(isA<ApiConfigException>()),
      );
    });

    test('resolves relative /api/* against webBaseUri on web', () {
      final service = ApiClientService(
        client: MockClient((_) async => http.Response('{}', 200)),
        baseUrl: '',
        isWeb: true,
        webBaseUri: Uri.parse('https://your-wallet.vercel.app/login'),
      );

      expect(
        service.resolveUri('/api/health').toString(),
        'https://your-wallet.vercel.app/api/health',
      );
    });

    test('trims trailing slash on explicit baseUrl', () {
      final service = ApiClientService(
        client: MockClient((_) async => http.Response('{}', 200)),
        baseUrl: 'https://api.example.com///',
        isWeb: false,
      );

      expect(
        service.resolveUri('api/config').toString(),
        'https://api.example.com/api/config',
      );
    });
  });

  group('ApiClientService endpoints', () {
    test('fetchHealth parses health payload cleanly', () async {
      final client = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/health');
        return http.Response(
          jsonEncode({
            'ok': true,
            'service': 'your-wallet-api',
            'version': '1.0.0',
            'environment': 'production',
            'firebaseProjectId': 'wallet-prod',
            'ocrBackendConfigured': true,
            'timestamp': '2026-12-15T09:00:00.000Z',
          }),
          200,
        );
      });

      final service = ApiClientService(
        client: client,
        baseUrl: 'https://wallet.example.com',
        isWeb: false,
      );

      final health = await service.fetchHealth();
      expect(health.ok, isTrue);
      expect(health.service, 'your-wallet-api');
      expect(health.version, '1.0.0');
      expect(health.environment, 'production');
      expect(health.firebaseProjectId, 'wallet-prod');
      expect(health.ocrBackendConfigured, isTrue);
      expect(health.timestamp, DateTime.utc(2026, 12, 15, 9, 0, 0));
    });

    test('fetchPublicConfig parses firebase and feature flags', () async {
      final client = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/config');
        return http.Response(
          jsonEncode({
            'ok': true,
            'appName': 'Your Wallet',
            'environment': 'preview',
            'firebase': {
              'projectId': 'wallet-preview',
              'authDomain': 'wallet-preview.firebaseapp.com',
              'storageBucket': 'wallet-preview.firebasestorage.app',
            },
            'features': {
              'apiBudgetSummary': true,
              'apiOcrProxy': false,
            },
          }),
          200,
        );
      });

      final service = ApiClientService(
        client: client,
        baseUrl: 'https://wallet.example.com',
        isWeb: false,
      );

      final config = await service.fetchPublicConfig();
      expect(config.ok, isTrue);
      expect(config.appName, 'Your Wallet');
      expect(config.environment, 'preview');
      expect(config.firebase.projectId, 'wallet-preview');
      expect(config.firebase.authDomain, 'wallet-preview.firebaseapp.com');
      expect(
        config.firebase.storageBucket,
        'wallet-preview.firebasestorage.app',
      );
      expect(config.features.apiBudgetSummary, isTrue);
      expect(config.features.apiOcrProxy, isFalse);
    });

    test('computeBudgetSummary posts payload and parses MonthSummary', () async {
      final client = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/budget-summary');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['year'], 2026);
        expect(body['month'], 12);
        expect(body['totalBudgetOverride'], 5000000);
        expect((body['budgets'] as List).length, 1);
        expect(body['spentByCategoryId'], {'food': 1800000, 'shop': 2200000});

        return http.Response(
          jsonEncode({
            'ok': true,
            'summary': {
              'year': 2026,
              'month': 12,
              'totalBudget': 5000000,
              'totalSpent': 4000000,
              'difference': 1000000,
              'isOverBudget': false,
              'topCategoryName': 'Mua sắm',
              'topCategorySpent': 2200000,
              'categories': [
                {
                  'categoryId': 'food',
                  'name': 'Ăn',
                  'spent': 1800000,
                  'limit': 2000000,
                  'ratio': 0.9,
                  'status': 'nearLimit',
                },
                {
                  'categoryId': 'shop',
                  'name': 'Mua sắm',
                  'spent': 2200000,
                  'limit': 2000000,
                  'ratio': 1.0,
                  'status': 'exceeded',
                },
              ],
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = ApiClientService(
        client: client,
        baseUrl: 'https://wallet.example.com',
        isWeb: false,
      );

      final summary = await service.computeBudgetSummary(
        budgets: [
          BudgetModel(
            id: 'b1',
            userId: 'u1',
            categoryId: 'food',
            name: 'Ăn',
            amount: 2000000,
            month: 12,
            year: 2026,
            createdAt: DateTime.utc(2026, 12, 1),
          ),
        ],
        spentByCategoryId: {'food': 1800000, 'shop': 2200000},
        categoryNames: {'food': 'Ăn', 'shop': 'Mua sắm'},
        year: 2026,
        month: 12,
        totalBudgetOverride: 5000000,
      );

      expect(summary.totalBudget, 5000000);
      expect(summary.totalSpent, 4000000);
      expect(summary.difference, 1000000);
      expect(summary.isOverBudget, isFalse);
      expect(summary.topCategoryName, 'Mua sắm');
      expect(summary.topCategorySpent, 2200000);
      expect(summary.categories.length, 2);
      expect(summary.categories[0].status, BudgetStatus.nearLimit);
      expect(summary.categories[1].status, BudgetStatus.exceeded);
    });

    test('scanReceiptViaApi sends Bearer token and parses ReceiptScanResult', () async {
      final bytes = Uint8List.fromList([1, 2, 3, 4]);
      final client = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/ocr-receipt');
        expect(request.headers['Authorization'], 'Bearer test-jwt-token');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['imageBase64'], base64Encode(bytes));
        expect(body['mimeType'], 'image/jpeg');
        expect(body['availableCategories'], ['Ăn', 'Di chuyển']);

        return http.Response(
          jsonEncode({
            'ok': true,
            'result': {
              'amount': 125000,
              'title': 'Cơm tấm',
              'date': '2026-12-15',
              'categoryName': 'Ăn',
              'note': 'Cơm sườn bì chả',
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = ApiClientService(
        client: client,
        baseUrl: 'https://wallet.example.com',
        isWeb: false,
      );

      final result = await service.scanReceiptViaApi(
        imageBytes: bytes,
        mimeType: 'image/jpeg',
        availableCategories: const ['Ăn', 'Di chuyển'],
        idToken: ' test-jwt-token ',
      );

      expect(result.amount, 125000);
      expect(result.title, 'Cơm tấm');
      expect(result.date, DateTime(2026, 12, 15));
      expect(result.categoryName, 'Ăn');
      expect(result.note, 'Cơm sườn bì chả');
    });

    test('throws ApiException on empty imageBytes, 4xx/5xx, malformed JSON, and timeout', () async {
      final emptyClient = ApiClientService(
        client: MockClient((_) async => http.Response('{}', 200)),
        baseUrl: 'https://wallet.example.com',
        isWeb: false,
      );

      await expectLater(
        () => emptyClient.scanReceiptViaApi(
          imageBytes: Uint8List(0),
          mimeType: 'image/jpeg',
        ),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 400),
        ),
      );

      final unauthorizedClient = ApiClientService(
        client: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'ok': false,
              'error': 'UNAUTHORIZED',
              'message': 'Invalid token',
            }),
            401,
          ),
        ),
        baseUrl: 'https://wallet.example.com',
        isWeb: false,
      );

      await expectLater(
        () => unauthorizedClient.fetchPublicConfig(),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 401)
              .having((e) => e.code, 'code', 'UNAUTHORIZED'),
        ),
      );

      final serverErrorClient = ApiClientService(
        client: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'ok': false,
              'error': 'OCR_NOT_CONFIGURED',
              'message': 'Missing keys',
            }),
            503,
          ),
        ),
        baseUrl: 'https://wallet.example.com',
        isWeb: false,
      );

      await expectLater(
        () => serverErrorClient.fetchHealth(),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 503)
              .having((e) => e.code, 'code', 'OCR_NOT_CONFIGURED'),
        ),
      );

      final malformedJsonClient = ApiClientService(
        client: MockClient((_) async => http.Response('not-json{', 200)),
        baseUrl: 'https://wallet.example.com',
        isWeb: false,
      );

      await expectLater(
        () => malformedJsonClient.fetchHealth(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.code,
            'code',
            'INVALID_RESPONSE',
          ),
        ),
      );

      final timeoutClient = ApiClientService(
        client: MockClient((_) => Completer<http.Response>().future),
        baseUrl: 'https://wallet.example.com',
        timeout: const Duration(milliseconds: 20),
        isWeb: false,
      );

      await expectLater(
        () => timeoutClient.fetchHealth(),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 504)
              .having((e) => e.code, 'code', 'TIMEOUT'),
        ),
      );
    });
  });

  group('ReceiptOcrService backend proxy mode', () {
    test('scans receipt via injected ApiClientService and idTokenProvider without FirebaseAuth', () async {
      final apiClient = ApiClientService(
        client: MockClient((request) async {
          expect(request.headers['Authorization'], 'Bearer mock-id-token');
          return http.Response(
            jsonEncode({
              'ok': true,
              'result': {
                'amount': 85000,
                'title': 'Phở Bò',
                'date': '2026-12-15',
                'categoryName': 'Ăn',
                'note': 'Bát đặc biệt',
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
        baseUrl: 'https://wallet.example.com',
        isWeb: false,
      );

      final ocrService = ReceiptOcrService(
        apiClient: apiClient,
        preferBackendProxy: true,
        idTokenProvider: () async => 'mock-id-token',
      );

      final result = await ocrService.scanReceipt(
        imageBytes: Uint8List.fromList([10, 20, 30]),
        mimeType: 'image/png',
        availableCategories: const ['Ăn', 'Khác'],
      );

      expect(result.amount, 85000);
      expect(result.title, 'Phở Bò');
      expect(result.categoryName, 'Ăn');
    });

    test('throws ReceiptOcrException when idTokenProvider returns null/empty', () async {
      final apiClient = ApiClientService(
        client: MockClient((_) async => http.Response('{}', 200)),
        baseUrl: 'https://wallet.example.com',
        isWeb: false,
      );

      final ocrService = ReceiptOcrService(
        apiClient: apiClient,
        preferBackendProxy: true,
        idTokenProvider: () async => '   ',
      );

      await expectLater(
        () => ocrService.scanReceipt(
          imageBytes: Uint8List.fromList([1, 2]),
          mimeType: 'image/jpeg',
        ),
        throwsA(isA<ReceiptOcrException>()),
      );
    });

    test('converts ApiException and non-useful backend OCR output into ReceiptOcrException', () async {
      final failingApiClient = ApiClientService(
        client: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'ok': false,
              'error': 'UPSTREAM_ERROR',
              'message': 'Upstream failed',
            }),
            502,
          ),
        ),
        baseUrl: 'https://wallet.example.com',
        isWeb: false,
      );

      final failingService = ReceiptOcrService(
        apiClient: failingApiClient,
        preferBackendProxy: true,
        idTokenProvider: () async => 'mock-id-token',
      );

      await expectLater(
        () => failingService.scanReceipt(
          imageBytes: Uint8List.fromList([1, 2]),
          mimeType: 'image/jpeg',
        ),
        throwsA(
          isA<ReceiptOcrException>().having(
            (e) => e.message,
            'message',
            'Upstream failed',
          ),
        ),
      );

      final emptyResultClient = ApiClientService(
        client: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'ok': true,
              'result': {'amount': null, 'title': null},
            }),
            200,
          ),
        ),
        baseUrl: 'https://wallet.example.com',
        isWeb: false,
      );

      final emptyResultService = ReceiptOcrService(
        apiClient: emptyResultClient,
        preferBackendProxy: true,
        idTokenProvider: () async => 'mock-id-token',
      );

      await expectLater(
        () => emptyResultService.scanReceipt(
          imageBytes: Uint8List.fromList([1, 2]),
          mimeType: 'image/jpeg',
        ),
        throwsA(isA<ReceiptOcrException>()),
      );
    });
  });
}
