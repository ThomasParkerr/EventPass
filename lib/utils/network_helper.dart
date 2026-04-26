import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';

final GlobalKey<ScaffoldMessengerState> rootScaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

class NetworkHelper {
  static Future<bool> hasConnection() async {
    final results = await Connectivity().checkConnectivity();
    return !results.contains(ConnectivityResult.none);
  }

  static void showOfflineWarning() {
    rootScaffoldMessengerKey.currentState?.showSnackBar(
      const SnackBar(
        content: Row(
          children: [
            Icon(Icons.wifi_off, color: Colors.white, size: 18),
            SizedBox(width: 8),
            Text('No internet connection. Some features may be limited.'),
          ],
        ),
        backgroundColor: Color(0xFF856404),
        duration: Duration(seconds: 4),
      ),
    );
  }

  /// Wraps a network call with offline guard.
  /// Returns null if offline.
  static Future<T?> guard<T>(Future<T> Function() fn) async {
    if (!await hasConnection()) {
      showOfflineWarning();
      return null;
    }
    return fn();
  }
}
