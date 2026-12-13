import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

/// Web : sélecteur de fichier. Android : choix appareil photo / galerie.
Future<Uint8List?> pickImageBytes(BuildContext context) async {
  ImageSource src = ImageSource.gallery;
  if (!kIsWeb) {
    final chosen = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text('Appareil photo'),
            onTap: () => Navigator.pop(ctx, ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Galerie'),
            onTap: () => Navigator.pop(ctx, ImageSource.gallery),
          ),
        ]),
      ),
    );
    if (chosen == null) return null;
    src = chosen;
  }
  final x = await ImagePicker().pickImage(source: src, maxWidth: 1280, imageQuality: 80);
  if (x == null) return null;
  return x.readAsBytes();
}
