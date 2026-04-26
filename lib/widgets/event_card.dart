import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import '../models/event.dart';
import '../theme/app_theme.dart';

class EventCard extends StatelessWidget {
  final Event event;
  final VoidCallback onTap;
  final bool compact;

  const EventCard({
    super.key,
    required this.event,
    required this.onTap,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.07),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildImage(),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _categoryChip(),
                      const Spacer(),
                      _priceTag(),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    event.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  _infoRow(
                    Icons.calendar_today_outlined,
                    DateFormat('EEE, d MMM yyyy · h:mm a').format(event.startDate),
                  ),
                  const SizedBox(height: 4),
                  _infoRow(Icons.location_on_outlined, event.location),
                  if (!compact) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.people_outline,
                            size: 14, color: AppColors.textMedium),
                        const SizedBox(width: 4),
                        Text(
                          '${event.totalAttendees} attending',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textMedium,
                          ),
                        ),
                        if (event.rating > 0) ...[
                          const Spacer(),
                          Icon(Icons.star_rounded,
                              size: 14, color: AppColors.gold),
                          const SizedBox(width: 2),
                          Text(
                            event.rating.toStringAsFixed(1),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textDark,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImage() {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      child: event.imageUrl != null
          ? CachedNetworkImage(
              imageUrl: event.imageUrl!,
              height: compact ? 140 : 180,
              width: double.infinity,
              fit: BoxFit.cover,
              placeholder: (_, __) => _imagePlaceholder(),
              errorWidget: (_, __, ___) => _imagePlaceholder(),
            )
          : _imagePlaceholder(),
    );
  }

  Widget _imagePlaceholder() {
    final color = _categoryColor();
    return Container(
      height: compact ? 140 : 180,
      width: double.infinity,
      color: color.withValues(alpha: 0.15),
      child: Icon(_categoryIcon(), size: 48, color: color.withValues(alpha: 0.6)),
    );
  }

  Widget _categoryChip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: _categoryColor().withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        event.categoryLabel,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: _categoryColor(),
        ),
      ),
    );
  }

  Widget _priceTag() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: event.isFree
            ? AppColors.success.withValues(alpha: 0.12)
            : AppColors.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        event.formattedPrice,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: event.isFree ? AppColors.success : AppColors.primary,
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 13, color: AppColors.textMedium),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 12, color: AppColors.textMedium),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Color _categoryColor() {
    switch (event.category) {
      case EventCategory.concerts:
        return AppColors.concerts;
      case EventCategory.campus:
        return AppColors.campus;
      case EventCategory.conferences:
        return AppColors.conferences;
      case EventCategory.festivals:
        return AppColors.festivals;
      case EventCategory.sports:
        return AppColors.sports;
      case EventCategory.arts:
        return AppColors.arts;
      default:
        return AppColors.primary;
    }
  }

  IconData _categoryIcon() {
    switch (event.category) {
      case EventCategory.concerts:
        return Icons.music_note_rounded;
      case EventCategory.campus:
        return Icons.school_rounded;
      case EventCategory.conferences:
        return Icons.people_rounded;
      case EventCategory.festivals:
        return Icons.celebration_rounded;
      case EventCategory.sports:
        return Icons.sports_soccer_rounded;
      case EventCategory.arts:
        return Icons.palette_rounded;
      default:
        return Icons.event_rounded;
    }
  }
}
