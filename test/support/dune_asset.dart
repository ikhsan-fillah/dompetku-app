import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Cari gambar bawaan app yang berkasnya berakhiran [name], dengan atau tanpa
/// ResizeImage di luarnya (DuneImage mendekode selebar slot).
Finder findDuneAsset(String name) => find.byWidgetPredicate((w) {
  if (w is! Image) return false;
  ImageProvider provider = w.image;
  if (provider is ResizeImage) provider = provider.imageProvider;
  return provider is AssetImage && provider.assetName.endsWith('/$name.webp');
});
