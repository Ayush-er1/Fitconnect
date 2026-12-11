import 'package:cloud_firestore/cloud_firestore.dart';

DateTime asDate(dynamic v) =>
    v is Timestamp ? v.toDate() : (v is DateTime ? v : DateTime.now());
int asInt(dynamic v) => v is num ? v.round() : 0;
double asDouble(dynamic v) => v is num ? v.toDouble() : 0;
List<String> asStrings(dynamic v) =>
    v is List ? v.map((e) => e.toString()).toList() : <String>[];

// users
enum UserRole { client, trainer, admin }

UserRole roleFrom(String? s) =>
    UserRole.values.firstWhere((e) => e.name == s, orElse: () => UserRole.client);

class UserModel {
  const UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    required this.createdAt,
    this.goal = 'stay_fit',
    this.gender = 'male',
    this.activity = 'moderate',
    this.age = 25,
    this.heightCm = 170,
    this.weightKg = 65,
    this.profileComplete = false,
    this.emailVerified = true, // accounts created before the code step count as verified
  });

  final String uid, name, email, goal, gender, activity;
  final UserRole role;
  final int age;
  final double heightCm, weightKg;
  final bool profileComplete, emailVerified;
  final DateTime createdAt;

  factory UserModel.fromMap(String id, Map<String, dynamic> m) => UserModel(
        uid: id,
        name: (m['name'] ?? '') as String,
        email: (m['email'] ?? '') as String,
        role: roleFrom(m['role'] as String?),
        goal: (m['goal'] ?? 'stay_fit') as String,
        gender: (m['gender'] ?? 'male') as String,
        activity: (m['activity'] ?? 'moderate') as String,
        age: m['age'] == null ? 25 : asInt(m['age']),
        heightCm: m['heightCm'] == null ? 170 : asDouble(m['heightCm']),
        weightKg: m['weightKg'] == null ? 65 : asDouble(m['weightKg']),
        profileComplete: m['profileComplete'] == true,
        emailVerified: m['emailVerified'] != false,
        createdAt: asDate(m['createdAt']),
      );

  Map<String, dynamic> toMap() => {
        'name': name,
        'email': email,
        'role': role.name,
        'emailVerified': emailVerified,
        'goal': goal,
        'gender': gender,
        'activity': activity,
        'age': age,
        'heightCm': heightCm,
        'weightKg': weightKg,
        'profileComplete': profileComplete,
        'createdAt': Timestamp.fromDate(createdAt),
      };
}

// -------------------------------------------------------------- trainers
class TrainerModel {
  const TrainerModel({
    required this.uid,
    required this.name,
    this.bio = '',
    this.specialties = const [],
    this.experienceYears = 0,
    this.priceNpr = 3500,
    this.rating = 0,
    this.ratingCount = 0,
    this.verified = false,
  });

  final String uid, name, bio;
  final List<String> specialties;
  final int experienceYears, priceNpr, ratingCount;
  final double rating;
  final bool verified;

  factory TrainerModel.fromMap(String id, Map<String, dynamic> m) => TrainerModel(
        uid: id,
        name: (m['name'] ?? '') as String,
        bio: (m['bio'] ?? '') as String,
        specialties: asStrings(m['specialties']),
        experienceYears: asInt(m['experienceYears']),
        priceNpr: m['priceNpr'] == null ? 3500 : asInt(m['priceNpr']),
        rating: asDouble(m['rating']),
        ratingCount: asInt(m['ratingCount']),
        verified: m['verified'] == true,
      );

  Map<String, dynamic> toMap() => {
        'name': name,
        'bio': bio,
        'specialties': specialties,
        'experienceYears': experienceYears,
        'priceNpr': priceNpr,
        'rating': rating,
        'ratingCount': ratingCount,
        'verified': verified,
      };
}

