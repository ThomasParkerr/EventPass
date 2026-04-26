import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/event.dart';
import '../services/event_service.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'create_event_screen.dart';
import 'qr_scanner_screen.dart';
import 'event_detail_screen.dart';
import 'attendee_list_screen.dart';

class OrganizerDashboardScreen extends StatefulWidget {
  const OrganizerDashboardScreen({super.key});

  @override
  State<OrganizerDashboardScreen> createState() =>
      _OrganizerDashboardScreenState();
}

class _OrganizerDashboardScreenState extends State<OrganizerDashboardScreen> {
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final isOrganizer = state.isOrganizer;
    final uid = state.currentUser?.uid ?? '';

    if (!isOrganizer) {
      return const Scaffold(
        body: Center(
          child: Text('Access Denied. This section is for organizers only.'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Organizer Dashboard'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.qr_code_scanner),
            tooltip: 'Scan Check-in',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const QRScannerScreen()),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const CreateEventScreen()),
        ),
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('New Event',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
      ),
      body: StreamBuilder<List<Event>>(
        stream: EventService.getOrganizerEvents(uid),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final events = snap.data ?? [];
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
            children: [
              _buildSummaryCards(events),
              const SizedBox(height: 24),
              _buildRevenueChart(events),
              const SizedBox(height: 24),
              _buildEventsSection(events, context),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSummaryCards(List<Event> events) {
    final totalEvents = events.length;
    final totalAttendees =
        events.fold<int>(0, (s, e) => s + e.totalAttendees);
    final publishedEvents = events.where((e) => e.isPublished).length;
    final upcomingEvents = events
        .where((e) =>
            e.isPublished && e.startDate.isAfter(DateTime.now()))
        .length;

    return GridView.count(
      crossAxisCount: 2,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 1.5,
      children: [
        _summaryCard('Total Events', '$totalEvents',
            Icons.event_rounded, AppColors.primary),
        _summaryCard('Total Attendees', '$totalAttendees',
            Icons.people_rounded, AppColors.conferences),
        _summaryCard('Upcoming', '$upcomingEvents',
            Icons.upcoming_rounded, AppColors.success),
        _summaryCard('Published', '$publishedEvents',
            Icons.visibility_rounded, AppColors.gold),
      ],
    );
  }

  Widget _summaryCard(
      String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: color),
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textMedium,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRevenueChart(List<Event> events) {
    // Group events by month for chart
    final Map<int, int> byMonth = {};
    for (final e in events) {
      final m = e.startDate.month;
      byMonth[m] = (byMonth[m] ?? 0) + e.totalAttendees;
    }

    final spots = List.generate(6, (i) {
      final month = DateTime.now().month - 5 + i;
      final adjustedMonth = ((month - 1) % 12) + 1;
      return FlSpot(i.toDouble(), (byMonth[adjustedMonth] ?? 0).toDouble());
    });

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Attendance (Last 6 Months)',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 20),
          SizedBox(
            height: 160,
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: AppColors.divider,
                    strokeWidth: 1,
                  ),
                ),
                titlesData: FlTitlesData(
                  leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (val, _) {
                        final m = DateTime.now().month - 5 + val.toInt();
                        final adjusted = ((m - 1) % 12) + 1;
                        return Text(
                          DateFormat.MMM().format(DateTime(0, adjusted)),
                          style: const TextStyle(
                              fontSize: 10, color: AppColors.textMedium),
                        );
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    color: AppColors.primary,
                    barWidth: 3,
                    dotData: FlDotData(
                      getDotPainter: (_, __, ___, ____) => FlDotCirclePainter(
                        radius: 4,
                        color: AppColors.primary,
                        strokeWidth: 2,
                        strokeColor: Colors.white,
                      ),
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      color: AppColors.primary.withValues(alpha: 0.08),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEventsSection(List<Event> events, BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Your Events',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        if (events.isEmpty)
          Center(
            child: Column(
              children: [
                const SizedBox(height: 24),
                Icon(Icons.event_note_rounded,
                    size: 56, color: AppColors.divider),
                const SizedBox(height: 12),
                const Text('No events yet. Create your first one!',
                    style: TextStyle(color: AppColors.textMedium)),
              ],
            ),
          )
        else
          ...events.map((e) => _eventRow(e, context)),
      ],
    );
  }

  Widget _eventRow(Event event, BuildContext context) {
    final isUpcoming = event.startDate.isAfter(DateTime.now());
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: isUpcoming
                ? AppColors.primary.withValues(alpha: 0.1)
                : AppColors.divider,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            Icons.event_rounded,
            color: isUpcoming ? AppColors.primary : AppColors.textLight,
          ),
        ),
        title: Text(
          event.title,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              DateFormat('d MMM yyyy').format(event.startDate),
              style: const TextStyle(fontSize: 12, color: AppColors.textMedium),
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                Icon(Icons.people_outline,
                    size: 12, color: AppColors.textLight),
                const SizedBox(width: 3),
                Text(
                  '${event.totalAttendees} attending',
                  style: const TextStyle(
                      fontSize: 11, color: AppColors.textLight),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: isUpcoming
                        ? AppColors.success.withValues(alpha: 0.1)
                        : AppColors.divider,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    isUpcoming ? 'Upcoming' : 'Past',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: isUpcoming
                          ? AppColors.success
                          : AppColors.textLight,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (val) => _handleEventAction(val, event, context),
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'view', child: Text('View Details')),
            const PopupMenuItem(value: 'edit', child: Text('Edit Event')),
            const PopupMenuItem(value: 'attendees', child: Text('Attendee List')),
            const PopupMenuItem(value: 'scan', child: Text('Scan QR')),
            const PopupMenuItem(value: 'analytics', child: Text('Analytics')),
          ],
          icon: const Icon(Icons.more_vert, color: AppColors.textMedium),
        ),
      ),
    );
  }

  void _handleEventAction(String action, Event event, BuildContext context) {
    switch (action) {
      case 'view':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => EventDetailScreen(event: event)),
        );
        break;
      case 'edit':
        Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => CreateEventScreen(editEvent: event)),
        );
        break;
      case 'scan':
        Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => QRScannerScreen(eventId: event.id)),
        );
        break;
      case 'attendees':
        Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => AttendeeListScreen(event: event)),
        );
        break;
      case 'analytics':
        Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => EventAnalyticsScreen(event: event)),
        );
        break;
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Analytics detail screen
// ─────────────────────────────────────────────────────────────────────────────
class EventAnalyticsScreen extends StatelessWidget {
  final Event event;
  const EventAnalyticsScreen({super.key, required this.event});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: Text(event.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: FutureBuilder<EventAnalytics>(
        future: EventService.getEventAnalytics(event.id),
        builder: (ctx, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final a = snap.data!;
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _statCard('Total Tickets Sold', '${a.totalTickets}',
                  Icons.confirmation_number_rounded, AppColors.primary),
              const SizedBox(height: 12),
              _statCard('Checked In', '${a.checkedIn} / ${a.totalTickets}',
                  Icons.how_to_reg_rounded, AppColors.success),
              const SizedBox(height: 12),
              _statCard('Total Revenue',
                  'GHS ${a.totalRevenue.toStringAsFixed(2)}',
                  Icons.payments_rounded, AppColors.gold),
              const SizedBox(height: 20),
              if (a.ticketsByType.isNotEmpty) ...[
                const Text('Tickets by Type',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                ...a.ticketsByType.entries.map((e) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(e.key,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600)),
                            ),
                            Text(
                              '${e.value} sold',
                              style: const TextStyle(
                                  color: AppColors.textMedium, fontSize: 13),
                            ),
                            const SizedBox(width: 16),
                            Text(
                              'GHS ${(a.revenueByType[e.key] ?? 0).toStringAsFixed(0)}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary),
                            ),
                          ],
                        ),
                      ),
                    )),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _statCard(
      String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: const TextStyle(
                      fontSize: 13, color: AppColors.textMedium)),
              Text(value,
                  style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark)),
            ],
          ),
        ],
      ),
    );
  }
}
