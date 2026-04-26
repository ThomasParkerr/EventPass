import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';
import '../models/event.dart';
import '../models/ticket.dart';

class EventService {
  static final _db = FirebaseFirestore.instance;
  static final _storage = FirebaseStorage.instance;

  static CollectionReference get _events => _db.collection('events');
  static CollectionReference get _tickets => _db.collection('tickets');

  // ─────────────────────────────────────────────────────────────────────────
  //  CREATE / UPDATE events
  // ─────────────────────────────────────────────────────────────────────────
  static Future<String> createEvent(Event event) async {
    final ref = _events.doc();
    final withId = Event(
      id: ref.id,
      organizerId: event.organizerId,
      organizerName: event.organizerName,
      title: event.title,
      description: event.description,
      category: event.category,
      location: event.location,
      locationDetail: event.locationDetail,
      latitude: event.latitude,
      longitude: event.longitude,
      startDate: event.startDate,
      endDate: event.endDate,
      imageUrl: event.imageUrl,
      ticketTypes: event.ticketTypes,
      tags: event.tags,
      isPublished: event.isPublished,
      totalAttendees: event.totalAttendees,
      rating: event.rating,
      reviewCount: event.reviewCount,
      city: event.city,
      createdAt: event.createdAt,
    );
    await ref.set(withId.toMap());
    return ref.id;
  }

  static Future<void> updateEvent(Event event) async {
    await _events.doc(event.id).update(event.toMap());
  }

  static Future<void> deleteEvent(String eventId) async {
    await _events.doc(eventId).update({'isPublished': false});
  }

  // ─────────────────────────────────────────────────────────────────────────
  //  QUERY events
  // ─────────────────────────────────────────────────────────────────────────
  static Stream<List<Event>> getUpcomingEvents({
    String? city,
    EventCategory? category,
    double? maxPrice,
    String? searchQuery,
  }) {
    Query query = _events
        .where('isPublished', isEqualTo: true)
        .where('startDate', isGreaterThan: Timestamp.fromDate(DateTime.now()))
        .orderBy('startDate');

    if (city != null && city != 'All') {
      query = query.where('city', isEqualTo: city);
    }
    if (category != null) {
      query = query.where('category', isEqualTo: category.name);
    }

    return query.snapshots().map((snap) {
      var events = snap.docs.map(Event.fromFirestore).toList();
      if (searchQuery != null && searchQuery.isNotEmpty) {
        final q = searchQuery.toLowerCase();
        events = events
            .where((e) =>
                e.title.toLowerCase().contains(q) ||
                e.description.toLowerCase().contains(q) ||
                e.location.toLowerCase().contains(q) ||
                e.tags.any((t) => t.toLowerCase().contains(q)))
            .toList();
      }
      if (maxPrice != null) {
        events = events.where((e) => e.lowestPrice <= maxPrice).toList();
      }
      return events;
    });
  }

  static Stream<List<Event>> getOrganizerEvents(String organizerId) {
    return _events
        .where('organizerId', isEqualTo: organizerId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(Event.fromFirestore).toList());
  }

  static Future<Event?> getEventById(String eventId) async {
    final doc = await _events.doc(eventId).get();
    if (!doc.exists) return null;
    return Event.fromFirestore(doc);
  }

  static Stream<List<Event>> getFeaturedEvents() {
    return _events
        .where('isPublished', isEqualTo: true)
        .where('startDate', isGreaterThan: Timestamp.fromDate(DateTime.now()))
        .orderBy('startDate')
        .orderBy('totalAttendees', descending: true)
        .limit(10)
        .snapshots()
        .map((snap) => snap.docs.map(Event.fromFirestore).toList());
  }

