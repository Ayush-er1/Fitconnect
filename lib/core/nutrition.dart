import 'dart:math';

import '../data/models.dart';
import 'constants.dart';

class Targets {
  const Targets(this.calories, this.protein, this.carbs, this.fat, this.waterMl);
  final int calories, protein, carbs, fat, waterMl;
}

/// Mifflin-St Jeor estimate. These are general guidance, not medical advice.
class Nutrition {
  static Targets targets(UserModel u, {String? goal}) {
    final g = goal ?? u.goal;
    final bmr = 10 * u.weightKg + 6.25 * u.heightCm - 5 * u.age +
        (u.gender == 'male' ? 5 : -161);
    final tdee = bmr * (Activity.factors[u.activity] ?? 1.375);
    final adj = g == 'lose_fat' ? 0.8 : (g == 'build_muscle' ? 1.1 : 1.0);
    final floor = u.gender == 'male' ? 1500 : 1200;
    final cal = max(floor, ((tdee * adj) / 10).round() * 10);
    final protein = (u.weightKg * ((g == 'stay_fit' || g == 'endurance') ? 1.6 : 2.0)).round();
    final fat = ((cal * 0.25) / 9).round();
    final carbs = max(0, ((cal - protein * 4 - fat * 9) / 4).round());
    final water = ((u.weightKg * 35 / 250).round() * 250).clamp(1500, 4000).toInt();
    return Targets(cal, protein, carbs, fat, water);
  }

  /// Targets set by a trainer's plan. Anything left empty falls back to the estimate.
  static Targets forPlan(PlanModel p, UserModel u) {
    final est = targets(u, goal: p.goal);
    return Targets(
      p.calories > 0 ? p.calories : est.calories,
      p.protein > 0 ? p.protein : est.protein,
      p.carbs > 0 ? p.carbs : est.carbs,
      p.fat > 0 ? p.fat : est.fat,
      p.waterMl > 0 ? p.waterMl : est.waterMl,
    );
  }

  static double bmi(double kg, double cm) => kg / pow(cm / 100, 2);

  static String bmiLabel(double b) {
    if (b < 18.5) return 'Underweight';
    if (b < 25) return 'Healthy';
    if (b < 30) return 'Overweight';
    return 'Obese';
  }
}
