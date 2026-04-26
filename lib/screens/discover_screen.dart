import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/event.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/event_card.dart';
import 'event_detail_screen.dart';

const _ghCities = ['All', 'Accra', 'Kumasi', 'Tamale', 'Takoradi', 'Cape Coast', 'Sunyani'];

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final _searchController = TextEditingController();

  static const _categories = [
    (EventCategory.concerts, Icons.music_note_rounded, 'Concerts'),
    (EventCategory.campus, Icons.school_rounded, 'Campus'),
    (EventCategory.conferences, Icons.people_rounded, 'Conferences'),
    (EventCategory.festivals, Icons.celebration_rounded, 'Festivals'),
    (EventCategory.sports, Icons.sports_soccer_rounded, 'Sports'),
    (EventCategory.arts, Icons.palette_rounded, 'Arts'),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(state),
            _buildSearch(state),
            _buildCitySelector(state),
            _buildCategoryRow(state),
            Expanded(child: _buildEventList(state)),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(AppState state) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Discover Events 🎉',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              Text(
                'What\'s happening in ${state.selectedCity}',
                style: const TextStyle(
                  color: AppColors.textMedium,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const Spacer(),
          IconButton(
            icon: const Icon(Icons.tune_rounded),
            onPressed: () => _showFilterSheet(context, state),
            style: IconButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearch(AppState state) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: TextField(
        controller: _searchController,
        onChanged: (v) => state.updateFilters(search: v),
        decoration: InputDecoration(
          hintText: 'Search events, artists, venues...',
          prefixIcon: const Icon(Icons.search, color: AppColors.textMedium),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    state.updateFilters(search: '');
                  },
                )
              : null,
        ),
      ),
    );
  }

  Widget _buildCitySelector(AppState state) {
    return SizedBox(
      height: 36,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _ghCities.length,
        itemBuilder: (_, i) {
          final city = _ghCities[i];
          final selected = state.selectedCity == city ||
              (city == 'All' && state.selectedCity == 'All');
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(city),
              selected: selected,
              onSelected: (_) => state.updateFilters(city: city),
              selectedColor: AppColors.primary,
              labelStyle: TextStyle(
                color: selected ? Colors.white : AppColors.textMedium,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
              backgroundColor: Colors.white,
            ),
          );
        },
      ),
    );
  }

  Widget _buildCategoryRow(AppState state) {
    return SizedBox(
      height: 80,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          _categoryItem(
            icon: Icons.apps_rounded,
            label: 'All',
            color: AppColors.primary,
            selected: state.selectedCategory == null,
            onTap: () => state.updateFilters(clearCategory: true),
          ),
          ..._categories.map((c) => _categoryItem(
                icon: c.$2,
                label: c.$3,
                color: _categoryColor(c.$1),
                selected: state.selectedCategory == c.$1,
                onTap: () => state.updateFilters(category: c.$1),
              )),
        ],
      ),
    );
  }

  Widget _categoryItem({
    required IconData icon,
    required String label,
    required Color color,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(right: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? color : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? color : AppColors.divider,
            width: selected ? 0 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon,
                size: 16, color: selected ? Colors.white : color),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : AppColors.textDark,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEventList(AppState state) {
    final events = state.discoveredEvents;
    if (events.isEmpty) {
      return _emptyState(state);
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
      itemCount: events.length,
      itemBuilder: (_, i) => EventCard(
        event: events[i],
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => EventDetailScreen(event: events[i]),
          ),
        ),
      ),
    );
  }

  Widget _emptyState(AppState state) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.event_busy_rounded, size: 72, color: AppColors.divider),
          const SizedBox(height: 16),
          const Text(
            'No events available',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 8),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 40),
            child: Text(
              'Try adjusting your search, city, or category filters to find more events.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textMedium, height: 1.5),
            ),
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: () {
              _searchController.clear();
              state.updateFilters(
                city: 'All',
                clearCategory: true,
                search: '',
                price: null,
              );
            },
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Reset all filters'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.primary),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),
    );
  }


  Color _categoryColor(EventCategory cat) {
    switch (cat) {
      case EventCategory.concerts: return AppColors.concerts;
      case EventCategory.campus: return AppColors.campus;
      case EventCategory.conferences: return AppColors.conferences;
      case EventCategory.festivals: return AppColors.festivals;
      case EventCategory.sports: return AppColors.sports;
      case EventCategory.arts: return AppColors.arts;
      default: return AppColors.primary;
    }
  }

  void _showFilterSheet(BuildContext context, AppState state) {
    double tempMaxPrice = state.maxPrice ?? 500;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Filter Events',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 16),
              const Text('Max Price (GHS)',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              Slider(
                value: tempMaxPrice,
                min: 0,
                max: 500,
                divisions: 50,
                label: tempMaxPrice == 500 ? 'Any' : 'GHS ${tempMaxPrice.toInt()}',
                activeColor: AppColors.primary,
                onChanged: (v) => setModalState(() => tempMaxPrice = v),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    state.updateFilters(
                      price: tempMaxPrice < 500 ? tempMaxPrice : null,
                    );
                    Navigator.pop(ctx);
                  },
                  child: const Text('Apply Filters'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
