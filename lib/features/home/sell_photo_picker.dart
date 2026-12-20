import 'package:blaivo/features/home/sell_models.dart';
import 'package:image_picker/image_picker.dart';

// Sélection LOCALE des photos sur le téléphone.
// Rien ici n'envoie quoi que ce soit : l'envoi futur passera par
// PhotoStorageService (sell_services.dart), qui reste « non connecté ».

/// Réglages de préparation des photos choisies (modifiables plus tard).
class PhotoPrepSettings {
  const PhotoPrepSettings._();
  static const double maxSide = 1920;
  static const int jpegQuality = 85;
}

class PhotoPickResult {
  const PhotoPickResult({required this.photos, required this.ignored});

  /// Photos retenues (jamais plus que le nombre demandé).
  final List<DraftPhoto> photos;

  /// Nombre de photos choisies en trop et non retenues.
  final int ignored;
}

abstract class PhotoPickerService {
  Future<PhotoPickResult> pickPhotos({required int maxCount});
}

class DevicePhotoPickerService implements PhotoPickerService {
  const DevicePhotoPickerService();

  @override
  Future<PhotoPickResult> pickPhotos({required int maxCount}) async {
    final files = await ImagePicker().pickMultiImage(
      maxWidth: PhotoPrepSettings.maxSide,
      maxHeight: PhotoPrepSettings.maxSide,
      imageQuality: PhotoPrepSettings.jpegQuality,
      requestFullMetadata: false,
    );
    final kept = files.take(maxCount).toList();
    final photos = <DraftPhoto>[];
    for (final f in kept) {
      photos.add(DraftPhoto.local(f.path, bytes: await f.readAsBytes()));
    }
    return PhotoPickResult(photos: photos, ignored: files.length - kept.length);
  }
}
