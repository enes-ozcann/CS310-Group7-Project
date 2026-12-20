import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class CityPhoto {
  const CityPhoto({
    required this.url,
    required this.artist,
    required this.license,
    required this.licenseUrl,
    required this.sourceUrl,
  });

  final String url;
  final String artist;
  final String license;
  final String licenseUrl;
  final String sourceUrl;
}

class CityImageService {
  CityImageService({http.Client? client}) : _client = client ?? http.Client();

  static final shared = CityImageService();
  final http.Client _client;
  final _cache = <String, Future<CityPhoto?>>{};
  final _blockedUntil = <String, DateTime>{};

  static const _agent =
      'smartPack-CS310/1.0 (https://github.com/enes-ozcann/CS310-Group7-Project)';

  Future<CityPhoto?> findPhoto(
    String city,
    String country, {
    double? latitude,
    double? longitude,
  }) {
    if (city.trim().isEmpty) return Future.value(null);
    final key = '${_normalize(city)}|${_normalize(country)}|$latitude|$longitude';
    final cached = _cache[key];
    if (cached != null) return cached;
    if (_cache.length >= 100) _cache.remove(_cache.keys.first);

    final request = _find(city, country, latitude, longitude);
    _cache[key] = request;
    // A transient API failure can be retried when the card is opened again.
    request.then((photo) {
      if (photo == null && identical(_cache[key], request)) {
        _cache.remove(key);
      }
    });
    return request;
  }

  Future<Map<String, dynamic>> _query(
    String host,
    Map<String, String> parameters,
  ) async {
    final blocked = _blockedUntil[host];
    if (blocked != null && DateTime.now().isBefore(blocked)) {
      throw StateError('Wikimedia rate limit cooldown for $host');
    }
    final uri = Uri.https(host, '/w/api.php', {
      'action': 'query',
      'format': 'json',
      'formatversion': '2',
      'origin': '*',
      ...parameters,
    });
    final response = await _client.get(uri, headers: {
      'Api-User-Agent': _agent,
      if (!kIsWeb) 'User-Agent': _agent,
    }).timeout(const Duration(seconds: 10));
    if (response.statusCode == 429) {
      final retryAfter = int.tryParse(response.headers['retry-after'] ?? '');
      final waitSeconds = retryAfter != null && retryAfter > 60
          ? retryAfter
          : 60;
      _blockedUntil[host] = DateTime.now().add(Duration(seconds: waitSeconds));
    }
    if (response.statusCode != 200) {
      throw StateError('$host returned HTTP ${response.statusCode}');
    }
    final result = jsonDecode(response.body) as Map<String, dynamic>;
    if (result.containsKey('error')) {
      throw StateError('$host returned API error: ${result['error']}');
    }
    return result;
  }

