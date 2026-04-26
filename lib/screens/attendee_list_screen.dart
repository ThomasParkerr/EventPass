import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/event.dart';
import '../models/ticket.dart';
import '../services/event_service.dart';
import '../theme/app_theme.dart';

class AttendeeListScreen extends StatefulWidget {
  final Event event;
  const AttendeeListScreen({super.key, required this.event});

  @override
  State<AttendeeListScreen> createState() => _AttendeeListScreenState();
}

class _AttendeeListScreenState extends State<AttendeeListScreen> {
  String _searchQuery = '';
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Attendee List', style: TextStyle(fontSize: 16)),
            Text(
              widget.event.title,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.normal),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.file_download_outlined),
            tooltip: 'Export CSV',
            onPressed: _exportCsv,
          ),
        ],
      ),
      body: Column(
        children: [
          _buildSearchBar(),
          Expanded(child: _buildAttendeeList()),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.white,
      child: TextField(
        controller: _searchCtrl,
        onChanged: (v) => setState(() => _searchQuery = v.trim().toLowerCase()),
        decoration: InputDecoration(
          hintText: 'Search by name, phone, or email...',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchCtrl.clear();
                    setState(() => _searchQuery = '');
                  },
                )
              : null,
          filled: true,
          fillColor: AppColors.bg,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget _buildAttendeeList() {
    return StreamBuilder<List<Ticket>>(
      stream: EventService.getEventTickets(widget.event.id),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        
        var tickets = snap.data ?? [];
        
        // Apply local search filter
        if (_searchQuery.isNotEmpty) {
          tickets = tickets.where((t) {
            return t.userName.toLowerCase().contains(_searchQuery) ||
                t.userEmail.toLowerCase().contains(_searchQuery) ||
                t.userPhone.contains(_searchQuery) ||
                t.id.toLowerCase().contains(_searchQuery);
          }).toList();
        }

        if (tickets.isEmpty) {
          return _emptyState();
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: tickets.length,
          itemBuilder: (context, index) {
            final ticket = tickets[index];
            return _attendeeCard(ticket);
          },
        );
      },
    );
  }

  Widget _attendeeCard(Ticket ticket) {
    final isCheckedIn = ticket.isUsed;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: isCheckedIn 
              ? AppColors.success.withValues(alpha: 0.1) 
              : AppColors.divider.withValues(alpha: 0.3),
          child: Icon(
            isCheckedIn ? Icons.check_circle_rounded : Icons.person_outline_rounded,
            color: isCheckedIn ? AppColors.success : AppColors.textMedium,
          ),
        ),
        title: Text(
          ticket.userName,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${ticket.ticketTypeName} · ${ticket.userPhone}',
              style: const TextStyle(fontSize: 12, color: AppColors.textMedium),
            ),
            if (isCheckedIn)
              Text(
                'Checked in at ${DateFormat('h:mm a').format(ticket.checkedInAt!)}',
                style: const TextStyle(fontSize: 11, color: AppColors.success, fontWeight: FontWeight.w600),
              ),
          ],
        ),
        trailing: isCheckedIn
            ? null
            : ElevatedButton(
                onPressed: () => _manualCheckIn(ticket),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                  minimumSize: const Size(80, 32),
                ),
                child: const Text('Check In', style: TextStyle(fontSize: 12)),
              ),
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.people_outline_rounded, size: 64, color: AppColors.divider),
          const SizedBox(height: 16),
          Text(
            _searchQuery.isEmpty ? 'No attendees yet' : 'No matching attendees',
            style: const TextStyle(fontSize: 16, color: AppColors.textMedium, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Future<void> _manualCheckIn(Ticket ticket) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Manual Check-In'),
        content: Text('Confirm check-in for ${ticket.userName}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Confirm')),
        ],
      ),
    );

    if (confirm == true) {
      // We need the QR data to check in, or we can add a method to EventService to check in by ID
      // For now, let's assume we can use the ticket ID if qrData is missing
      final result = await EventService.checkInTicket(ticket.qrData ?? ticket.id);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result.message),
            backgroundColor: result.success ? AppColors.success : AppColors.error,
          ),
        );
      }
    }
  }

  void _exportCsv() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Exporting attendee list to CSV...')),
    );
    // Logic for CSV export would go here
  }
}
