import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../services/moment_image_service.dart';

class MomentImage extends StatelessWidget {
  final String imagePath;
  final BoxFit fit;

  const MomentImage({
    super.key,
    required this.imagePath,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    Widget imageErrorBuilder(
      BuildContext context,
      Object exception,
      StackTrace? stack,
    ) {
      return const Center(
        child: Icon(Icons.broken_image_outlined, color: Colors.grey),
      );
    }

    if (MomentImageService.isDataUrl(imagePath)) {
      try {
        final bytes = UriData.fromUri(Uri.parse(imagePath)).contentAsBytes();
        return Image.memory(
          bytes,
          fit: fit,
          errorBuilder: imageErrorBuilder,
        );
      } catch (e, stack) {
        return imageErrorBuilder(context, e, stack);
      }
    }

    if (MomentImageService.isRemoteUrl(imagePath) ||
        MomentImageService.isBlobUrl(imagePath)) {
      return Image.network(
        imagePath,
        fit: fit,
        errorBuilder: imageErrorBuilder,
      );
    }

    if (kIsWeb) {
      return const Center(
        child: Icon(Icons.broken_image_outlined, color: Colors.grey),
      );
    }

    return Image.file(
      File(imagePath),
      fit: fit,
      errorBuilder: imageErrorBuilder,
    );
  }
}
