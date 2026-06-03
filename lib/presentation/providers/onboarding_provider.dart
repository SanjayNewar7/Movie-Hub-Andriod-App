import 'package:flutter/material.dart';
import 'package:movie_hub/data/services/local_storage_service.dart';

class OnboardingProvider extends ChangeNotifier {
  List<String> _selectedGenres = [];
  bool _isLoading = false;

  OnboardingProvider() {
    _selectedGenres = LocalStorageService.getSelectedGenres();
  }

  List<String> get selectedGenres => _selectedGenres;
  bool get isLoading => _isLoading;

  bool isGenreSelected(String genre) => _selectedGenres.contains(genre);

  void toggleGenre(String genre) {
    if (_selectedGenres.contains(genre)) {
      _selectedGenres.remove(genre);
    } else {
      _selectedGenres.add(genre);
    }
    notifyListeners();
  }

  Future<void> completeOnboarding() async {
    _isLoading = true;
    notifyListeners();

    await LocalStorageService.setSelectedGenres(_selectedGenres);
    await LocalStorageService.setOnboardingComplete(true);
    await LocalStorageService.setFirstTimeUser(false);

    _isLoading = false;
    notifyListeners();
  }

  bool get hasCompletedOnboarding => LocalStorageService.getOnboardingComplete();
}