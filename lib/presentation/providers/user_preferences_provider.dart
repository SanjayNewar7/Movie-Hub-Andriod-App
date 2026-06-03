import 'package:flutter/material.dart';
import 'package:movie_hub/data/services/local_storage_service.dart';

class UserPreferencesProvider extends ChangeNotifier {
  String _userName = 'Movie Lover';

  UserPreferencesProvider() {
    _loadUserName();
  }

  String get userName => _userName;

  void _loadUserName() {
    _userName = LocalStorageService.getUserName();
    notifyListeners();
  }

  Future<void> setUserName(String name) async {
    _userName = name;
    await LocalStorageService.setUserName(name);
    notifyListeners();
  }

  String get welcomeMessage {
    final hour = DateTime.now().hour;
    String greeting;
    if (hour < 12) {
      greeting = 'Good Morning';
    } else if (hour < 17) {
      greeting = 'Good Afternoon';
    } else {
      greeting = 'Good Evening';
    }
    return '$greeting, $_userName!';
  }
}