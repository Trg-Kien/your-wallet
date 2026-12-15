import 'package:chi_tieu/services/receipt_ocr_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ReceiptOcrService.parseResponse', () {
    test('parses valid JSON response correctly', () {
      const json = '''
      {
        "amount": 125000,
        "title": "Highlands Coffee",
        "date": "2026-12-01",
        "categoryName": "Ăn uống",
        "note": "Phin sữa đá, bánh mì"
      }
      ''';

      final result = ReceiptOcrService.parseResponse(json);

      expect(result.amount, 125000);
      expect(result.title, 'Highlands Coffee');
      expect(result.date, DateTime(2026, 12, 1));
      expect(result.categoryName, 'Ăn uống');
      expect(result.note, 'Phin sữa đá, bánh mì');
      expect(result.hasUsefulData, isTrue);
    });

    test('parses markdown-fenced JSON and formatted amount strings', () {
      const fenced = '''
```json
{
  "amount": "55.000 đ",
  "title": "Circle K",
  "date": "2026-11-30",
  "categoryName": null,
  "note": "null"
}
```
''';

      final result = ReceiptOcrService.parseResponse(fenced);

      expect(result.amount, 55000);
      expect(result.title, 'Circle K');
      expect(result.date, DateTime(2026, 11, 30));
      expect(result.categoryName, isNull);
      expect(result.note, isNull);
      expect(result.hasUsefulData, isTrue);
    });

    test('ignores invalid/out-of-range dates and zero amounts', () {
      const json = '''
      {
        "amount": 0,
        "title": "Siêu thị",
        "date": "1990-01-01"
      }
      ''';

      final result = ReceiptOcrService.parseResponse(json);

      expect(result.amount, isNull);
      expect(result.title, 'Siêu thị');
      expect(result.date, isNull);
      expect(result.hasUsefulData, isTrue);
    });

    test('throws ReceiptOcrException on invalid JSON', () {
      expect(
        () => ReceiptOcrService.parseResponse('not json'),
        throwsA(isA<ReceiptOcrException>()),
      );
    });
  });
}
