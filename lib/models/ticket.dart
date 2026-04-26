import 'package:cloud_firestore/cloud_firestore.dart';

enum TicketStatus { active, used, cancelled, refunded }

class Ticket {
  final String id; // Unique ticket ID (also encoded in QR)
  final String eventId;
  final String eventTitle;
  final String eventLocation;
  final DateTime eventDate;
  final String userId;
  final String userName;
  final String userEmail;
  final String userPhone;
  final String ticketTypeId;
  final String ticketTypeName;
  final double pricePaid; // GHS
  final String paymentRef; // MoMo/Paystack reference
  final String paymentMethod; // 'mtn_momo' | 'vodafone_cash' | 'airteltigo' | 'paystack' | 'free'
  final TicketStatus status;
  final DateTime purchasedAt;
  DateTime? checkedInAt;
  final String? seatInfo;
  final String? qrData; // Signed QR payload (base64 of JSON + HMAC)

  Ticket({
    required this.id,
    required this.eventId,
    required this.eventTitle,
    required this.eventLocation,
    required this.eventDate,
    required this.userId,
    required this.userName,
    required this.userEmail,
    required this.userPhone,
    required this.ticketTypeId,
    required this.ticketTypeName,
    required this.pricePaid,
    required this.paymentRef,
    required this.paymentMethod,
    this.status = TicketStatus.active,
    required this.purchasedAt,
    this.checkedInAt,
    this.seatInfo,
    this.qrData,
  });

  bool get isUsed => status == TicketStatus.used;
  bool get isActive => status == TicketStatus.active;

  String get formattedPrice =>
      pricePaid == 0 ? 'Free' : 'GHS ${pricePaid.toStringAsFixed(2)}';

  Map<String, dynamic> toMap() => {
        'id': id,
        'eventId': eventId,
        'eventTitle': eventTitle,
        'eventLocation': eventLocation,
        'eventDate': Timestamp.fromDate(eventDate),
        'userId': userId,
        'userName': userName,
        'userEmail': userEmail,
        'userPhone': userPhone,
        'ticketTypeId': ticketTypeId,
        'ticketTypeName': ticketTypeName,
        'pricePaid': pricePaid,
        'paymentRef': paymentRef,
        'paymentMethod': paymentMethod,
        'status': status.name,
        'purchasedAt': Timestamp.fromDate(purchasedAt),
        'checkedInAt': checkedInAt != null ? Timestamp.fromDate(checkedInAt!) : null,
        'seatInfo': seatInfo,
        'qrData': qrData,
      };

  factory Ticket.fromMap(Map<String, dynamic> map) => Ticket(
        id: map['id'] ?? '',
        eventId: map['eventId'] ?? '',
        eventTitle: map['eventTitle'] ?? '',
        eventLocation: map['eventLocation'] ?? '',
        eventDate: (map['eventDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
        userId: map['userId'] ?? '',
        userName: map['userName'] ?? '',
        userEmail: map['userEmail'] ?? '',
        userPhone: map['userPhone'] ?? '',
        ticketTypeId: map['ticketTypeId'] ?? '',
        ticketTypeName: map['ticketTypeName'] ?? '',
        pricePaid: (map['pricePaid'] ?? 0).toDouble(),
        paymentRef: map['paymentRef'] ?? '',
        paymentMethod: map['paymentMethod'] ?? 'unknown',
        status: TicketStatus.values.firstWhere(
          (s) => s.name == map['status'],
          orElse: () => TicketStatus.active,
        ),
        purchasedAt: (map['purchasedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
        checkedInAt: (map['checkedInAt'] as Timestamp?)?.toDate(),
        seatInfo: map['seatInfo'],
        qrData: map['qrData'],
      );

  factory Ticket.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    data['id'] = doc.id;
    return Ticket.fromMap(data);
  }

  Ticket copyWith({TicketStatus? status, DateTime? checkedInAt}) => Ticket(
        id: id,
        eventId: eventId,
        eventTitle: eventTitle,
        eventLocation: eventLocation,
        eventDate: eventDate,
        userId: userId,
        userName: userName,
        userEmail: userEmail,
        userPhone: userPhone,
        ticketTypeId: ticketTypeId,
        ticketTypeName: ticketTypeName,
        pricePaid: pricePaid,
        paymentRef: paymentRef,
        paymentMethod: paymentMethod,
        status: status ?? this.status,
        purchasedAt: purchasedAt,
        checkedInAt: checkedInAt ?? this.checkedInAt,
        seatInfo: seatInfo,
        qrData: qrData,
      );
}
