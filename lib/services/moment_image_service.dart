import 'dart:convert';
import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

class MomentImageService {
  final FirebaseStorage _storage;

  MomentImageService({FirebaseStorage? storage})
    : _storage = storage ?? FirebaseStorage.instance;

  static bool isRemoteUrl(String value) {
    final uri = Uri.tryParse(value);
    return uri != null && (uri.scheme == 'https' || uri.scheme == 'http');
  }

  static bool isDataUrl(String value) {
    return value.startsWith('data:image/');
  }

  static bool isBlobUrl(String value) {
    final uri = Uri.tryParse(value);
    return uri != null && uri.scheme == 'blob';
  }

  static bool isWebDisplayableUrl(String value) {
    return isRemoteUrl(value) || isDataUrl(value) || isBlobUrl(value);
  }

  static bool isDisplayablePath(String? value) {
    if (value == null || value.isEmpty) return false;
    if (isWebDisplayableUrl(value)) return true;
    if (kIsWeb) return false;
    return File(value).existsSync();
  }

  static Future<String> persistPickedImage(XFile pickedFile) async {
    final rawExtension = path.extension(pickedFile.name).isNotEmpty
        ? path.extension(pickedFile.name)
        : path.extension(pickedFile.path);
    final extension = rawExtension.isNotEmpty
        ? rawExtension.toLowerCase()
        : '.jpg';

    if (kIsWeb) {
      final bytes = await pickedFile.readAsBytes();
      final mimeType = switch (extension) {
        '.png' => 'image/png',
        '.webp' => 'image/webp',
        _ => 'image/jpeg',
      };
      return 'data:$mimeType;base64,${base64Encode(bytes)}';
    }

    final appDir = await getApplicationDocumentsDirectory();
    final fileName = '${DateTime.now().microsecondsSinceEpoch}$extension';
    final savedImage = await File(
      pickedFile.path,
    ).copy(path.join(appDir.path, fileName));
    return savedImage.path;
  }

  Future<String> upload({
    required String userId,
    required String transactionId,
    required String localPath,
  }) async {
    if (isDataUrl(localPath)) {
      final uriData = UriData.fromUri(Uri.parse(localPath));
      final bytes = uriData.contentAsBytes();
      if (bytes.length > 10 * 1024 * 1024) {
        throw StateError('Ảnh không được vượt quá 10 MB.');
      }

      final contentType = uriData.mimeType;
      final extension = switch (contentType) {
        'image/jpeg' => '.jpg',
        'image/png' => '.png',
        'image/webp' => '.webp',
        _ => throw FormatException('Chỉ hỗ trợ ảnh JPG, PNG hoặc WebP.'),
      };

      final ref = _storage.ref().child(
        'users/$userId/transactions/$transactionId/'
        'moment_${DateTime.now().microsecondsSinceEpoch}$extension',
      );

      final snapshot = await ref.putData(
        bytes,
        SettableMetadata(contentType: contentType),
      );
      return snapshot.ref.getDownloadURL();
    }

    if (kIsWeb) {
      throw UnsupportedError('Không hỗ trợ tải tệp cục bộ trên trình duyệt.');
    }

    final file = File(localPath);
    if (!await file.exists()) {
      throw FileSystemException('Không tìm thấy ảnh đã chọn.', localPath);
    }
    if (await file.length() > 10 * 1024 * 1024) {
      throw StateError('Ảnh không được vượt quá 10 MB.');
    }

    final extension = path.extension(localPath).toLowerCase();
    final contentType = switch (extension) {
      '.jpg' || '.jpeg' => 'image/jpeg',
      '.png' => 'image/png',
      '.webp' => 'image/webp',
      _ => throw FormatException('Chỉ hỗ trợ ảnh JPG, PNG hoặc WebP.'),
    };

    final ref = _storage.ref().child(
      'users/$userId/transactions/$transactionId/'
      'moment_${DateTime.now().microsecondsSinceEpoch}$extension',
    );

    final snapshot = await ref.putFile(
      file,
      SettableMetadata(contentType: contentType),
    );
    return snapshot.ref.getDownloadURL();
  }

  Future<void> deleteRemote(String? imageUrl) async {
    if (imageUrl == null || !isRemoteUrl(imageUrl)) return;
    await _storage.refFromURL(imageUrl).delete();
  }

  Future<void> deleteImage(String? imagePath) async {
    if (imagePath == null) return;
    if (isRemoteUrl(imagePath)) {
      await deleteRemote(imagePath);
    } else {
      await deleteLocal(imagePath);
    }
  }

  Future<void> deleteLocal(String imagePath) async {
    if (kIsWeb || isWebDisplayableUrl(imagePath)) return;

    final appDirectory = await getApplicationDocumentsDirectory();
    final root = path.normalize(path.absolute(appDirectory.path));
    final target = path.normalize(path.absolute(imagePath));
    if (!path.isWithin(root, target)) return;

    final file = File(target);
    if (await file.exists()) await file.delete();
  }

  Future<void> deleteIfReplaced({
    required String? oldImageUrl,
    required String? newImageUrl,
  }) async {
    if (oldImageUrl == null) return;
    if (!isRemoteUrl(oldImageUrl)) {
      if (oldImageUrl != newImageUrl) await deleteLocal(oldImageUrl);
      return;
    }

    final oldRef = _storage.refFromURL(oldImageUrl);
    if (newImageUrl != null && isRemoteUrl(newImageUrl)) {
      final newRef = _storage.refFromURL(newImageUrl);
      if (oldRef.fullPath == newRef.fullPath) return;
    }

    await oldRef.delete();
  }
}
