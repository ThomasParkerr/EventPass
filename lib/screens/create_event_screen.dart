import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' as l2;
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../models/event.dart';
import '../services/event_service.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

class CreateEventScreen extends StatefulWidget {
  final Event? editEvent;
  const CreateEventScreen({super.key, this.editEvent});

  @override
  State<CreateEventScreen> createState() => _CreateEventScreenState();
}

class _CreateEventScreenState extends State<CreateEventScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _locationDetailCtrl = TextEditingController();

  EventCategory _category = EventCategory.concerts;
  String _city = 'Accra';
  DateTime _startDate = DateTime.now().add(const Duration(days: 7));
  DateTime _endDate =
      DateTime.now().add(const Duration(days: 7, hours: 3));
  double _lat = 5.6037;
  double _lng = -0.1870;
  List<TicketType> _ticketTypes = [];
  File? _imageFile;
  bool _saving = false;
  final MapController _mapController = MapController();

  bool get _isEditing => widget.editEvent != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) _prefill(widget.editEvent!);
    _detectLocation();
  }

  void _prefill(Event e) {
    _titleCtrl.text = e.title;
    _descCtrl.text = e.description;
    _locationCtrl.text = e.location;
    _locationDetailCtrl.text = e.locationDetail ?? '';
    _category = e.category;
    _city = e.city;
    _startDate = e.startDate;
    _endDate = e.endDate;
    _lat = e.latitude;
    _lng = e.longitude;
    _ticketTypes = List.from(e.ticketTypes);
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _locationCtrl.dispose();
    _locationDetailCtrl.dispose();
    super.dispose();
  }

  Future<void> _detectLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return;
      }
      
      if (permission == LocationPermission.deniedForever) return;

      final pos = await Geolocator.getCurrentPosition();
      if (mounted) {
        setState(() {
          _lat = pos.latitude;
          _lng = pos.longitude;
        });
        _mapController.move(l2.LatLng(pos.latitude, pos.longitude), 14);
      }
    } catch (e) {
      debugPrint('Location detection error: $e');
    }
  }

  Future<void> _reverseGeocode(double lat, double lng) async {
    // Geocoding package doesn't support Web (requires native Android/iOS)
    if (kIsWeb) return;
    
    try {
      final places = await placemarkFromCoordinates(lat, lng);
      if (places.isNotEmpty && _locationCtrl.text.isEmpty) {
        final p = places.first;
        if (mounted) {
          setState(() {
            _locationCtrl.text = '${p.name ?? ''}, ${p.locality ?? ''}, Ghana';
          });
        _mapController.move(l2.LatLng(lat, lng), 14);
        }
      }
    } catch (e) {
      debugPrint('Geocoding error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    if (!state.isOrganizer) {
      return const Scaffold(
        body: Center(child: Text('Access Denied. Organizer role required.')),
      );
    }
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Event' : 'Create Event'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: const Text(
              'Publish',
              style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 15),
            ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _buildImagePicker(),
            const SizedBox(height: 20),
            _sectionLabel('Basic Info'),
            _buildTextField(_titleCtrl, 'Event Title', required: true),
            const SizedBox(height: 12),
            _buildCategoryDropdown(),
            const SizedBox(height: 12),
            _buildCityDropdown(),
            const SizedBox(height: 20),
            _sectionLabel('Description'),
            _buildTextField(_descCtrl, 'Describe your event...',
                required: true, maxLines: 4),
            const SizedBox(height: 20),
            _sectionLabel('Date & Time'),
            _buildDateRow(),
            const SizedBox(height: 20),
            _sectionLabel('Location'),
            _buildTextField(_locationCtrl, 'Venue / Place Name',
                required: true),
            const SizedBox(height: 10),
            _buildTextField(
                _locationDetailCtrl, 'Additional directions (optional)'),
            const SizedBox(height: 10),
            _buildMapPicker(),
            const SizedBox(height: 20),
            _sectionLabel('Ticket Types'),
            _buildTicketTypeList(),
            TextButton.icon(
              onPressed: _addTicketType,
              icon: const Icon(Icons.add),
              label: const Text('Add Ticket Type'),
              style: TextButton.styleFrom(foregroundColor: AppColors.primary),
            ),
            const SizedBox(height: 30),
            ElevatedButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : Text(_isEditing ? 'Save Changes' : 'Publish Event'),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildImagePicker() {
    return GestureDetector(
      onTap: _pickImage,
      child: Container(
        height: 180,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: AppColors.divider, style: BorderStyle.solid),
          image: _imageFile != null
              ? DecorationImage(
                  image: kIsWeb 
                    ? NetworkImage(_imageFile!.path) 
                    : FileImage(_imageFile!) as ImageProvider, 
                  fit: BoxFit.cover)
              : null,
        ),
        child: _imageFile == null
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_photo_alternate_outlined,
                      size: 48, color: AppColors.primary.withValues(alpha: 0.5)),
                  const SizedBox(height: 8),
                  const Text(
                    'Add Event Cover Image',
                    style: TextStyle(color: AppColors.textMedium),
                  ),
                ],
              )
            : Align(
                alignment: Alignment.bottomRight,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: CircleAvatar(
                    backgroundColor: Colors.black54,
                    radius: 18,
                    child: IconButton(
                      icon: const Icon(Icons.edit,
                          color: Colors.white, size: 16),
                      onPressed: _pickImage,
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildCategoryDropdown() {
    return DropdownButtonFormField<EventCategory>(
      initialValue: _category,
      decoration: const InputDecoration(
        labelText: 'Category',
        prefixIcon: Icon(Icons.category_outlined),
      ),
      items: EventCategory.values
          .map((c) => DropdownMenuItem(
                value: c,
                child: Text(c.name[0].toUpperCase() + c.name.substring(1)),
              ))
          .toList(),
      onChanged: (v) => setState(() => _category = v!),
    );
  }

  Widget _buildCityDropdown() {
    const cities = [
      'Accra', 'Kumasi', 'Tamale', 'Takoradi', 'Cape Coast', 'Sunyani', 'Other'
    ];
    return DropdownButtonFormField<String>(
      initialValue: _city,
      decoration: const InputDecoration(
        labelText: 'City',
        prefixIcon: Icon(Icons.location_city_outlined),
      ),
      items: cities
          .map((c) => DropdownMenuItem(value: c, child: Text(c)))
          .toList(),
      onChanged: (v) => setState(() => _city = v!),
    );
  }

  Widget _buildDateRow() {
    return Row(
      children: [
        Expanded(
          child: _dateButton(
            label: 'Start',
            date: _startDate,
            onTap: () async {
              final d = await _pickDateTime(_startDate);
              if (d != null) setState(() => _startDate = d);
            },
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _dateButton(
            label: 'End',
            date: _endDate,
            onTap: () async {
              final d = await _pickDateTime(_endDate);
              if (d != null) setState(() => _endDate = d);
            },
          ),
        ),
      ],
    );
  }

  Widget _dateButton(
      {required String label,
      required DateTime date,
      required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.divider),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(
                    fontSize: 11, color: AppColors.textMedium)),
            const SizedBox(height: 4),
            Text(
              DateFormat('d MMM yyyy').format(date),
              style: const TextStyle(
                  fontWeight: FontWeight.w700, fontSize: 13),
            ),
            Text(
              DateFormat('h:mm a').format(date),
              style: const TextStyle(
                  fontSize: 12, color: AppColors.textMedium),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMapPicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Pin Event Location',
            style: TextStyle(
                fontWeight: FontWeight.w600, color: AppColors.textMedium)),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            height: 160,
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: l2.LatLng(_lat, _lng),
                initialZoom: 14,
                onTap: (tapPosition, point) {
                  setState(() {
                    _lat = point.latitude;
                    _lng = point.longitude;
                  });
                  _reverseGeocode(point.latitude, point.longitude);
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.event_pass_events',
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: l2.LatLng(_lat, _lng),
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
        const SizedBox(height: 4),
        const Text(
          'Tap map to set exact location',
          style: TextStyle(fontSize: 11, color: AppColors.textLight),
        ),
      ],
    );
  }

  Widget _buildTicketTypeList() {
    if (_ticketTypes.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Text(
          'Add at least one ticket type',
          style: TextStyle(color: AppColors.textLight, fontSize: 13),
        ),
      );
    }
    return Column(
      children: _ticketTypes
          .asMap()
          .entries
          .map((entry) => _ticketTypeRow(entry.key, entry.value))
          .toList(),
    );
  }

  Widget _ticketTypeRow(int index, TicketType type) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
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
                Text(type.name,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(
                  type.isFree
                      ? 'Free · ${type.totalQuantity} tickets'
                      : 'GHS ${type.price.toStringAsFixed(0)} · ${type.totalQuantity} tickets',
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textMedium),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.edit_outlined,
                size: 18, color: AppColors.textMedium),
            onPressed: () => _editTicketType(index, type),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline,
                size: 18, color: AppColors.error),
            onPressed: () =>
                setState(() => _ticketTypes.removeAt(index)),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(TextEditingController ctrl, String hint,
      {bool required = false, int maxLines = 1}) {
    return TextFormField(
      controller: ctrl,
      maxLines: maxLines,
      decoration: InputDecoration(hintText: hint),
      validator: required
          ? (v) => v == null || v.trim().isEmpty ? 'Required' : null
          : null,
    );
  }

  Widget _sectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppColors.textDark),
      ),
    );
  }

  Future<DateTime?> _pickDateTime(DateTime initial) async {
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
    );
    if (date == null) return null;
    if (!mounted) return null;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null) return null;
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();
      final xFile =
          await picker.pickImage(source: ImageSource.gallery, imageQuality: 75);
      if (xFile != null) setState(() => _imageFile = File(xFile.path));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not access gallery. Please check permissions.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  void _addTicketType() => _editTicketType(null, null);

  void _editTicketType(int? index, TicketType? existing) {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final priceCtrl = TextEditingController(
        text: existing?.isFree == true ? '' : existing?.price.toStringAsFixed(0) ?? '');
    final qtyCtrl = TextEditingController(
        text: existing?.totalQuantity.toString() ?? '100');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    bool isFree = existing?.isFree ?? false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  index == null ? 'Add Ticket Type' : 'Edit Ticket Type',
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Ticket Name'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Switch(
                      value: isFree,
                      onChanged: (v) => setModal(() => isFree = v),
                      activeThumbColor: AppColors.primary,
                    ),
                    const Text('Free Ticket'),
                  ],
                ),
                if (!isFree) ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: priceCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Price (GHS)',
                      prefixText: 'GHS ',
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                TextField(
                  controller: qtyCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Total Quantity'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Description (optional)'),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      final type = TicketType(
                        id: existing?.id ?? const Uuid().v4(),
                        name: nameCtrl.text.trim(),
                        price: isFree
                            ? 0
                            : double.tryParse(priceCtrl.text) ?? 0,
                        totalQuantity:
                            int.tryParse(qtyCtrl.text) ?? 100,
                        description: descCtrl.text.trim().isEmpty
                            ? null
                            : descCtrl.text.trim(),
                      );
                      setState(() {
                        if (index == null) {
                          _ticketTypes.add(type);
                        } else {
                          _ticketTypes[index] = type;
                        }
                      });
                      Navigator.pop(ctx);
                    },
                    child: const Text('Save Ticket Type'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_ticketTypes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least one ticket type')),
      );
      return;
    }

    setState(() => _saving = true);
    final state = Provider.of<AppState>(context, listen: false);
    final user = state.currentUser!;

    try {
      String? imageUrl = widget.editEvent?.imageUrl;
      if (_imageFile != null) {
        imageUrl = await EventService.uploadEventImage(
            _imageFile!, widget.editEvent?.id ?? const Uuid().v4());
      }

      final event = Event(
        id: widget.editEvent?.id ?? '',
        organizerId: user.uid,
        organizerName: user.fullName,
        title: _titleCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        category: _category,
        location: _locationCtrl.text.trim(),
        locationDetail: _locationDetailCtrl.text.trim().isEmpty
            ? null
            : _locationDetailCtrl.text.trim(),
        latitude: _lat,
        longitude: _lng,
        startDate: _startDate,
        endDate: _endDate,
        imageUrl: imageUrl,
        ticketTypes: _ticketTypes,
        city: _city,
        createdAt: widget.editEvent?.createdAt ?? DateTime.now(),
      );

      if (_isEditing) {
        await EventService.updateEvent(event);
      } else {
        await EventService.createEvent(event);
      }

      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving event: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
