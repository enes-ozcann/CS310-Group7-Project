import 'package:flutter/material.dart';

import 'services/eo_image_service.dart';

class CityPhotoView extends StatefulWidget {
  const CityPhotoView({
    super.key,
    required this.city,
    required this.country,
    required this.fallback,
    this.latitude,
    this.longitude,
  });

  final String city;
  final String country;
  final double? latitude;
  final double? longitude;
  final Widget fallback;

  @override
  State<CityPhotoView> createState() => _CityPhotoViewState();
}

class _CityPhotoViewState extends State<CityPhotoView> {
  late Future<CityPhoto?> _photo;

  void _load() {
    _photo = CityImageService.shared.findPhoto(
      widget.city,
      widget.country,
      latitude: widget.latitude,
      longitude: widget.longitude,
    );
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant CityPhotoView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.city != widget.city ||
        oldWidget.country != widget.country ||
        oldWidget.latitude != widget.latitude ||
        oldWidget.longitude != widget.longitude) {
      _load();
    }
  }

  void _showCredit(CityPhoto photo) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Photo credit'),
        content: SingleChildScrollView(
          child: SelectableText(
            '${photo.artist}\n${photo.license}\n'
            'Wikimedia Commons\n${photo.sourceUrl}\n${photo.licenseUrl}\n'
            'Image resized/cropped to fit.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<CityPhoto?>(
      future: _photo,
      builder: (context, snapshot) {
        final photo = snapshot.data;
        if (snapshot.connectionState != ConnectionState.done || photo == null) {
          return widget.fallback;
        }
        return Stack(
          fit: StackFit.expand,
          children: [
            Image.network(
              photo.url,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, progress) =>
                  progress == null ? child : widget.fallback,
              errorBuilder: (context, error, stackTrace) => widget.fallback,
            ),
            Positioned(
              right: 6,
              top: 55,
              child: Material(
                color: Colors.black54,
                shape: const CircleBorder(),
                child: IconButton(
                  tooltip: 'Photo credit: ${photo.artist}, ${photo.license}',
                  onPressed: () => _showCredit(photo),
                  color: Colors.white,
                  icon: const Icon(Icons.info_outline, size: 19),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
