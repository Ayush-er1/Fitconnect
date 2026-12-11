import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'auth_service.dart';
import 'db.dart';
import 'models.dart';

/// True once the lightning intro has played. A plain global so it survives the
/// provider scope being rebuilt on sign in / sign out (the intro plays once per launch).
final ValueNotifier<bool> introDone = ValueNotifier<bool>(false);

final sharedPrefsProvider =
    Provider<SharedPreferences>((ref) => throw UnimplementedError('override in main'));

final firebaseAuthProvider = Provider<FirebaseAuth>((ref) => FirebaseAuth.instance);
final dbProvider = Provider<Db>((ref) => Db(FirebaseFirestore.instance));
final authServiceProvider = Provider<AuthService>(
    (ref) => AuthService(ref.watch(firebaseAuthProvider), ref.watch(dbProvider)));

/// Lives for the whole app run so a sent code survives screen changes.

final authStateProvider =
    StreamProvider<User?>((ref) => ref.watch(firebaseAuthProvider).authStateChanges());

final uidProvider = Provider<String?>((ref) => ref.watch(authStateProvider).valueOrNull?.uid);

final currentUserProvider = StreamProvider<UserModel?>((ref) {
  final uid = ref.watch(uidProvider);
  if (uid == null) return Stream.value(null);
  return ref.watch(dbProvider).userStream(uid);
});

final userProvider = StreamProvider.family<UserModel?, String>(
    (ref, id) => ref.watch(dbProvider).userStream(id));

// Trainers
final trainersProvider =
    StreamProvider<List<TrainerModel>>((ref) => ref.watch(dbProvider).trainersStream());
final trainerProvider = StreamProvider.family<TrainerModel?, String>(
    (ref, id) => ref.watch(dbProvider).trainerStream(id));
final reviewsProvider = StreamProvider.family<List<ReviewModel>, String>(
    (ref, id) => ref.watch(dbProvider).reviewsStream(id));

// Subscriptions
final clientSubsProvider = StreamProvider<List<SubscriptionModel>>((ref) {
  final uid = ref.watch(uidProvider);
  if (uid == null) return Stream.value(const []);
  return ref.watch(dbProvider).subsForClient(uid);
});
final trainerSubsProvider = StreamProvider<List<SubscriptionModel>>((ref) {
  final uid = ref.watch(uidProvider);
  if (uid == null) return Stream.value(const []);
  return ref.watch(dbProvider).subsForTrainer(uid);
});

// Plans
final trainerPlansProvider = StreamProvider<List<PlanModel>>((ref) {
  final uid = ref.watch(uidProvider);
  if (uid == null) return Stream.value(const []);
  return ref.watch(dbProvider).plansForTrainer(uid);
});
final clientPlansProvider = StreamProvider<List<PlanModel>>((ref) {
  final uid = ref.watch(uidProvider);
  if (uid == null) return Stream.value(const []);
  return ref.watch(dbProvider).approvedPlansForClient(uid);
});
final pendingPlansProvider =
    StreamProvider<List<PlanModel>>((ref) => ref.watch(dbProvider).pendingPlans());
final planProvider = StreamProvider.family<PlanModel?, String>(
    (ref, id) => ref.watch(dbProvider).planStream(id));

// Tracking
final logsProvider = StreamProvider.family<List<DailyLog>, String>(
    (ref, uid) => ref.watch(dbProvider).logsStream(uid));
final weightsProvider = StreamProvider.family<List<WeightEntry>, String>(
    (ref, uid) => ref.watch(dbProvider).weightsStream(uid));

// Chat
final chatsProvider = StreamProvider<List<ChatModel>>((ref) {
  final uid = ref.watch(uidProvider);
  if (uid == null) return Stream.value(const []);
  return ref.watch(dbProvider).chatsStream(uid);
});
final chatProvider = StreamProvider.family<ChatModel?, String>(
    (ref, id) => ref.watch(dbProvider).chatStream(id));
final messagesProvider = StreamProvider.family<List<MessageModel>, String>(
    (ref, id) => ref.watch(dbProvider).messagesStream(id));

// Admin
final adminCountsProvider =
    FutureProvider.autoDispose<Map<String, int>>((ref) => ref.watch(dbProvider).adminCounts());
