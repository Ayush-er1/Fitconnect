class AppInfo {
  static const name = 'FitConnect';
  static const version = '1.0.0';
  // TODO: replace with your real support address before publishing.
  static const supportEmail = 'support@fitconnect.example';
}

class Goals {
  static const labels = {
    'lose_fat': 'Lose fat',
    'build_muscle': 'Build muscle',
    'stay_fit': 'Stay fit',
    'endurance': 'Endurance',
  };
  static String label(String key) => labels[key] ?? 'Stay fit';
}

class Activity {
  static const labels = {
    'sedentary': 'Sedentary',
    'light': 'Light',
    'moderate': 'Moderate',
    'active': 'Very active',
  };
  static const factors = {
    'sedentary': 1.2,
    'light': 1.375,
    'moderate': 1.55,
    'active': 1.725,
  };
}

class Meals {
  static const keys = ['breakfast', 'lunch', 'dinner', 'snack'];
  static const labels = {
    'breakfast': 'Breakfast',
    'lunch': 'Lunch',
    'dinner': 'Dinner',
    'snack': 'Snacks',
  };
  /// Suggested share of the daily calories for each meal.
  static const shares = {'breakfast': 0.25, 'lunch': 0.35, 'dinner': 0.30, 'snack': 0.10};

  static String byTime([DateTime? t]) {
    final h = (t ?? DateTime.now()).hour;
    if (h < 11) return 'breakfast';
    if (h < 16) return 'lunch';
    if (h < 21) return 'dinner';
    return 'snack';
  }
}

class PaymentMethods {
  static const all = ['eSewa', 'Khalti', 'Card'];
}

const kSpecialties = [
  'Weight loss', 'Muscle gain', 'Strength', 'Yoga', 'HIIT',
  'Nutrition', 'Endurance', 'Home workouts', 'Rehab',
];