// --------------------------------------------------------- subscriptions
class SubscriptionModel {
  const SubscriptionModel({
    required this.id,
    required this.clientId,
    required this.clientName,
    required this.trainerId,
    required this.trainerName,
    required this.priceNpr,
    required this.method,
    required this.txnId,
    required this.status,
    required this.startedAt,
    required this.endsAt,
  });

  final String id, clientId, clientName, trainerId, trainerName, method, txnId, status;
  final int priceNpr;
  final DateTime startedAt, endsAt;

  static String idFor(String clientId, String trainerId) => '${clientId}_$trainerId';
  bool get isActive => status == 'active' && endsAt.isAfter(DateTime.now());

  factory SubscriptionModel.fromMap(String id, Map<String, dynamic> m) => SubscriptionModel(
        id: id,
        clientId: (m['clientId'] ?? '') as String,
        clientName: (m['clientName'] ?? '') as String,
        trainerId: (m['trainerId'] ?? '') as String,
        trainerName: (m['trainerName'] ?? '') as String,
        priceNpr: asInt(m['priceNpr']),
        method: (m['method'] ?? '') as String,
        txnId: (m['txnId'] ?? '') as String,
        status: (m['status'] ?? 'active') as String,
        startedAt: asDate(m['startedAt']),
        endsAt: asDate(m['endsAt']),
      );

  Map<String, dynamic> toMap() => {
        'clientId': clientId,
        'clientName': clientName,
        'trainerId': trainerId,
        'trainerName': trainerName,
        'priceNpr': priceNpr,
        'method': method,
        'txnId': txnId,
        'status': status,
        'startedAt': Timestamp.fromDate(startedAt),
        'endsAt': Timestamp.fromDate(endsAt),
      };
}

// ----------------------------------------------------------------- plans
enum PlanStatus { draft, pending, approved, rejected }

PlanStatus statusFrom(String? s) =>
    PlanStatus.values.firstWhere((e) => e.name == s, orElse: () => PlanStatus.draft);

class WorkoutItem {
  const WorkoutItem(this.name, this.sets, this.reps);
  final String name;
  final int sets;
  final String reps;

  factory WorkoutItem.fromMap(Map<String, dynamic> m) =>
      WorkoutItem((m['name'] ?? '') as String, asInt(m['sets']), (m['reps'] ?? '') as String);
  Map<String, dynamic> toMap() => {'name': name, 'sets': sets, 'reps': reps};
}

class PlanModel {
  const PlanModel({
    required this.id,
    required this.trainerId,
    required this.trainerName,
    required this.clientId,
    required this.clientName,
    required this.title,
    required this.goal,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    this.waterMl = 0,
    required this.workouts,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.adminNote = '',
  });

  final String id, trainerId, trainerName, clientId, clientName, title, goal, adminNote;
  final int calories, protein, carbs, fat, waterMl;
  final List<WorkoutItem> workouts;
  final PlanStatus status;
  final DateTime createdAt, updatedAt;

  bool get editable => status == PlanStatus.draft || status == PlanStatus.rejected;

  factory PlanModel.fromMap(String id, Map<String, dynamic> m) => PlanModel(
        id: id,
        trainerId: (m['trainerId'] ?? '') as String,
        trainerName: (m['trainerName'] ?? '') as String,
        clientId: (m['clientId'] ?? '') as String,
        clientName: (m['clientName'] ?? '') as String,
        title: (m['title'] ?? '') as String,
        goal: (m['goal'] ?? 'stay_fit') as String,
        calories: asInt(m['calories']),
        protein: asInt(m['protein']),
        carbs: asInt(m['carbs']),
        fat: asInt(m['fat']),
        waterMl: asInt(m['waterMl']),
        workouts: (m['workouts'] is List)
            ? (m['workouts'] as List)
                .map((e) => WorkoutItem.fromMap(Map<String, dynamic>.from(e as Map)))
                .toList()
            : <WorkoutItem>[],
        status: statusFrom(m['status'] as String?),
        adminNote: (m['adminNote'] ?? '') as String,
        createdAt: asDate(m['createdAt']),
        updatedAt: asDate(m['updatedAt']),
      );

