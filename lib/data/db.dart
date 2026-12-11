import 'package:cloud_firestore/cloud_firestore.dart';

import 'demo_data.dart';
import 'models.dart';

typedef Json = Map<String, dynamic>;

/// All Firestore access lives here so screens never touch collection names.
class Db {
  Db(this.f);
  final FirebaseFirestore f;

  CollectionReference<Json> _c(String name) => f.collection(name);
  CollectionReference<Json> _logs(String uid) => _c('users').doc(uid).collection('logs');
  CollectionReference<Json> _weights(String uid) => _c('users').doc(uid).collection('weights');

  //  users
  Stream<UserModel?> userStream(String uid) => _c('users')
      .doc(uid)
      .snapshots()
      .map((s) => s.exists ? UserModel.fromMap(s.id, s.data()!) : null);

  Future<void> createUser(UserModel u) => _c('users').doc(u.uid).set(u.toMap());
  Future<void> updateUser(String uid, Json data) => _c('users').doc(uid).update(data);

  Future<Map<String, int>> adminCounts() async {
    final users = await _c('users').count().get();
    final subs = await _c('subscriptions').count().get();
    return {'users': users.count ?? 0, 'subscriptions': subs.count ?? 0};
  }

  // trainers
  Stream<List<TrainerModel>> trainersStream() => _c('trainers')
      .snapshots()
      .map((q) => q.docs.map((d) => TrainerModel.fromMap(d.id, d.data())).toList());

  Stream<TrainerModel?> trainerStream(String uid) => _c('trainers')
      .doc(uid)
      .snapshots()
      .map((s) => s.exists ? TrainerModel.fromMap(s.id, s.data()!) : null);

  Future<void> createTrainer(TrainerModel t) => _c('trainers').doc(t.uid).set(t.toMap());
  Future<void> updateTrainer(String uid, Json data) => _c('trainers').doc(uid).update(data);
  Future<void> setVerified(String uid, bool v) => updateTrainer(uid, {'verified': v});

  Future<void> seedDemoTrainers() async {
    final batch = f.batch();
    for (final t in DemoData.trainers) {
      batch.set(_c('trainers').doc(t.uid), t.toMap());
    }
    await batch.commit();
  }

  // ----------------------------------------------------- subscriptions
  Stream<List<SubscriptionModel>> subsForClient(String uid) => _c('subscriptions')
      .where('clientId', isEqualTo: uid)
      .snapshots()
      .map((q) => q.docs.map((d) => SubscriptionModel.fromMap(d.id, d.data())).toList());

  Stream<List<SubscriptionModel>> subsForTrainer(String uid) => _c('subscriptions')
      .where('trainerId', isEqualTo: uid)
      .snapshots()
      .map((q) => q.docs.map((d) => SubscriptionModel.fromMap(d.id, d.data())).toList());