  List<Map<String, dynamic>> _pages(Map<String, dynamic> response) {
    final query = response['query'] as Map<String, dynamic>?;
    return (query?['pages'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .toList();
  }

  static String _normalize(String input) => input
      .toLowerCase()
      .replaceAll('ı', 'i')
      .replaceAll('i\u0307', 'i')
      .replaceAll('ü', 'u')
      .replaceAll('é', 'e')
      .replaceAll('ö', 'o')
      .replaceAll('ç', 'c')
      .replaceAll('ş', 's')
      .replaceAll('ğ', 'g')
      .trim();

  bool _matches(
    Map<String, dynamic> page,
    String city,
    String country,
    double? latitude,
    double? longitude,
  ) {
    final props = page['pageprops'] as Map<String, dynamic>?;
    if (props?.containsKey('disambiguation') ?? false) return false;
    final name = _normalize(city);
    final title = _normalize(page['title']?.toString() ?? '');
    if (title != name &&
        !title.startsWith('$name,') &&
        !title.startsWith('$name (')) {
      return false;
    }
    if (latitude != null && longitude != null) {
      final coordinates = page['coordinates'] as List<dynamic>? ?? [];
      if (coordinates.isNotEmpty) {
        final coord = coordinates.first as Map<String, dynamic>;
        final lat = coord['lat'] as num?;
        final lon = coord['lon'] as num?;
        if (lat != null && lon != null) {
          return (lat - latitude).abs() < 0.5 &&
              (lon - longitude).abs() < 0.5;
        }
      }
    }
    final region = _normalize(country);
    final intro = _normalize(page['extract']?.toString() ?? '');
    if (region.isEmpty) return false;
    final countryNames = switch (region) {
      'turkey' || 'turkiye' => ['turkey', 'turkiye'],
      'united states' || 'usa' || 'us' => ['united states', 'u.s.'],
      'united kingdom' || 'uk' => ['united kingdom', 'england', 'scotland', 'wales', 'northern ireland'],
      _ => [region],
    };
    return countryNames.any((name) => intro.contains(name));
  }

  String _plain(String value) => value
      .replaceAll(RegExp(r'<[^>]*>'), '')
      .replaceAll('&amp;', '&')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&nbsp;', ' ')
      .trim();

  Future<CityPhoto?> _find(
    String city,
    String country,
    double? latitude,
    double? longitude,
  ) async {
    try {
      final response = await _query('en.wikipedia.org', {
        'generator': 'search',
        'gsrsearch': '${city.trim()} ${_normalize(country) == 'turkiye' ? 'Turkey' : country.trim()}',
        'gsrnamespace': '0',
        'gsrlimit': '5',
        'prop': 'pageimages|coordinates|pageprops|extracts',
        'piprop': 'name|thumbnail',
        'pilicense': 'free',
        'pilimit': '5',
        'pithumbsize': '640',
        'exintro': '1',
        'explaintext': '1',
        'exlimit': '5',
      });
      final pages = _pages(response);
      pages.sort((a, b) =>
          ((a['index'] as num?) ?? 999).compareTo((b['index'] as num?) ?? 999));
      for (final page in pages) {
        if (!_matches(page, city, country, latitude, longitude)) continue;
        final file = page['pageimage'] as String?;
        final thumbnail = page['thumbnail'] as Map<String, dynamic>?;
        final url = thumbnail?['source'] as String?;
        // Wikimedia currently serves thumbnails from both hosts.
        final photoUri = url == null ? null : Uri.tryParse(url);
        final allowedHost = photoUri != null &&
            photoUri.scheme == 'https' &&
            (photoUri.host == 'upload.wikimedia.org' ||
                photoUri.host == 'thumb.wikimedia.org');
        if (file == null || url == null || !allowedHost) {
          continue;
        }

        // Only display Commons images with recognizable reuse terms.
        final fileResponse = await _query('commons.wikimedia.org', {
          'titles': 'File:$file',
          'prop': 'imageinfo',
          'iiprop': 'url|extmetadata',
        });
        final files = _pages(fileResponse);
        if (files.isEmpty) continue;
        final info = files.first['imageinfo'] as List<dynamic>? ?? [];
        if (info.isEmpty) continue;
        final data = info.first as Map<String, dynamic>;
        final metadata = data['extmetadata'] as Map<String, dynamic>?;
        if (metadata == null) continue;
        String get(String key) => _plain(
              (metadata[key] as Map<String, dynamic>?)?['value']?.toString() ?? '',
            );
        final license = get('LicenseShortName');
        final artist = get('Artist');
        final licenseUrl = get('LicenseUrl');
        final sourceUrl = data['descriptionurl']?.toString() ?? '';
        final supported = license.startsWith('CC BY ') ||
            license.startsWith('CC BY-SA ') ||
            license == 'CC0' ||
            license == 'Public domain';
        if (!supported || artist.isEmpty || !sourceUrl.startsWith('https://')) {
          continue;
        }
        if (license.startsWith('CC BY') && !licenseUrl.startsWith('https://')) {
          continue;
        }
        return CityPhoto(
          url: url,
          artist: artist,
          license: license,
          licenseUrl: licenseUrl,
          sourceUrl: sourceUrl,
        );
      }
      debugPrint('No suitable licensed city photo found for $city, $country.');
    } catch (error) {
      // Photo errors must never prevent destination search or trip access.
      debugPrint('City photo request failed for $city, $country: $error');
    }
    return null;
  }
}
