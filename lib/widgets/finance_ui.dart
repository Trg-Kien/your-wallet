import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

Color appSecondaryTextColor(BuildContext context) {
  return Theme.of(context).brightness == Brightness.dark
      ? Colors.white
      : AppColors.textSecondary;
}

String formatVnd(int amount) {
  final negative = amount < 0;
  final digits = amount.abs().toString();
  final formatted = digits.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (match) => '.',
  );
  return '${negative ? '-' : ''}$formatted đ';
}

bool _isOtherCategoryName(String name) {
  final normalized = name.trim().toLowerCase();
  return normalized == 'khác' || normalized == 'other';
}

DateTime? _parseFinanceDate(dynamic value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  return null;
}

int _parseFinanceInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString().trim() ?? '') ?? 0;
}

Map<String, String> buildBudgetCategoryNames(
  Iterable<Map<String, dynamic>> budgets,
) {
  final result = <String, String>{};
  for (final data in budgets) {
    final categoryId = data['categoryId']?.toString().trim() ?? '';
    final year = _parseFinanceInt(data['year']);
    final month = _parseFinanceInt(data['month']);
    final name = data['name']?.toString().trim() ?? '';
    if (categoryId.isEmpty || year <= 0 || month <= 0 || name.isEmpty) {
      continue;
    }
    if (_isOtherCategoryName(name)) continue;
    result['${categoryId}_${year}_$month'] = name;
  }
  return result;
}

String resolveTransactionCategoryName(
  Map<String, dynamic> data,
  Map<String, String> budgetNames, {
  String fallback = 'Khác',
}) {
  final rawName = data['categoryName']?.toString().trim() ?? '';
  if (rawName.isEmpty || _isOtherCategoryName(rawName)) {
    final categoryId = data['categoryId']?.toString().trim() ?? '';
    final date = _parseFinanceDate(data['date']);
    if (categoryId.isNotEmpty && date != null) {
      final customName = budgetNames['${categoryId}_${date.year}_${date.month}'];
      if (customName != null && customName.isNotEmpty) {
        return customName;
      }
    }
  }
  return rawName.isEmpty ? fallback : rawName;
}

class FinanceCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const FinanceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.dividerColor),
      ),
      child: child,
    );
  }
}

class FinanceTitle extends StatelessWidget {
  final String title;

  const FinanceTitle(this.title, {super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w800,
        color: Theme.of(context).colorScheme.onSurface,
      ),
    );
  }
}

void showDemoNotice(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text('Đây là giao diện demo. Chưa lưu vào Firebase.'),
    ),
  );
}
