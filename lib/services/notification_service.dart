import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../models/ticket.dart';

/// SMS via Arkesel API (Ghana-based SMS gateway) + local push notifications.
/// Arkesel docs: https://developers.arkesel.com
class NotificationService {
  static final Dio _dio = Dio();
  static const String _arkeselBaseUrl = 'https://sms.arkesel.com/api/v2/sms/send';
  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    tz.initializeTimeZones();
    try {
      tz.setLocalLocation(tz.getLocation('Africa/Accra'));
    } catch (e) {
      debugPrint('Timezone error: $e. Falling back to UTC.');
    }

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    await _localNotifications.initialize(
      const InitializationSettings(android: androidInit, iOS: iosInit),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  //  SMS via Arkesel (Ghana telecom-agnostic)
  // ─────────────────────────────────────────────────────────────────────────
  static Future<bool> sendSms({
    required String to, // Ghana number e.g. 0244123456
    required String message,
  }) async {
    final apiKey = dotenv.env['ARKESEL_API_KEY'] ?? '';
    final senderId = dotenv.env['ARKESEL_SENDER_ID'] ?? 'EventPass';

    if (apiKey.isEmpty) {
      debugPrint('[SMS Demo] To: $to | Msg: $message');
      return true; // Demo mode
    }

    try {
      // Normalize to international format
      String phone = to.replaceAll(RegExp(r'\D'), '');
      if (phone.startsWith('0')) phone = '233${phone.substring(1)}';
      if (!phone.startsWith('233')) phone = '233$phone';

      final response = await _dio.post(
        _arkeselBaseUrl,
        options: Options(
          headers: {'api-key': apiKey, 'Content-Type': 'application/json'},
        ),
        data: {
          'sender': senderId,
          'message': message,
          'recipients': [phone],
        },
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('SMS Error: $e');
      return false;
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  //  Ticket confirmation SMS
  // ─────────────────────────────────────────────────────────────────────────
  static Future<void> sendTicketConfirmationSms(Ticket ticket) async {
    final msg = '''🎟️ Ticket Confirmed!
${ticket.eventTitle}
📅 ${_formatDate(ticket.eventDate)}
📍 ${ticket.eventLocation}
Ticket: ${ticket.ticketTypeName}
Ref: ${ticket.id.substring(0, 8).toUpperCase()}
Show QR at entry. Akwaaba! 🇬🇭''';

    await sendSms(to: ticket.userPhone, message: msg);
    await _showLocalNotification(
      title: 'Ticket Confirmed! 🎟️',
      body: 'Your ticket for ${ticket.eventTitle} is ready.',
      payload: 'ticket:${ticket.id}',
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  //  Event reminder SMS (24h before)
  // ─────────────────────────────────────────────────────────────────────────
  static Future<void> scheduleEventReminder({
    required Ticket ticket,
  }) async {
    final reminderTime = ticket.eventDate.subtract(const Duration(hours: 24));
    if (reminderTime.isBefore(DateTime.now())) return;

    // Schedule local push notification
    await _localNotifications.zonedSchedule(
      ticket.id.hashCode,
      '🎉 Tomorrow: ${ticket.eventTitle}',
      'Don\'t forget! ${ticket.eventLocation} | ${_formatTime(ticket.eventDate)}',
      tz.TZDateTime.from(reminderTime, tz.local),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'event_reminders',
          'Event Reminders',
          channelDescription: 'Reminders for upcoming events',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );

    // Also schedule day-of SMS reminder
    // (In production this would be handled server-side via a cron job)
    final now = DateTime.now();
    if (ticket.eventDate.difference(now).inHours < 48) {
      final msg = '''⏰ Event Reminder!
${ticket.eventTitle} is tomorrow.
📅 ${_formatDate(ticket.eventDate)}
📍 ${ticket.eventLocation}
Have your QR code ready. See you there! 🎊''';
      await sendSms(to: ticket.userPhone, message: msg);
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  //  Check-in confirmation
  // ─────────────────────────────────────────────────────────────────────────
  static Future<void> sendCheckInConfirmation(Ticket ticket) async {
    await _showLocalNotification(
      title: '✅ Check-in Successful',
      body: 'Welcome to ${ticket.eventTitle}! Enjoy the event 🎉',
      payload: 'checkin:${ticket.id}',
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  //  Local push notification helper
  // ─────────────────────────────────────────────────────────────────────────
  static Future<void> _showLocalNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    await _localNotifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'event_pass_events',
          'EventPass Events',
          channelDescription: 'Event notifications',
          importance: Importance.high,
          priority: Priority.high,
          color: Color(0xFF006B3F),
        ),
        iOS: DarwinNotificationDetails(),
      ),
      payload: payload,
    );
  }

  static String _formatDate(DateTime dt) {
    const months = [
      '', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${dt.day} ${months[dt.month]} ${dt.year}';
  }

  static String _formatTime(DateTime dt) {
    final h = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
    final m = dt.minute.toString().padLeft(2, '0');
    final ap = dt.hour >= 12 ? 'PM' : 'AM';
    return '$h:$m $ap';
  }
}
