import 'package:flutter/material.dart';

/// Model for a color region in color-by-number
class ColorRegionModel {
  final int number;
  final String colorHex;
  final String colorName;
  final int pixelCount;

  const ColorRegionModel({
    required this.number,
    required this.colorHex,
    required this.colorName,
    required this.pixelCount,
  });

  factory ColorRegionModel.fromJson(Map<String, dynamic> json) {
    return ColorRegionModel(
      number: json['number'] as int,
      colorHex: json['color_hex'] as String,
      colorName: json['color_name'] as String,
      pixelCount: json['pixel_count'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'number': number,
      'color_hex': colorHex,
      'color_name': colorName,
      'pixel_count': pixelCount,
    };
  }

  /// Get Color object from hex string
  Color get color {
    final hex = colorHex.replaceFirst('#', '');
    return Color(int.parse('FF$hex', radix: 16));
  }
}
