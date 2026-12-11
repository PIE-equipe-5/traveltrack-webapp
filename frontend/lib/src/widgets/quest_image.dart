import 'package:flutter/material.dart';

class QuestImage extends StatelessWidget {
  static const defaultImageUrl = 'https://picsum.photos/seed/eiffel/400/300';

  const QuestImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
  });

  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    Widget placeholder() => Container(
      width: width,
      height: height,
      color: Colors.grey.shade200,
      child: const Center(
        child: Icon(Icons.image_not_supported_outlined, color: Colors.black45),
      ),
    );

    return Image.network(
      imageUrl.trim().isEmpty ? defaultImageUrl : imageUrl,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (context, error, stackTrace) {
        debugPrint('Impossible de charger l’image de quête : $error');
        return placeholder();
      },
    );
  }
}