  // ─────────────────────────────────────────────────────────────────────────
  //  IMAGE UPLOAD
  // ─────────────────────────────────────────────────────────────────────────
  static Future<String?> uploadEventImage(File imageFile, String eventId) async {
    try {
      final ref = _storage.ref('event_images/$eventId.jpg');
      await ref.putFile(imageFile);
      return await ref.getDownloadURL();
    } catch (e) {
      debugPrint('Firebase Storage Error: $e');
      return null;
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  //  TICKETING
  // ─────────────────────────────────────────────────────────────────────────
  static Future<Ticket?> purchaseTicket({
    required String eventId,
    required String ticketTypeId,
    required String userId,
    required String userName,
    required String userEmail,
    required String userPhone,
    required String paymentRef,
    required String paymentMethod,
  }) async {
    return _db.runTransaction<Ticket?>((transaction) async {
      final eventDoc = await transaction.get(_events.doc(eventId));
      if (!eventDoc.exists) return null;

      final event = Event.fromFirestore(eventDoc);
      final typeIndex = event.ticketTypes.indexWhere((t) => t.id == ticketTypeId);
      if (typeIndex == -1) return null;

      final ticketType = event.ticketTypes[typeIndex];
      if (!ticketType.isAvailable) return null;

      // Update sold count
      final updatedTypes = List<TicketType>.from(event.ticketTypes);
      updatedTypes[typeIndex] = TicketType(
        id: ticketType.id,
        name: ticketType.name,
        price: ticketType.price,
        totalQuantity: ticketType.totalQuantity,
        soldQuantity: ticketType.soldQuantity + 1,
        description: ticketType.description,
      );

      transaction.update(_events.doc(eventId), {
        'ticketTypes': updatedTypes.map((t) => t.toMap()).toList(),
        'totalAttendees': FieldValue.increment(1),
      });

      // Create ticket
      final ticketRef = _tickets.doc();
      final qrPayload = {
        'ticketId': ticketRef.id,
        'eventId': eventId,
        'userId': userId,
        'ts': DateTime.now().millisecondsSinceEpoch,
      };
      // dart:convert already imported at the top
      final qrData = base64Encode(utf8.encode(jsonEncode(qrPayload)));

      final ticket = Ticket(
        id: ticketRef.id,
        eventId: eventId,
        eventTitle: event.title,
        eventLocation: event.location,
        eventDate: event.startDate,
        userId: userId,
        userName: userName,
        userEmail: userEmail,
        userPhone: userPhone,
        ticketTypeId: ticketTypeId,
        ticketTypeName: ticketType.name,
        pricePaid: ticketType.price,
        paymentRef: paymentRef,
        paymentMethod: paymentMethod,
        purchasedAt: DateTime.now(),
        qrData: qrData,
      );

      transaction.set(ticketRef, ticket.toMap());
      return ticket;
    });
  }

  static Stream<List<Ticket>> getUserTickets(String userId) {
    return _tickets
        .where('userId', isEqualTo: userId)
        .orderBy('purchasedAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(Ticket.fromFirestore).toList());
  }

  static Stream<List<Ticket>> getEventTickets(String eventId) {
    return _tickets
        .where('eventId', isEqualTo: eventId)
        .snapshots()
        .map((snap) => snap.docs.map(Ticket.fromFirestore).toList());
  }

  // ─────────────────────────────────────────────────────────────────────────
  //  QR CHECK-IN
  // ─────────────────────────────────────────────────────────────────────────
  static Future<CheckInResult> checkInTicket(String qrData) async {
    try {
      // dart:convert already imported at the top
      final decoded = jsonDecode(utf8.decode(base64Decode(qrData)));
      final ticketId = decoded['ticketId'] as String?;
      if (ticketId == null) {
        return CheckInResult(success: false, message: 'Invalid QR code');
      }

      return _db.runTransaction<CheckInResult>((transaction) async {
        final ticketDoc = await transaction.get(_tickets.doc(ticketId));
        if (!ticketDoc.exists) {
          return CheckInResult(success: false, message: 'Ticket not found');
        }
        final ticket = Ticket.fromFirestore(ticketDoc);

        if (ticket.isUsed) {
          return CheckInResult(
            success: false,
            message: '⚠️ Ticket already used at ${ticket.checkedInAt}',
            ticket: ticket,
          );
        }
        if (!ticket.isActive) {
          return CheckInResult(
            success: false,
            message: 'Ticket is ${ticket.status.name}',
            ticket: ticket,
          );
        }

        transaction.update(_tickets.doc(ticketId), {
          'status': TicketStatus.used.name,
          'checkedInAt': Timestamp.fromDate(DateTime.now()),
        });

        return CheckInResult(
          success: true,
          message: '✅ Welcome, ${ticket.userName}!',
          ticket: ticket.copyWith(
            status: TicketStatus.used,
            checkedInAt: DateTime.now(),
          ),
        );
      });
    } catch (e) {
      return CheckInResult(success: false, message: 'Failed to verify ticket: $e');
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  //  ANALYTICS (for organizer dashboard)
  // ─────────────────────────────────────────────────────────────────────────
  static Future<EventAnalytics> getEventAnalytics(String eventId) async {
    final ticketSnap =
        await _tickets.where('eventId', isEqualTo: eventId).get();
    final tickets = ticketSnap.docs.map(Ticket.fromFirestore).toList();

    final totalRevenue = tickets.fold<double>(0, (s, t) => s + t.pricePaid);
    final checkedIn = tickets.where((t) => t.isUsed).length;

    final byType = <String, int>{};
    final revenueByType = <String, double>{};
    for (final t in tickets) {
      byType[t.ticketTypeName] = (byType[t.ticketTypeName] ?? 0) + 1;
      revenueByType[t.ticketTypeName] =
          (revenueByType[t.ticketTypeName] ?? 0) + t.pricePaid;
    }

    return EventAnalytics(
      totalTickets: tickets.length,
      checkedIn: checkedIn,
      totalRevenue: totalRevenue,
      ticketsByType: byType,
      revenueByType: revenueByType,
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  //  SEEDING (Dev only)
  // ─────────────────────────────────────────────────────────────────────────
  static Future<void> seedMockData(String organizerId, String organizerName) async {
    final now = DateTime.now();
    final events = [
      Event(
        id: '',
        organizerId: organizerId,
        organizerName: organizerName,
        title: 'Accra Music Fest 2026',
        description: 'The biggest music celebration in West Africa returns to Black Star Square.',
        category: EventCategory.concerts,
        location: 'Black Star Square, Accra',
        locationDetail: 'Main Stage Area',
        latitude: 5.5486,
        longitude: -0.1927,
        startDate: now.add(const Duration(days: 10, hours: 18)),
        endDate: now.add(const Duration(days: 10, hours: 23)),
        imageUrl: 'https://images.unsplash.com/photo-1540039155733-5bb30b53aa14',
        city: 'Accra',
        createdAt: now,
        ticketTypes: [
          TicketType(id: 'std', name: 'Standard', price: 100, totalQuantity: 500),
          TicketType(id: 'vip', name: 'VIP', price: 350, totalQuantity: 50),
        ],
      ),
      Event(
        id: '',
        organizerId: organizerId,
        organizerName: organizerName,
        title: 'Asante Fest',
        description: 'A vibrant celebration of Ashanti culture and heritage in the heart of Kumasi.',
        category: EventCategory.festivals,
        location: 'Manhyia Palace Grounds',
        latitude: 6.7051,
        longitude: -1.6105,
        startDate: now.add(const Duration(days: 15, hours: 10)),
        endDate: now.add(const Duration(days: 17, hours: 22)),
        imageUrl: 'https://images.unsplash.com/photo-1533174072545-7a4b6ad7a6c3',
        city: 'Kumasi',
        createdAt: now,
        ticketTypes: [
          TicketType(id: 'free', name: 'General Admission', price: 0, totalQuantity: 1000),
        ],
      ),
      Event(
        id: '',
        organizerId: organizerId,
        organizerName: organizerName,
        title: 'Ghana Tech Summit',
        description: 'Join 500+ developers and founders for the annual technology summit.',
        category: EventCategory.conferences,
        location: 'Accra Digital Centre',
        latitude: 5.5593,
        longitude: -0.2190,
        startDate: now.add(const Duration(days: 25, hours: 9)),
        endDate: now.add(const Duration(days: 25, hours: 17)),
        imageUrl: 'https://images.unsplash.com/photo-1505373877841-8d25f7d46678',
        city: 'Accra',
        createdAt: now,
        ticketTypes: [
          TicketType(id: 'early', name: 'Early Bird', price: 50, totalQuantity: 100),
          TicketType(id: 'reg', name: 'Regular', price: 120, totalQuantity: 200),
        ],
      ),
      Event(
        id: '',
        organizerId: organizerId,
        organizerName: organizerName,
        title: 'Varsity Night KNUST',
        description: 'The ultimate campus party of the semester. Gates open at 8 PM.',
        category: EventCategory.campus,
        location: 'KNUST Poolside, Kumasi',
        latitude: 6.6747,
        longitude: -1.5716,
        startDate: now.add(const Duration(days: 5, hours: 20)),
        endDate: now.add(const Duration(days: 6, hours: 4)),
        imageUrl: 'https://images.unsplash.com/photo-1523050335392-99942a407335',
        city: 'Kumasi',
        createdAt: now,
        ticketTypes: [
          TicketType(id: 'stud', name: 'Student Pass', price: 30, totalQuantity: 300),
        ],
      ),
    ];

    for (var e in events) {
      await createEvent(e);
    }
  }

  static Future<void> clearAllEvents() async {
    final snap = await _events.get();
    for (var doc in snap.docs) {
      await doc.reference.delete();
    }
  }
}

class CheckInResult {
  final bool success;
  final String message;
  final Ticket? ticket;
  CheckInResult({required this.success, required this.message, this.ticket});
}

class EventAnalytics {
  final int totalTickets;
  final int checkedIn;
  final double totalRevenue;
  final Map<String, int> ticketsByType;
  final Map<String, double> revenueByType;
  EventAnalytics({
    required this.totalTickets,
    required this.checkedIn,
    required this.totalRevenue,
    required this.ticketsByType,
    required this.revenueByType,
  });
}
