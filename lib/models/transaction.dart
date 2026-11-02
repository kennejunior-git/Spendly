import 'package:flutter/material.dart';

class Category {
  final String name;
  final IconData icon;
  final Color color;
  const Category(this.name, this.icon, this.color);
}

class Categories {
  // Expense categories
  static const food =
  Category('Food', Icons.restaurant_rounded, Color(0xFFF2994A));
  static const transport =
  Category('Transport', Icons.directions_bus_rounded, Color(0xFF2D9CDB));
  static const shopping =
  Category('Shopping', Icons.shopping_bag_rounded, Color(0xFFBB6BD9));
  static const bills =
  Category('Bills', Icons.receipt_long_rounded, Color(0xFFEB5757));
  static const health =
  Category('Health', Icons.favorite_rounded, Color(0xFFE5508F));
  static const fun =
  Category('Fun', Icons.sports_esports_rounded, Color(0xFF6C63FF));
  static const education =
  Category('Education', Icons.school_rounded, Color(0xFF00B8D9));
  static const other =
  Category('Other', Icons.more_horiz_rounded, Color(0xFF8A9A94));

  // Income categories
  static const salary =
  Category('Salary', Icons.payments_rounded, Color(0xFF12A072));
  static const freelance =
  Category('Freelance', Icons.laptop_mac_rounded, Color(0xFF0FA3B1));
  static const gift =
  Category('Gift', Icons.card_giftcard_rounded, Color(0xFFE0A800));
  static const investment =
  Category('Investment', Icons.trending_up_rounded, Color(0xFF2F80ED));

  static const expense = [
    food,
    transport,
    shopping,
    bills,
    health,
    fun,
    education,
    other,
  ];
  static const income = [salary, freelance, gift, investment];

  /// Finds a category from the key the API stores (e.g. 'food').
  static Category byKey(String key) {
    for (final c in [...expense, ...income]) {
      if (c.name.toLowerCase() == key.toLowerCase()) return c;
    }
    return other;
  }
}

class Transaction {
  final String id;
  final String title;
  final double amount; // always positive
  final bool isExpense;
  final Category category;
  final DateTime date;

  const Transaction({
    required this.id,
    required this.title,
    required this.amount,
    required this.isExpense,
    required this.category,
    required this.date,
  });

  factory Transaction.fromJson(Map<String, dynamic> json) => Transaction(
    id: json['id'].toString(),
    title: json['title'] as String,
    amount: (json['amount'] as num).toDouble(),
    isExpense: json['is_expense'] as bool,
    category: Categories.byKey(json['category'] as String),
    date: DateTime.parse(json['date'] as String).toLocal(),
  );

  Map<String, dynamic> toJson() => {
    'title': title,
    'amount': amount,
    'is_expense': isExpense,
    'category': category.name.toLowerCase(),
    'date': date.toUtc().toIso8601String(),
  };
}