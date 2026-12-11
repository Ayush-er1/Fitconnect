import 'models.dart';

/// Sample trainers an admin can load for demos and screenshots.
class DemoData {
  static const trainers = <TrainerModel>[
    TrainerModel(
      uid: 'demo_trainer_1',
      name: 'Surakshya Shrestha',
      bio: 'Certified strength coach helping beginners build confidence, '
          'safe technique and sustainable habits.',
      specialties: ['Weight loss', 'Strength', 'Nutrition'],
      experienceYears: 5,
      priceNpr: 3500,
      rating: 4.8,
      ratingCount: 32,
      verified: true,
    ),
    TrainerModel(
      uid: 'demo_trainer_2',
      name: 'Rohan Thapa',
      bio: 'Former athlete focused on lean muscle gain with simple, '
          'budget-friendly meal plans.',
      specialties: ['Muscle gain', 'Strength', 'HIIT'],
      experienceYears: 7,
      priceNpr: 4500,
      rating: 4.7,
      ratingCount: 21,
      verified: true,
    ),
    TrainerModel(
      uid: 'demo_trainer_3',
      name: 'Anita Gurung',
      bio: 'Yoga and mobility instructor. Great for stress, flexibility '
          'and injury-safe training.',
      specialties: ['Yoga', 'Rehab', 'Home workouts'],
      experienceYears: 6,
      priceNpr: 3000,
      rating: 4.9,
      ratingCount: 40,
      verified: true,
    ),
    TrainerModel(
      uid: 'demo_trainer_4',
      name: 'Bikash Karki',
      bio: 'Running and endurance coach preparing clients for 5K to '
          'half-marathon goals.',
      specialties: ['Endurance', 'Weight loss'],
      experienceYears: 4,
      priceNpr: 3800,
      rating: 4.5,
      ratingCount: 14,
      verified: true,
    ),
    TrainerModel(
      uid: 'demo_trainer_5',
      name: 'Prerana Joshi',
      bio: 'Nutrition-first coach using Nepali foods to hit calorie and '
          'macro targets without extreme diets.',
      specialties: ['Nutrition', 'Weight loss', 'Home workouts'],
      experienceYears: 8,
      priceNpr: 5000,
      rating: 4.9,
      ratingCount: 51,
      verified: true,
    ),
  ];
}
