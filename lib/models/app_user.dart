import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole { attendee, organizer, admin }

class AppUser {
  final String uid;
  String firstName;
  String lastName;
  String email;
  String phone; // Ghana phone, e.g. 0244123456
  String? photoUrl;
  UserRole role;
  String preferredCity;
  List<String> favoriteCategories;
  final DateTime createdAt;

  AppUser({
    required this.uid,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phone,
    this.photoUrl,
    this.role = UserRole.attendee,
    this.preferredCity = 'Accra',
    this.favoriteCategories = const [],
    required this.createdAt,
  });

  String get fullName => '$firstName $lastName'.trim();
  bool get isOrganizer => role == UserRole.organizer || role == UserRole.admin;

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'firstName': firstName,
        'lastName': lastName,
        'email': email,
        'phone': phone,
        'photoUrl': photoUrl,
        'role': role.name,
        'preferredCity': preferredCity,
        'favoriteCategories': favoriteCategories,
        'createdAt': Timestamp.fromDate(createdAt),
      };

  factory AppUser.fromMap(Map<String, dynamic> map) => AppUser(
        uid: map['uid'] ?? '',
        firstName: map['firstName'] ?? '',
        lastName: map['lastName'] ?? '',
        email: map['email'] ?? '',
        phone: map['phone'] ?? '',
        photoUrl: map['photoUrl'],
        role: UserRole.values.firstWhere(
          (r) => r.name == map['role'],
          orElse: () => UserRole.attendee,
        ),
        preferredCity: map['preferredCity'] ?? 'Accra',
        favoriteCategories: List<String>.from(map['favoriteCategories'] ?? []),
        createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      );

  factory AppUser.fromFirestore(DocumentSnapshot doc) =>
      AppUser.fromMap(doc.data() as Map<String, dynamic>);
}
