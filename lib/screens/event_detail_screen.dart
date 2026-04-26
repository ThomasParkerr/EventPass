import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' as l2;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/event.dart';
import '../state/app_state.dart';
import '../services/event_service.dart';
import '../services/payment_service.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';
import 'ticket_screen.dart';

class EventDetailScreen extends StatefulWidget {
  final Event event;
  const EventDetailScreen({super.key, required this.event});

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  bool _descExpanded = false;

  @override
  Widget build(BuildContext context) {
    final event = widget.event;
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: CustomScrollView(
        slivers: [
          _buildHeroAppBar(event),
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildEventInfo(event),
                _buildOrganizerRow(event),
                const Divider(height: 1, color: AppColors.divider),
                _buildDescription(event),
                const Divider(height: 1, color: AppColors.divider),
                _buildMap(event),
                const Divider(height: 1, color: AppColors.divider),
                _buildTicketSection(event),
                const SizedBox(height: 120),
              ],
            ),
          ),
        ],
      ),
      bottomSheet: _buildPurchaseBar(event),
    );
  }

  Widget _buildHeroAppBar(Event event) {
    return SliverAppBar(
      expandedHeight: 260,
      pinned: true,
      backgroundColor: AppColors.primary,
      flexibleSpace: FlexibleSpaceBar(
        background: event.imageUrl != null
            ? CachedNetworkImage(
                imageUrl: event.imageUrl!,
                fit: BoxFit.cover,
                placeholder: (_, __) => _imagePlaceholder(event),
                errorWidget: (_, __, ___) => _imagePlaceholder(event),
              )
            : _imagePlaceholder(event),
      ),
    );
  }

  Widget _imagePlaceholder(Event event) {
    return Container(
      color: AppColors.primary.withValues(alpha: 0.2),
      child: const Center(
        child: Icon(Icons.event_rounded, size: 60, color: AppColors.primary),
      ),
    );
  }

  Widget _buildEventInfo(Event event) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _categoryChip(event),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: event.isFree
                      ? AppColors.success.withValues(alpha: 0.12)
                      : AppColors.gold.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  event.formattedPrice,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: event.isFree ? AppColors.success : AppColors.goldDark,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            event.title,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 12),
          _infoTile(
            icon: Icons.calendar_month_outlined,
            color: AppColors.primary,
            title: DateFormat('EEEE, d MMMM yyyy').format(event.startDate),
            subtitle:
                '${DateFormat('h:mm a').format(event.startDate)} – ${DateFormat('h:mm a').format(event.endDate)}',
          ),
          const SizedBox(height: 10),
          _infoTile(
            icon: Icons.location_on_outlined,
            color: AppColors.red,
            title: event.location,
            subtitle: event.locationDetail,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(Icons.people_outline, size: 16, color: AppColors.textMedium),
              const SizedBox(width: 6),
              Text(
                '${event.totalAttendees} attending',
                style: const TextStyle(color: AppColors.textMedium, fontSize: 13),
              ),
              if (event.rating > 0) ...[
                const Spacer(),
                Icon(Icons.star_rounded, size: 16, color: AppColors.gold),
                const SizedBox(width: 4),
                Text(
                  '${event.rating.toStringAsFixed(1)} (${event.reviewCount})',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOrganizerRow(Event event) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: AppColors.primary.withValues(alpha: 0.15),
            child: Text(
              event.organizerName.isNotEmpty
                  ? event.organizerName[0].toUpperCase()
                  : 'O',
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Organized by',
                style: TextStyle(fontSize: 11, color: AppColors.textMedium),
              ),
              Text(
                event.organizerName,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
            ],
          ),
          const Spacer(),
          TextButton(
            onPressed: () {},
            child: const Text('Follow'),
          ),
        ],
      ),
    );
  }

  Widget _buildDescription(Event event) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'About',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          AnimatedCrossFade(
            firstChild: Text(
              event.description,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textMedium,
                height: 1.5,
                fontSize: 14,
              ),
            ),
            secondChild: Text(
              event.description,
              style: const TextStyle(
                color: AppColors.textMedium,
                height: 1.5,
                fontSize: 14,
              ),
            ),
            crossFadeState: _descExpanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 200),
          ),
          if (event.description.length > 150)
            TextButton(
              onPressed: () => setState(() => _descExpanded = !_descExpanded),
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                _descExpanded ? 'Show less' : 'Read more',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMap(Event event) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Location',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              height: 180,
              child: FlutterMap(
                options: MapOptions(
                  initialCenter: l2.LatLng(event.latitude, event.longitude),
                  initialZoom: 15,
                  interactionOptions: const InteractionOptions(flags: InteractiveFlag.all),
                ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.event_pass_events',
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: l2.LatLng(event.latitude, event.longitude),
                        width: 40,
                        height: 40,
                        child: const Icon(Icons.location_on,
                            color: AppColors.error, size: 40),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.location_on, size: 14, color: AppColors.red),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  event.location,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMedium,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTicketSection(Event event) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Ticket Types',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          ...event.ticketTypes.map((type) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            type.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          if (type.description != null)
                            Text(
                              type.description!,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textMedium,
                              ),
                            ),
                          Text(
                            '${type.available} available',
                            style: TextStyle(
                              fontSize: 11,
                              color: type.available < 10
                                  ? AppColors.error
                                  : AppColors.textLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      type.isFree
                          ? 'Free'
                          : 'GHS ${type.price.toStringAsFixed(0)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }

  Widget _buildPurchaseBar(Event event) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'From',
                style:
                    TextStyle(fontSize: 11, color: AppColors.textMedium),
              ),
              Text(
                event.formattedPrice,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: ElevatedButton(
              onPressed: () => _startPurchase(event),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(event.isFree ? 'Get Free Ticket' : 'Buy Tickets'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _categoryChip(Event event) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        event.categoryLabel,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: AppColors.primary,
        ),
      ),
    );
  }

  Widget _infoTile({
    required IconData icon,
    required Color color,
    required String title,
    String? subtitle,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 18, color: color),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textDark,
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMedium,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  void _startPurchase(Event event) {
    final state = Provider.of<AppState>(context, listen: false);
    if (!state.isLoggedIn) {
      Navigator.pushNamed(context, '/login');
      return;
    }
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _PurchaseSheet(event: event, state: state),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Purchase flow bottom sheet
// ─────────────────────────────────────────────────────────────────────────────
class _PurchaseSheet extends StatefulWidget {
  final Event event;
  final AppState state;
  const _PurchaseSheet({required this.event, required this.state});

  @override
  State<_PurchaseSheet> createState() => _PurchaseSheetState();
}

class _PurchaseSheetState extends State<_PurchaseSheet> {
  TicketType? _selected;
  String _payMethod = 'mtn_momo';
  final _phoneCtrl = TextEditingController();
  final _voucherCtrl = TextEditingController();
  bool _processing = false;

  @override
  void initState() {
    super.initState();
    _selected = widget.event.ticketTypes.firstWhere(
      (t) => t.isAvailable,
      orElse: () => widget.event.ticketTypes.first,
    );
    _phoneCtrl.text = widget.state.currentUser?.phone ?? '';
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _voucherCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isFree = _selected?.isFree ?? true;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Get Your Tickets',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),

            // Ticket type selector
            const Text('Select Ticket', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            ...widget.event.ticketTypes.where((t) => t.isAvailable).map((type) {
              final sel = _selected?.id == type.id;
              return GestureDetector(
                onTap: () => setState(() => _selected = type),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: sel ? AppColors.primary.withValues(alpha: 0.08) : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: sel ? AppColors.primary : AppColors.divider,
                      width: sel ? 2 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        sel ? Icons.radio_button_checked : Icons.radio_button_off,
                        color: sel ? AppColors.primary : AppColors.textLight,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          type.name,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: sel ? AppColors.primary : AppColors.textDark,
                          ),
                        ),
                      ),
                      Text(
                        type.isFree
                            ? 'Free'
                            : 'GHS ${type.price.toStringAsFixed(0)}',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: sel ? AppColors.primary : AppColors.textDark,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),

            if (!isFree) ...[
              const SizedBox(height: 16),
              const Text('Payment Method',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              _payMethodRow(),
              const SizedBox(height: 12),
              TextField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Mobile Money Number',
                  hintText: '0244 XXX XXX',
                  prefixIcon: Icon(Icons.phone_android),
                ),
              ),
              if (_payMethod == 'vodafone_cash') ...[
                const SizedBox(height: 10),
                TextField(
                  controller: _voucherCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Vodafone Cash Voucher Code',
                    prefixIcon: Icon(Icons.pin),
                  ),
                ),
              ],
            ],

            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _processing ? null : _purchase,
                child: _processing
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(isFree ? 'Confirm Free Ticket' : 'Pay Now'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _payMethodRow() {
    return Row(
      children: [
        _payChip('mtn_momo', 'MTN MoMo', const Color(0xFFFCD116)),
        const SizedBox(width: 8),
        _payChip('vodafone_cash', 'Vodafone', const Color(0xFFE60000)),
        const SizedBox(width: 8),
        _payChip('airteltigo', 'AirtelTigo', const Color(0xFF00A0DC)),
      ],
    );
  }

  Widget _payChip(String val, String label, Color color) {
    final sel = _payMethod == val;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _payMethod = val),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: sel ? color.withValues(alpha: 0.15) : Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: sel ? color : AppColors.divider,
              width: sel ? 2 : 1,
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: sel ? color : AppColors.textMedium,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _purchase() async {
    if (_selected == null) return;
    setState(() => _processing = true);

    try {
      PaymentResult? result;
      final user = widget.state.currentUser!;

      if (!_selected!.isFree) {
        switch (_payMethod) {
          case 'mtn_momo':
            result = await GhanaPaymentService.requestMtnMomoPay(
              amountGhs: _selected!.price,
              customerPhone: _phoneCtrl.text,
              customerName: user.fullName,
              description: 'Ticket: ${widget.event.title}',
            );
            break;
          case 'vodafone_cash':
            result = await GhanaPaymentService.requestVodafoneCashPay(
              amountGhs: _selected!.price,
              customerPhone: _phoneCtrl.text,
              customerName: user.fullName,
              description: 'Ticket: ${widget.event.title}',
              voucherCode: _voucherCtrl.text,
            );
            break;
          case 'airteltigo':
            result = await GhanaPaymentService.requestAirteltigoPay(
              amountGhs: _selected!.price,
              customerPhone: _phoneCtrl.text,
              customerName: user.fullName,
              description: 'Ticket: ${widget.event.title}',
            );
            break;
        }
        if (result == null || !result.success) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(result?.errorMessage ?? 'Payment failed'),
                backgroundColor: AppColors.error,
              ),
            );
          }
          return;
        }
      }

      final ticket = await EventService.purchaseTicket(
        eventId: widget.event.id,
        ticketTypeId: _selected!.id,
        userId: user.uid,
        userName: user.fullName,
        userEmail: user.email,
        userPhone: _phoneCtrl.text.isNotEmpty ? _phoneCtrl.text : user.phone,
        paymentRef: result?.reference ?? 'FREE-${DateTime.now().millisecondsSinceEpoch}',
        paymentMethod: _selected!.isFree ? 'free' : _payMethod,
      );

      if (ticket != null) {
        // Send SMS & schedule reminder
        await NotificationService.sendTicketConfirmationSms(ticket);
        await NotificationService.scheduleEventReminder(ticket: ticket);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Ticket Confirmed! SMS Confirmation Sent.'),
              backgroundColor: AppColors.success,
            ),
          );
          Navigator.pop(context);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => TicketScreen(ticket: ticket),
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Could not create ticket. Please try again.'),
              backgroundColor: AppColors.error,
            ),
          );
        }
      }
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }
}
