/// Type of creation
enum CreationType {
  lineart,
  colorByNumber,
}

/// Model for a saved creation
class CreationModel {
  final int? id;
  final String originalPath;
  final String convertedPath;
  final String style;
  final CreationType type;
  final DateTime createdAt;
  final String? coloringData; // JSON for coloring progress
  final String? coloredPath; // Path to colored version

  const CreationModel({
    this.id,
    required this.originalPath,
    required this.convertedPath,
    required this.style,
    required this.type,
    required this.createdAt,
    this.coloringData,
    this.coloredPath,
  });

  factory CreationModel.fromJson(Map<String, dynamic> json) {
    return CreationModel(
      id: json['id'] as int?,
      originalPath: json['original_path'] as String,
      convertedPath: json['converted_path'] as String,
      style: json['style'] as String,
      type: CreationType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => CreationType.lineart,
      ),
      createdAt: DateTime.parse(json['created_at'] as String),
      coloringData: json['coloring_data'] as String?,
      coloredPath: json['colored_path'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'original_path': originalPath,
      'converted_path': convertedPath,
      'style': style,
      'type': type.name,
      'created_at': createdAt.toIso8601String(),
      'coloring_data': coloringData,
      'colored_path': coloredPath,
    };
  }

  CreationModel copyWith({
    int? id,
    String? originalPath,
    String? convertedPath,
    String? style,
    CreationType? type,
    DateTime? createdAt,
    String? coloringData,
    String? coloredPath,
  }) {
    return CreationModel(
      id: id ?? this.id,
      originalPath: originalPath ?? this.originalPath,
      convertedPath: convertedPath ?? this.convertedPath,
      style: style ?? this.style,
      type: type ?? this.type,
      createdAt: createdAt ?? this.createdAt,
      coloringData: coloringData ?? this.coloringData,
      coloredPath: coloredPath ?? this.coloredPath,
    );
  }
}