  Future<void> subscribe(SubscriptionModel s) async {
    final batch = f.batch();
    batch.set(_c('subscriptions').doc(s.id), s.toMap());
    batch.set(
      _c('chats').doc(s.id),
      {
        'participants': [s.clientId, s.trainerId],
        'names': {s.clientId: s.clientName, s.trainerId: s.trainerName},
        'lastMessage': 'Subscription started',
        'lastAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
    await batch.commit();
  }

  Future<void> cancelSubscription(String id) =>
      _c('subscriptions').doc(id).update({'status': 'cancelled'});

  //  plans
  String newPlanId() => _c('plans').doc().id;
  Future<void> savePlan(PlanModel p) => _c('plans').doc(p.id).set(p.toMap());

  List<PlanModel> _plans(QuerySnapshot<Json> q) {
    final list = q.docs.map((d) => PlanModel.fromMap(d.id, d.data())).toList();
    list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  Stream<List<PlanModel>> plansForTrainer(String uid) =>
      _c('plans').where('trainerId', isEqualTo: uid).snapshots().map(_plans);

  Stream<List<PlanModel>> approvedPlansForClient(String uid) => _c('plans')
      .where('clientId', isEqualTo: uid)
      .where('status', isEqualTo: 'approved')
      .snapshots()
      .map(_plans);

  Stream<List<PlanModel>> pendingPlans() =>
      _c('plans').where('status', isEqualTo: 'pending').snapshots().map(_plans);

  Stream<PlanModel?> planStream(String id) => _c('plans')
      .doc(id)
      .snapshots()
      .map((s) => s.exists ? PlanModel.fromMap(s.id, s.data()!) : null);

  Future<void> reviewPlan(String id, bool approve, String note) => _c('plans').doc(id).update({
        'status': approve ? 'approved' : 'rejected',
        'adminNote': note,
        'reviewedAt': FieldValue.serverTimestamp(),
      });

  // daily logs
  // Ordered by the "date" field (yyyy-MM-dd). Ordering by document id needs an
  // extra Firestore index that is not created by default.
  Stream<List<DailyLog>> logsStream(String uid) => _logs(uid)
      .orderBy('date', descending: true)
      .limit(30)
      .snapshots()
      .map((q) => q.docs.map((d) => DailyLog.fromMap(d.id, d.data())).toList());

  Future<void> addIntake(String uid, String key,
      {required int cal,
      int protein = 0,
      int carbs = 0,
      int fat = 0,
      String meal = 'snack'}) {
    return _logs(uid).doc(key).set({
      'calories': FieldValue.increment(cal),
      'meals': {
        meal: {'calories': FieldValue.increment(cal)},
      },
      'protein': FieldValue.increment(protein),
      'carbs': FieldValue.increment(carbs),
      'fat': FieldValue.increment(fat),
      'date': key,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> addWater(String uid, String key, int ml) => _logs(uid).doc(key).set({
        'water': FieldValue.increment(ml),
        'date': key,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

  Future<void> setWorkoutDone(String uid, String key, String name, bool done) =>
      _logs(uid).doc(key).set({
        'done': done ? FieldValue.arrayUnion([name]) : FieldValue.arrayRemove([name]),
        'date': key,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

  // weight
  Stream<List<WeightEntry>> weightsStream(String uid) => _weights(uid)
      .orderBy('date')
      .limitToLast(60)
      .snapshots()
      .map((q) => q.docs.map((d) => WeightEntry.fromMap(d.id, d.data())).toList());

  Future<void> logWeight(String uid, String key, double kg) async {
    final batch = f.batch();
    batch.set(_weights(uid).doc(key), {'kg': kg, 'date': Timestamp.now()});
    batch.update(_c('users').doc(uid), {'weightKg': kg});
    await batch.commit();
  }

  //chat
  Stream<List<ChatModel>> chatsStream(String uid) => _c('chats')
      .where('participants', arrayContains: uid)
      .snapshots()
      .map((q) {
        final list = q.docs.map((d) => ChatModel.fromMap(d.id, d.data())).toList();
        list.sort((a, b) => b.lastAt.compareTo(a.lastAt));
        return list;
      });

  Stream<ChatModel?> chatStream(String id) => _c('chats')
      .doc(id)
      .snapshots()
      .map((s) => s.exists ? ChatModel.fromMap(s.id, s.data()!) : null);

  Stream<List<MessageModel>> messagesStream(String chatId) => _c('chats')
      .doc(chatId)
      .collection('messages')
      .orderBy('createdAt', descending: true)
      .limit(100)
      .snapshots()
      .map((q) => q.docs.map((d) => MessageModel.fromMap(d.id, d.data())).toList());

  Future<void> sendMessage(String chatId, String senderId, String text) async {
    final chat = _c('chats').doc(chatId);
    final batch = f.batch();
    batch.set(chat.collection('messages').doc(), {
      'senderId': senderId,
      'text': text,
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.update(chat, {'lastMessage': text, 'lastAt': FieldValue.serverTimestamp()});
    await batch.commit();
  }

  //  reviews
  Stream<List<ReviewModel>> reviewsStream(String trainerId) => _c('reviews')
      .where('trainerId', isEqualTo: trainerId)
      .snapshots()
      .map((q) {
        final list = q.docs.map((d) => ReviewModel.fromMap(d.data())).toList();
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return list;
      });

  Future<void> submitReview({
    required String trainerId,
    required String clientId,
    required String clientName,
    required int rating,
    required String comment,
  }) async {
    await _c('reviews').doc('${trainerId}_$clientId').set({
      'trainerId': trainerId,
      'clientId': clientId,
      'clientName': clientName,
      'rating': rating,
      'comment': comment,
      'createdAt': FieldValue.serverTimestamp(),
    });
    final q = await _c('reviews').where('trainerId', isEqualTo: trainerId).get();
    final ratings = q.docs.map((d) => asDouble(d.data()['rating'])).toList();
    if (ratings.isEmpty) return;
    final avg = ratings.fold<double>(0, (a, b) => a + b) / ratings.length;
    await _c('trainers').doc(trainerId).update({
      'rating': double.parse(avg.toStringAsFixed(1)),
      'ratingCount': ratings.length,
    });
  }

  //account deletion
  Future<void> deleteUserData(String uid) async {
    Future<void> wipe(Query<Json> q) async {
      final snap = await q.get();
      for (final d in snap.docs) {
        await d.reference.delete();
      }
    }

    await wipe(_logs(uid));
    await wipe(_weights(uid));
    await wipe(_c('subscriptions').where('clientId', isEqualTo: uid));
    await wipe(_c('subscriptions').where('trainerId', isEqualTo: uid));
    await _c('trainers').doc(uid).delete();
    await _c('users').doc(uid).delete();
  }
}
