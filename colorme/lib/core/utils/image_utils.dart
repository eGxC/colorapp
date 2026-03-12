import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'package:uuid/uuid.dart';

/// Utility functions for image handling
class ImageUtils {
  ImageUtils._();

  static const _uuid = Uuid();

  /// Convert base64 string to bytes
  static Uint8List base64ToBytes(String base64String) {
    return base64Decode(base64String);
  }

  /// Convert bytes to base64 string
  static String bytesToBase64(Uint8List bytes) {
    return base64Encode(bytes);
  }

  /// Save bytes to a file in app documents directory
  static Future<String> saveImageToFile(
    Uint8List bytes, {
    String? filename,
    String folder = 'creations',
  }) async {
    final directory = await getApplicationDocumentsDirectory();
    final folderPath = path.join(directory.path, folder);

    // Create folder if it doesn't exist
    final folderDir = Directory(folderPath);
    if (!await folderDir.exists()) {
      await folderDir.create(recursive: true);
    }

    // Generate filename if not provided
    final name = filename ?? '${_uuid.v4()}.png';
    final filePath = path.join(folderPath, name);

    // Write file
    final file = File(filePath);
    await file.writeAsBytes(bytes);

    return filePath;
  }

  /// Load image bytes from file
  static Future<Uint8List> loadImageFromFile(String filePath) async {
    final file = File(filePath);
    return await file.readAsBytes();
  }

  /// Delete image file
  static Future<bool> deleteImageFile(String filePath) async {
    try {
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  /// Get file size in bytes
  static Future<int> getFileSize(String filePath) async {
    final file = File(filePath);
    if (await file.exists()) {
      return await file.length();
    }
    return 0;
  }

  /// Format file size for display
  static String formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  /// Get image dimensions from file
  static Future<(int width, int height)?> getImageDimensions(String filePath) async {
    try {
      final bytes = await loadImageFromFile(filePath);
      // Basic PNG header parsing for dimensions
      if (bytes.length > 24 && bytes[0] == 0x89 && bytes[1] == 0x50) {
        // PNG format
        final width = (bytes[16] << 24) | (bytes[17] << 16) | (bytes[18] << 8) | bytes[19];
        final height = (bytes[20] << 24) | (bytes[21] << 16) | (bytes[22] << 8) | bytes[23];
        return (width, height);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  /// Generate unique filename
  static String generateFilename({String prefix = 'colorme', String extension = 'png'}) {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    return '${prefix}_$timestamp.$extension';
  }
}