  Map<String, dynamic> toMap() => {
        'trainerId': trainerId,
        'trainerName': trainerName,
        'clientId': clientId,
        'clientName': clientName,
        'title': title,
        'goal': goal,
        'calories': calories,
        'protein': protein,
        'carbs': carbs,
        'fat': fat,
        'waterMl': waterMl,
        'workouts': workouts.map((w) => w.toMap()).toList(),
        'status': status.name,
        'adminNote': adminNote,
        'createdAt': Timestamp.fromDate(createdAt),
        'updatedAt': Timestamp.fromDate(updatedAt),
      };
}

// ------------------------------------------------------------------ chat
class ChatModel {
  const ChatModel({
    required this.id,
    required this.participants,
    required this.names,
    required this.lastMessage,
    required this.lastAt,
  });

  final String id, lastMessage;
  final List<String> participants;
  final Map<String, String> names;
  final DateTime lastAt;

  String otherName(String me) {
    final other = participants.firstWhere((p) => p != me, orElse: () => '');
    return names[other] ?? 'Chat';
  }

  factory ChatModel.fromMap(String id, Map<String, dynamic> m) => ChatModel(
        id: id,
        participants: asStrings(m['participants']),
        names: (m['names'] is Map)
            ? (m['names'] as Map).map((k, v) => MapEntry(k.toString(), v.toString()))
            : <String, String>{},
        lastMessage: (m['lastMessage'] ?? '') as String,
        lastAt: asDate(m['lastAt']),
      );
}

class MessageModel {
  const MessageModel(this.id, this.senderId, this.text, this.createdAt);
  final String id, senderId, text;
  final DateTime createdAt;

  factory MessageModel.fromMap(String id, Map<String, dynamic> m) => MessageModel(
        id,
        (m['senderId'] ?? '') as String,
        (m['text'] ?? '') as String,
        asDate(m['createdAt']),
      );
}

class ReviewModel {
  const ReviewModel(this.clientName, this.rating, this.comment, this.createdAt);
  final String clientName, comment;
  final int rating;
  final DateTime createdAt;

  factory ReviewModel.fromMap(Map<String, dynamic> m) => ReviewModel(
        (m['clientName'] ?? '') as String,
        asInt(m['rating']),
        (m['comment'] ?? '') as String,
        asDate(m['createdAt']),
      );
}

// -------------------------------------------------------------- tracking
class DailyLog {
  const DailyLog({
    required this.key,
    this.calories = 0,
    this.protein = 0,
    this.carbs = 0,
    this.fat = 0,
    this.water = 0,
    this.done = const [],
    this.meals = const {},
  });

  final String key;
  final int calories, protein, carbs, fat, water;
  final List<String> done;
  final Map<String, int> meals;

  int mealCalories(String meal) => meals[meal] ?? 0;

  factory DailyLog.empty(String key) => DailyLog(key: key);
  bool get hasActivity => calories > 0 || water > 0 || done.isNotEmpty;

  factory DailyLog.fromMap(String id, Map<String, dynamic> m) => DailyLog(
        key: id,
        calories: asInt(m['calories']),
        protein: asInt(m['protein']),
        carbs: asInt(m['carbs']),
        fat: asInt(m['fat']),
        water: asInt(m['water']),
        done: asStrings(m['done']),
        meals: (m['meals'] is Map)
            ? (m['meals'] as Map).map(
                (k, v) => MapEntry(k.toString(), v is Map ? asInt(v['calories']) : 0))
            : const <String, int>{},
      );
}

class WeightEntry {
  const WeightEntry(this.key, this.kg, this.date);
  final String key;
  final double kg;
  final DateTime date;

  factory WeightEntry.fromMap(String id, Map<String, dynamic> m) =>
      WeightEntry(id, asDouble(m['kg']), asDate(m['date']));
}
