import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../models/app_user.dart';
import '../models/event.dart';
import '../models/ticket.dart';
import '../services/event_service.dart';

class AppState extends ChangeNotifier {
  static final AppState _instance = AppState._internal();
  factory AppState() => _instance;
  AppState._internal() {
    init();
  }

  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;

  // ── Auth state ────────────────────────────────────────────────────────────
  AppUser? _currentUser;
  AppUser? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;
  bool get isOrganizer => _currentUser?.isOrganizer ?? false;

  // ── Discovery state ───────────────────────────────────────────────────────
  String selectedCity = 'Accra';
  EventCategory? selectedCategory;
  String searchQuery = '';
  double? maxPrice;
  List<Event> _discoveredEvents = [];
  List<Event> get discoveredEvents => _discoveredEvents;

  // ── Tickets ───────────────────────────────────────────────────────────────
  List<Ticket> _myTickets = [];
  List<Ticket> get myTickets => _myTickets;

  // ── Loading states ─────────────────────────────────────────────────────────
  bool isLoading = false;
  String? error;

  StreamSubscription? _eventsSub;
  StreamSubscription? _ticketsSub;
  StreamSubscription? _authSub;

  // ─────────────────────────────────────────────────────────────────────────
  //  INITIALIZATION
  // ─────────────────────────────────────────────────────────────────────────
  Future<void> init() async {
    _authSub = _auth.authStateChanges().listen((user) async {
      if (user != null) {
        await _loadUserProfile(user.uid);
        _subscribeToTickets(user.uid);
      } else {
        _currentUser = null;
        _myTickets = [];
        _eventsSub?.cancel();
        _ticketsSub?.cancel();
      }
      notifyListeners();
    });
    _subscribeToEvents();
  }

  Future<void> _loadUserProfile(String uid) async {
    try {
      final doc = await _db.collection('users').doc(uid).get();
      if (doc.exists) {
        _currentUser = AppUser.fromFirestore(doc);
        selectedCity = _currentUser!.preferredCity;
        debugPrint('AppUser loaded: ${_currentUser!.fullName}');
      } else {
        debugPrint('Warning: User profile doc does not exist for $uid');
      }
    } catch (e) {
      debugPrint('Error loading user profile: $e');
    }
    notifyListeners();
  }

  void _subscribeToEvents() {
    _eventsSub?.cancel();
    _eventsSub = EventService.getUpcomingEvents(
      city: selectedCity == 'All' ? null : selectedCity,
      category: selectedCategory,
      maxPrice: maxPrice,
      searchQuery: searchQuery.isEmpty ? null : searchQuery,
    ).listen((events) {
      _discoveredEvents = events;
      notifyListeners();
    });
  }

  void _subscribeToTickets(String userId) {
    _ticketsSub?.cancel();
    _ticketsSub = EventService.getUserTickets(userId).listen((tickets) {
      _myTickets = tickets;
      notifyListeners();
    });
  }

  // ─────────────────────────────────────────────────────────────────────────
  //  FILTER CONTROLS
  // ─────────────────────────────────────────────────────────────────────────
  void updateFilters({
    String? city,
    EventCategory? category,
    String? search,
    double? price,
    bool clearCategory = false,
  }) {
    if (city != null) selectedCity = city;
    if (category != null) selectedCategory = category;
    if (clearCategory) selectedCategory = null;
    if (search != null) searchQuery = search;
    if (price != null) maxPrice = price;
    _subscribeToEvents();
    notifyListeners();
  }

  // ─────────────────────────────────────────────────────────────────────────
  //  AUTH
  // ─────────────────────────────────────────────────────────────────────────
  Future<bool> signUp({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
    required String phone,
    required String city,
  }) async {
    isLoading = true;
    error = null;
    notifyListeners();
    debugPrint('Starting registration for $email...');

    try {
      // 1. Create Auth account
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      debugPrint('Auth account created: ${cred.user?.uid}');

      // 2. Prepare user document
      final user = AppUser(
        uid: cred.user!.uid,
        firstName: firstName,
        lastName: lastName,
        email: email,
        phone: phone,
        preferredCity: city,
        createdAt: DateTime.now(),
      );

      // 3. Save to Firestore
      await _db.collection('users').doc(user.uid).set(user.toMap());
      debugPrint('User profile saved to Firestore');

      _currentUser = user;
      return true;
    } on FirebaseAuthException catch (e) {
      debugPrint('Firebase Auth Error [${e.code}]: ${e.message}');
      error = e.message;
      return false;
    } catch (e) {
      debugPrint('Generic Registration Error: $e');
      error = 'An unexpected error occurred. Please check your internet connection.';
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> signIn({required String email, required String password}) async {
    isLoading = true;
    error = null;
    notifyListeners();
    debugPrint('Attempting sign in for $email...');

    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      debugPrint('Sign in successful');
      return true;
    } on FirebaseAuthException catch (e) {
      debugPrint('Firebase Auth Error [${e.code}]: ${e.message}');
      error = e.message;
      return false;
    } catch (e) {
      debugPrint('Generic Sign-In Error: $e');
      error = 'Connection failed. Please try again.';
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
    _currentUser = null;
    _myTickets = [];
    notifyListeners();
  }

  Future<bool> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
      return true;
    } catch (_) {
      return false;
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  //  BECOME ORGANIZER
  // ─────────────────────────────────────────────────────────────────────────
  Future<void> upgradeToOrganizer() async {
    if (_currentUser == null) return;
    await _db.collection('users').doc(_currentUser!.uid).update({
      'role': UserRole.organizer.name,
    });
    _currentUser!.role = UserRole.organizer;
    notifyListeners();
  }

  // ─────────────────────────────────────────────────────────────────────────
  //  DEVELOPER TOOLS
  // ─────────────────────────────────────────────────────────────────────────
  Future<void> seedDatabase() async {
    if (_currentUser == null) return;
    isLoading = true;
    notifyListeners();
    try {
      await EventService.seedMockData(_currentUser!.uid, _currentUser!.fullName);
      _subscribeToEvents();
    } catch (e) {
      error = 'Failed to seed data: $e';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> washDatabase() async {
    isLoading = true;
    notifyListeners();
    try {
      await EventService.clearAllEvents();
      _subscribeToEvents();
    } catch (e) {
      error = 'Failed to clear data: $e';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _eventsSub?.cancel();
    _ticketsSub?.cancel();
    super.dispose();
  }
}
