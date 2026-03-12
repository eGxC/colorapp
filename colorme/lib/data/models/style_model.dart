/// Style model for conversion styles
class StyleModel {
  final String id;
  final String name;
  final String description;
  final String? previewUrl;

  const StyleModel({
    required this.id,
    required this.name,
    required this.description,
    this.previewUrl,
  });

  factory StyleModel.fromJson(Map<String, dynamic> json) {
    return StyleModel(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String,
      previewUrl: json['preview_url'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'preview_url': previewUrl,
    };
  }

  /// Default styles (fallback if API unavailable)
  static const List<StyleModel> defaults = [
    StyleModel(
      id: 'simple',
      name: 'Simple',
      description: 'Clean, minimal lines perfect for young children',
    ),
    StyleModel(
      id: 'detailed',
      name: 'Detailed',
      description: 'Rich details for advanced colorists',
    ),
    StyleModel(
      id: 'pencil_sketch',
      name: 'Pencil Sketch',
      description: 'Soft pencil drawing effect',
    ),
    StyleModel(
      id: 'cartoon',
      name: 'Cartoon',
      description: 'Bold cartoon-style outlines',
    ),
    StyleModel(
      id: 'ink',
      name: 'Ink',
      description: 'Bold brush stroke effect',
    ),
    StyleModel(
      id: 'minimalist',
      name: 'Minimalist',
      description: 'Very sparse, essential lines only',
    ),
    StyleModel(
      id: 'pixel_art',
      name: 'Pixel Art',
      description: 'Retro pixelated style',
    ),
    StyleModel(
      id: 'crosshatch',
      name: 'Crosshatch',
      description: 'Traditional hatching pattern',
    ),
  ];
}
