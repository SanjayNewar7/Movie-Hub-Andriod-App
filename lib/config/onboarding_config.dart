class OnboardingQuestion {
  final String title;
  final List<String> options;

  const OnboardingQuestion({
    required this.title,
    required this.options,
  });
}

class OnboardingConfig {
  static final List<OnboardingQuestion> questions = [
    OnboardingQuestion(
      title: 'Pick your favorite genres',
      options: [
        'Sci-Fi', 'Comedy', 'Documentary', 'South Indian',
        'Nepali', 'Action', 'Drama', 'Romance', 'Horror',
        'Thriller', 'Animation', 'Adventure', 'Fantasy',
        'Mystery', 'Crime', 'Biography', 'History', 'War',
        'Western', 'Musical', 'Family', 'Sport', 'Film-Noir',
        'Short', 'Reality-TV', 'Talk-Show', 'Game-Show',
        'News', 'Adult', 'Lifestyle'
      ].take(30).toList(),
    ),
  ];
}