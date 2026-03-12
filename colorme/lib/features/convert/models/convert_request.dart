import '../providers/convert_provider.dart';

/// Navigation payload for opening the convert screen.
class ConvertRequest {
  final String? imagePath;
  final ConvertMode mode;

  const ConvertRequest({
    this.imagePath,
    this.mode = ConvertMode.lineart,
  });
}
