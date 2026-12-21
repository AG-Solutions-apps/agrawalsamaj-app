/// Shared helper to resolve base and fallback image URLs returned by the CRM API.
class ImageUrlSet {
  final String? baseUrl;
  final String? noImageUrl;

  const ImageUrlSet({this.baseUrl, this.noImageUrl});

  factory ImageUrlSet.fromApiList(
    dynamic rawList, {
    required String targetKey,
  }) {
    if (rawList is! List) return const ImageUrlSet();

    String? resolvedBase;
    String? resolvedNoImage;

    for (final item in rawList) {
      if (item is! Map) continue;
      final label = item['image_for']?.toString().trim().toLowerCase() ?? '';
      final url = item['image_url']?.toString().trim();
      if (url == null || url.isEmpty) continue;

      if (label == 'no image') {
        resolvedNoImage = url;
      } else if (label == targetKey.toLowerCase()) {
        resolvedBase = url;
      }
    }

    return ImageUrlSet(baseUrl: resolvedBase, noImageUrl: resolvedNoImage);
  }

  /// Resolves a relative image filename against [baseUrl], falling back to [noImageUrl].
  String? resolve(String? imageName) {
    final trimmed = imageName?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return noImageUrl;
    }
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    if (baseUrl == null || baseUrl!.isEmpty) {
      return noImageUrl;
    }
    final normalizedBase = baseUrl!.endsWith('/') ? baseUrl! : '${baseUrl!}/';
    final normalizedFile = trimmed.startsWith('/') ? trimmed.substring(1) : trimmed;
    return '$normalizedBase$normalizedFile';
  }
}
