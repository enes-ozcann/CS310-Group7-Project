class Place {
  final String id;
  final String name;
  final String city;
  final String category;
  final String description;

  final String image;
  final bool isLocal;

  final bool visited;
  final String country;
  final double latitude;
  final double longitude;
  final int population;

  const Place({
    required this.id,
    required this.name,
    required this.city,
    required this.category,
    required this.description,
    this.image = 'assets/images/rome.png',
    this.isLocal = true,
    this.visited = false,
    this.country = '',
    this.latitude = 0,
    this.longitude = 0,
    this.population = 0,
  });

  factory Place.fromJson(Map<String, dynamic> json) {
    final name = json['name']?.toString() ?? 'Unknown destination';
    final country = json['country']?.toString() ?? '';
    final region = json['admin1']?.toString() ?? json['city']?.toString() ?? '';
    final population = (json['population'] as num?)?.toInt() ?? 0;

    return Place(
      id: json['id']?.toString() ?? name,
      name: name,
      city: region.isNotEmpty ? region : country,
      country: country,
      category: 'Destination',
      description: population > 0
          ? '$name, $country - Population: $population'
          : '$name, $country',
      image: '',
      isLocal: false,
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0,
      population: population,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'admin1': city,
      'country': country,
      'category': category,
      'description': description,
      'image': image,
      'isLocal': isLocal,
      'visited': visited,
      'latitude': latitude,
      'longitude': longitude,
      'population': population,
    };
  }

  Place copyWith({
    String? id,
    String? name,
    String? city,
    String? category,
    String? description,
    String? image,
    bool? isLocal,
    bool? visited,
    String? country,
    double? latitude,
    double? longitude,
    int? population,
  }) {
    return Place(
      id: id ?? this.id,
      name: name ?? this.name,
      city: city ?? this.city,
      category: category ?? this.category,
      description: description ?? this.description,
      image: image ?? this.image,
      isLocal: isLocal ?? this.isLocal,
      visited: visited ?? this.visited,
      country: country ?? this.country,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      population: population ?? this.population,
    );
  }
}
