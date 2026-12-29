import 'package:traveltrack/src/constants/app_strings.dart';

enum QuestStatus { available, inProgress, completed }

enum QuestCategory {
  histoire,
  gastro,
  social,
  sport,
  nature,
  culture,
  art,
  all,
}

extension QuestCategoryX on QuestCategory {
  String get label {
    switch (this) {
      case QuestCategory.histoire:
        return AppStrings.categoryHistory;
      case QuestCategory.gastro:
        return AppStrings.categoryFood;
      case QuestCategory.social:
        return AppStrings.categorySocial;
      case QuestCategory.sport:
        return AppStrings.categorySport;
      case QuestCategory.nature:
        return AppStrings.categoryNature;
      case QuestCategory.culture:
        return AppStrings.categoryCulture;
      case QuestCategory.art:
        return AppStrings.categoryArt;
      case QuestCategory.all:
        return AppStrings.mapAllCategories;
    }
  }

  static QuestCategory fromString(String? value) {
    switch (value) {
      case 'gastro':
        return QuestCategory.gastro;
      case 'social':
        return QuestCategory.social;
      case 'sport':
        return QuestCategory.sport;
      case 'nature':
        return QuestCategory.nature;
      case 'culture':
        return QuestCategory.culture;
      case 'art':
        return QuestCategory.art;
      case 'histoire':
        return QuestCategory.histoire;
      default:
        throw FormatException('Catégorie de quête inconnue : $value');
    }
  }
}

extension QuestStatusX on QuestStatus {
  static QuestStatus fromString(String? value) {
    switch (value) {
      case 'in_progress':
      case 'inProgress':
        return QuestStatus.inProgress;
      case 'completed':
        return QuestStatus.completed;
      case 'available':
      default:
        return QuestStatus.available;
    }
  }
}

class NewQuest {
  const NewQuest({
    required this.title,
    required this.category,
    required this.description,
    required this.xp,
    required this.imageUrl,
    required this.lat,
    required this.lng,
    required this.startAddress,
    required this.validationRadiusMeters,
    this.steps = const [],
  });

  static const maxSteps = 5;

  final String title;
  final QuestCategory category;
  final String? description;
  final int xp;
  final String? imageUrl;
  final double lat;
  final double lng;
  final String startAddress;
  final int validationRadiusMeters;
  final List<NewQuestStep> steps;

  Map<String, dynamic> toJson() {
    if (category == QuestCategory.all) {
      throw ArgumentError('Une catégorie de quête est requise.');
    }
    return {
      'title': title,
      'category': category.name,
      'description': description,
      'xp': xp,
      'image_url': imageUrl,
      'lat': lat,
      'lng': lng,
      'start_address': startAddress,
      'validation_radius_meters': validationRadiusMeters,
    };
  }
}

class NewQuestStep {
  const NewQuestStep({
    required this.title,
    required this.description,
    required this.lat,
    required this.lng,
    required this.validationRadiusMeters,
  });

  final String title;
  final String description;
  final double lat;
  final double lng;
  final int validationRadiusMeters;

  Map<String, dynamic> toJson() => {
    'title': title,
    'description': description,
    'lat': lat,
    'lng': lng,
    'validation_radius_meters': validationRadiusMeters,
  };
}

class Quest {
  final String id;
  final String title;
  final QuestCategory category;
  final String description;
  // Distance from the user's current position. Not stored in Supabase (it
  // depends on where the user is standing), so this defaults to 0 and is
  // meant to be computed on the fly wherever a live position is available
  // (see map_screen.dart). Mock data sets it explicitly for screens that
  // don't (yet) compute it live.
  final double distanceKm;
  final int xp;
  final String imageUrl;
  final double lat;
  final double lng;
  final String startAddress;
  final int validationRadiusMeters;
  final QuestStatus status;

  const Quest({
    required this.id,
    required this.title,
    required this.category,
    required this.description,
    this.distanceKm = 0,
    required this.xp,
    required this.imageUrl,
    required this.lat,
    required this.lng,
    this.startAddress = '',
    this.validationRadiusMeters = 100,
    this.status = QuestStatus.available,
  });

  /// Lien d'itinéraire vers le lieu de départ de la quête (Google Maps, à pied).
  Uri get directionsUri => Uri.https('www.google.com', '/maps/dir/', {
    'api': '1',
    'destination': '$lat,$lng',
    'travelmode': 'walking',
  });

  // Quests come from the `quests` table in Supabase (see
  // backend/src/routes/quests.js), where category/status are plain strings —
  // parsed into enums here so filters/icons/UI can work with typed values.
  factory Quest.fromJson(Map<String, dynamic> json) {
    return Quest(
      id: json['id'] as String,
      title: json['title'] as String,
      category: QuestCategoryX.fromString(json['category'] as String?),
      description: json['description'] as String? ?? '',
      xp: (json['xp'] as num?)?.toInt() ?? 0,
      imageUrl: json['image_url'] as String? ?? '',
      lat: (json['lat'] as num).toDouble(),
      lng: (json['lng'] as num).toDouble(),
      startAddress: json['start_address'] as String,
      validationRadiusMeters: (json['validation_radius_meters'] as num).toInt(),
      status: QuestStatusX.fromString(json['status'] as String?),
    );
  }

  Quest copyWith({double? distanceKm}) {
    return Quest(
      id: id,
      title: title,
      category: category,
      description: description,
      distanceKm: distanceKm ?? this.distanceKm,
      xp: xp,
      imageUrl: imageUrl,
      lat: lat,
      lng: lng,
      startAddress: startAddress,
      validationRadiusMeters: validationRadiusMeters,
      status: status,
    );
  }
}
