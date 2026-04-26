import 'package:cloud_firestore/cloud_firestore.dart';

enum EventCategory { concerts, campus, conferences, festivals, sports, arts, other }

class TicketType {
  final String id;
  final String name;
  final double price; // in GHS
  final int totalQuantity;
  int soldQuantity;
  final String? description;

  TicketType({
    required this.id,
    required this.name,
    required this.price,
    required this.totalQuantity,
    this.soldQuantity = 0,
    this.description,
  });

  int get available => totalQuantity - soldQuantity;
  bool get isFree => price == 0;
  bool get isAvailable => available > 0;

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'price': price,
        'totalQuantity': totalQuantity,
        'soldQuantity': soldQuantity,
        'description': description,
      };

  factory TicketType.fromMap(Map<String, dynamic> map) => TicketType(
        id: map['id'] ?? '',
        name: map['name'] ?? '',
        price: (map['price'] ?? 0).toDouble(),
        totalQuantity: map['totalQuantity'] ?? 0,
        soldQuantity: map['soldQuantity'] ?? 0,
        description: map['description'],
      );
}

class Event {
  final String id;
  final String organizerId;
  final String organizerName;
  final String title;
  final String description;
  final EventCategory category;
  final String location; // human-readable
  final String? locationDetail; // e.g., "Gate B, National Theatre"
  final double latitude;
  final double longitude;
  final DateTime startDate;
  final DateTime endDate;
  final String? imageUrl;
  final List<TicketType> ticketTypes;
  final List<String> tags;
  final bool isPublished;
  final int totalAttendees;
  final double rating;
  final int reviewCount;
  final String city; // Accra, Kumasi, Tamale, etc.
  final DateTime createdAt;

  Event({
    required this.id,
    required this.organizerId,
    required this.organizerName,
    required this.title,
    required this.description,
    required this.category,
    required this.location,
    this.locationDetail,
    required this.latitude,
    required this.longitude,
    required this.startDate,
    required this.endDate,
    this.imageUrl,
    required this.ticketTypes,
    this.tags = const [],
    this.isPublished = true,
    this.totalAttendees = 0,
    this.rating = 0,
    this.reviewCount = 0,
    required this.city,
    required this.createdAt,
  });

  double get lowestPrice {
    if (ticketTypes.isEmpty) return 0;
    return ticketTypes.map((t) => t.price).reduce((a, b) => a < b ? a : b);
  }

  bool get isFree => lowestPrice == 0;

  String get formattedPrice {
    if (isFree) return 'Free';
    return 'GHS ${lowestPrice.toStringAsFixed(0)}+';
  }

  String get categoryLabel => category.name[0].toUpperCase() + category.name.substring(1);

  Map<String, dynamic> toMap() => {
        'id': id,
        'organizerId': organizerId,
        'organizerName': organizerName,
        'title': title,
        'description': description,
        'category': category.name,
        'location': location,
        'locationDetail': locationDetail,
        'latitude': latitude,
        'longitude': longitude,
        'startDate': Timestamp.fromDate(startDate),
        'endDate': Timestamp.fromDate(endDate),
        'imageUrl': imageUrl,
        'ticketTypes': ticketTypes.map((t) => t.toMap()).toList(),
        'tags': tags,
        'isPublished': isPublished,
        'totalAttendees': totalAttendees,
        'rating': rating,
        'reviewCount': reviewCount,
        'city': city,
        'createdAt': Timestamp.fromDate(createdAt),
      };

  factory Event.fromMap(Map<String, dynamic> map) => Event(
        id: map['id'] ?? '',
        organizerId: map['organizerId'] ?? '',
        organizerName: map['organizerName'] ?? '',
        title: map['title'] ?? '',
        description: map['description'] ?? '',
        category: EventCategory.values.firstWhere(
          (c) => c.name == map['category'],
          orElse: () => EventCategory.other,
        ),
        location: map['location'] ?? '',
        locationDetail: map['locationDetail'],
        latitude: (map['latitude'] ?? 5.6037).toDouble(),
        longitude: (map['longitude'] ?? -0.1870).toDouble(),
        startDate: (map['startDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
        endDate: (map['endDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
        imageUrl: map['imageUrl'],
        ticketTypes: (map['ticketTypes'] as List<dynamic>? ?? [])
            .map((t) => TicketType.fromMap(t as Map<String, dynamic>))
            .toList(),
        tags: List<String>.from(map['tags'] ?? []),
        isPublished: map['isPublished'] ?? true,
        totalAttendees: map['totalAttendees'] ?? 0,
        rating: (map['rating'] ?? 0).toDouble(),
        reviewCount: map['reviewCount'] ?? 0,
        city: map['city'] ?? 'Accra',
        createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      );

  factory Event.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    data['id'] = doc.id;
    return Event.fromMap(data);
  }
}
