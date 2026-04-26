import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:intl/intl.dart';
import '../models/ticket.dart';
import '../theme/app_theme.dart';

class TicketQRCard extends StatelessWidget {
  final Ticket ticket;

  const TicketQRCard({super.key, required this.ticket});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: ClipPath(
        clipper: TicketClipper(),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            children: [
              // Header
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.primary, AppColors.primaryLight],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.confirmation_number_rounded,
                        color: Colors.white, size: 22),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ticket.eventTitle,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            ticket.ticketTypeName,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _statusBadge(),
                  ],
                ),
              ),

              // QR Code
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: ticket.isUsed
                    ? _usedOverlay()
                    : Column(
                        children: [
                          QrImageView(
                            data: ticket.qrData ?? ticket.id,
                            version: QrVersions.auto,
                            size: 160,
                            eyeStyle: const QrEyeStyle(
                              eyeShape: QrEyeShape.square,
                              color: AppColors.primary,
                            ),
                            dataModuleStyle: const QrDataModuleStyle(
                              dataModuleShape: QrDataModuleShape.square,
                              color: AppColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'REF: ${ticket.id.substring(0, 8).toUpperCase()}',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.5,
                              color: AppColors.textLight,
                            ),
                          ),
                        ],
                      ),
              ),

              // Divider with dashes
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: CustomPaint(
                  painter: _DashedLinePainter(),
                  child: const SizedBox(height: 1, width: double.infinity),
                ),
              ),

              // Ticket details
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    _detailRow('Date',
                        DateFormat('EEE, d MMM yyyy').format(ticket.eventDate)),
                    const SizedBox(height: 8),
                    _detailRow('Time',
                        DateFormat('h:mm a').format(ticket.eventDate)),
                    const SizedBox(height: 8),
                    _detailRow('Location', ticket.eventLocation),
                    const SizedBox(height: 8),
                    _detailRow('Attendee', ticket.userName),
                    const SizedBox(height: 8),
                    _detailRow('Price', ticket.formattedPrice),
                  ],
                ),
              ),

              // Payment method badge
              Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: _paymentMethodBadge(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusBadge() {
    final isUsed = ticket.isUsed;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isUsed
            ? Colors.white.withValues(alpha: 0.2)
            : Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        isUsed ? 'USED' : 'VALID',
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w900,
          color: isUsed ? Colors.white : AppColors.primary,
        ),
      ),
    );
  }

  Widget _usedOverlay() {
    return Stack(
      alignment: Alignment.center,
      children: [
        Opacity(
          opacity: 0.2,
          child: QrImageView(
            data: ticket.qrData ?? ticket.id,
            version: QrVersions.auto,
            size: 160,
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.error.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Text(
            'CHECKED IN',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w900,
              letterSpacing: 2,
            ),
          ),
        ),
      ],
    );
  }

  Widget _detailRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 80,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textMedium,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textDark,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _paymentMethodBadge() {
    String label;
    Color color;
    IconData icon;

    switch (ticket.paymentMethod) {
      case 'mtn_momo':
        label = 'MTN MoMo';
        color = const Color(0xFFFCD116);
        icon = Icons.phone_android;
        break;
      case 'vodafone_cash':
        label = 'Vodafone Cash';
        color = const Color(0xFFE60000);
        icon = Icons.phone_android;
        break;
      case 'airteltigo':
        label = 'AirtelTigo Money';
        color = const Color(0xFF00A0DC);
        icon = Icons.phone_android;
        break;
      case 'paystack':
        label = 'Card (Paystack)';
        color = AppColors.primary;
        icon = Icons.credit_card;
        break;
      default:
        label = 'Free Ticket';
        color = AppColors.success;
        icon = Icons.check_circle_outline;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: color,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class TicketClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    Path path = Path();
    const radius = 16.0;
    const cutoutRadius = 12.0;
    // Find the dash line vertical position (Header is ~65px, QR is ~210px)
    // We'll put it at the divider line roughly
    const cutoutY = 304.0; 

    path.lineTo(0, radius);
    path.quadraticBezierTo(0, 0, radius, 0);
    path.lineTo(size.width - radius, 0);
    path.quadraticBezierTo(size.width, 0, size.width, radius);
    
    // Right side cutout
    path.lineTo(size.width, cutoutY - cutoutRadius);
    path.arcToPoint(
      Offset(size.width, cutoutY + cutoutRadius),
      radius: const Radius.circular(cutoutRadius),
      clockwise: false,
    );

    path.lineTo(size.width, size.height - radius);
    path.quadraticBezierTo(size.width, size.height, size.width - radius, size.height);
    path.lineTo(radius, size.height);
    path.quadraticBezierTo(0, size.height, 0, size.height - radius);
    
    // Left side cutout
    path.lineTo(0, cutoutY + cutoutRadius);
    path.arcToPoint(
      Offset(0, cutoutY - cutoutRadius),
      radius: const Radius.circular(cutoutRadius),
      clockwise: false,
    );
    
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}

class _DashedLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.divider
      ..strokeWidth = 1.5;
    const dashWidth = 5.0;
    const dashSpace = 4.0;
    double x = 0;
    while (x < size.width) {
      canvas.drawLine(Offset(x, 0), Offset(x + dashWidth, 0), paint);
      x += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(_) => false;
}

