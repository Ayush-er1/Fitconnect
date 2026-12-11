import 'package:fitconnect/core/nutrition.dart';
import 'package:fitconnect/data/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  UserModel user({String goal = 'stay_fit', String gender = 'male'}) => UserModel(
        uid: 'u1',
        name: 'Test User',
        email: 't@example.com',
        role: UserRole.client,
        createdAt: DateTime(2026),
        goal: goal,
        gender: gender,
        age: 25,
        heightCm: 175,
        weightKg: 70,
        activity: 'moderate',
      );

  test('fat loss target is below maintenance', () {
    final maintain = Nutrition.targets(user());
    final cut = Nutrition.targets(user(goal: 'lose_fat'));
    expect(cut.calories, lessThan(maintain.calories));
  });

  test('calories never drop below a safe floor', () {
    final t = Nutrition.targets(user(goal: 'lose_fat', gender: 'female'));
    expect(t.calories, greaterThanOrEqualTo(1200));
  });

  test('BMI is calculated correctly', () {
    expect(Nutrition.bmi(70, 175), closeTo(22.9, 0.1));
    expect(Nutrition.bmiLabel(22.9), 'Healthy');
  });
}
