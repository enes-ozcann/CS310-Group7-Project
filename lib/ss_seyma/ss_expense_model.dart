import 'package:flutter/material.dart';
import '../ab_alara/ab_theme.dart';

enum ExpenseCategory {
  transport,
  accommodation,
  food,
  activities,
  other,
}

extension ExpenseCategoryUi on ExpenseCategory {
  String get label {
    switch (this) {
      case ExpenseCategory.transport:
        return 'Transport';
      case ExpenseCategory.accommodation:
        return 'Stay';
      case ExpenseCategory.food:
        return 'Food & Dining';
      case ExpenseCategory.activities:
        return 'Activities';
      case ExpenseCategory.other:
        return 'Other';
    }
  }

  IconData get icon {
    switch (this) {
      case ExpenseCategory.transport:
        return Icons.directions_transit_rounded;
      case ExpenseCategory.accommodation:
        return Icons.hotel_rounded;
      case ExpenseCategory.food:
        return Icons.restaurant_rounded;
      case ExpenseCategory.activities:
        return Icons.confirmation_number_rounded;
      case ExpenseCategory.other:
        return Icons.more_horiz_rounded;
    }
  }

  Color get color {
    switch (this) {
      case ExpenseCategory.transport:
        return const Color(0xFF2563EB);
      case ExpenseCategory.accommodation:
        return const Color(0xFF7C3AED);
      case ExpenseCategory.food:
        return const Color(0xFFEA580C);
      case ExpenseCategory.activities:
        return AppColors.teal;
      case ExpenseCategory.other:
        return AppColors.muted;
    }
  }
}

class Expense {
  final String id;
  final String title;
  final double amount;
  final ExpenseCategory category;
  final String date;
  final String? notes;
  final String? createdBy;
  final DateTime? createdAt;

  const Expense({
    required this.id,
    required this.title,
    required this.amount,
    required this.category,
    required this.date,
    this.notes,
    this.createdBy,
    this.createdAt,
  });

  Expense copyWith({
    String? id,
    String? title,
    double? amount,
    ExpenseCategory? category,
    String? date,
    String? notes,
    String? createdBy,
    DateTime? createdAt,
  }) {
    return Expense(
      id: id ?? this.id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      category: category ?? this.category,
      date: date ?? this.date,
      notes: notes ?? this.notes,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  /// Safe deserialization from Firestore Map or JSON.
  factory Expense.fromMap(Map<String, dynamic> map, {String? id}) {
    final rawTitle = (map['title'] as String?)?.trim() ?? '';
    return Expense(
      id: (id != null && id.isNotEmpty) ? id : (map['id']?.toString() ?? ''),
      title: rawTitle.isNotEmpty ? rawTitle : 'Untitled Expense',
      amount: _parseDouble(map['amount']),
      category: _parseCategory(map['category']),
      date: map['date']?.toString() ?? '',
      notes: map['notes'] as String?,
      createdBy: map['createdBy'] as String?,
      createdAt: _parseDateTime(map['createdAt']),
    );
  }

  factory Expense.fromJson(Map<String, dynamic> json) => Expense.fromMap(json);

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'amount': amount,
      'category': category.name,
      'date': date,
      'notes': notes,
      if (createdBy != null) 'createdBy': createdBy,
      if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
    };
  }

  Map<String, dynamic> toJson() => toMap();

  static double _parseDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0.0;
  }

  static ExpenseCategory _parseCategory(dynamic value) {
    if (value is ExpenseCategory) return value;
    final raw = value?.toString().toLowerCase().trim() ?? '';
    for (final cat in ExpenseCategory.values) {
      if (cat.name.toLowerCase() == raw) return cat;
    }
    return ExpenseCategory.other;
  }

  static DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    try {
      return (value as dynamic).toDate() as DateTime?;
    } catch (_) {
      return null;
    }
  }

  String get categoryName => category.label;
  IconData get categoryIcon => category.icon;
  Color get categoryColor => category.color;
}
