import 'package:flutter/material.dart';

/// A single tool entry.
class ToolModel {
  final String id;
  final String name;
  final String category;
  final IconData icon;
  final Color color;
  final String description;
  final String route;

  const ToolModel({
    required this.id,
    required this.name,
    required this.category,
    required this.icon,
    required this.color,
    required this.description,
    required this.route,
  });
}

/// A tool category shown on the Tools screen.
class CategoryModel {
  final String id;
  final String name;
  final IconData icon;
  final Color color;
  final List<Color> gradient;
  final int count;
  final String route;

  const CategoryModel({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    required this.gradient,
    required this.count,
    required this.route,
  });
}
