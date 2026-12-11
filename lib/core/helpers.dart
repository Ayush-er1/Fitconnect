import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/models.dart';
import 'app_theme.dart';

String dateKey([DateTime? d]) => DateFormat('yyyy-MM-dd').format(d ?? DateTime.now());

String initials(String name) {
  final p = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
  if (p.isEmpty) return '?';
  if (p.length == 1) return p.first[0].toUpperCase();
  return (p.first[0] + p.last[0]).toUpperCase();
}

String money(num n) => 'Rs ${NumberFormat('#,##0').format(n)}';
String shortDate(DateTime d) => DateFormat('d MMM').format(d);

void toast(BuildContext context, String msg, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: error ? AppColors.danger : AppColors.card,
    ));
}

Future<bool> confirm(BuildContext context, String title, String body,
    {String ok = 'Confirm', bool danger = false}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      backgroundColor: AppColors.surface,
      title: Text(title),
      content: Text(body, style: const TextStyle(color: AppColors.muted)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c, false),
          style: TextButton.styleFrom(foregroundColor: AppColors.muted),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(c, true),
          style: TextButton.styleFrom(
              foregroundColor: danger ? AppColors.danger : AppColors.lime),
          child: Text(ok),
        ),
      ],
    ),
  );
  return r ?? false;
}

String friendlyError(Object e) {
  if (e is FirebaseAuthException) {
    switch (e.code) {
      case 'invalid-email':
        return 'That email address looks invalid.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'email-already-in-use':
        return 'An account already exists for that email.';
      case 'weak-password':
        return 'Please choose a stronger password.';
      case 'network-request-failed':
        return 'No internet connection. Please try again.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment.';
      case 'requires-recent-login':
        return 'Please sign in again and retry.';
    }
    return e.message ?? 'Authentication failed.';
  }
  if (e is FirebaseException) {
    if (e.code == 'permission-denied') return 'You do not have permission to do that.';
    if (e.code == 'unavailable') return 'Network unavailable. Please try again.';
    return e.message ?? 'Something went wrong.';
  }
  return 'Something went wrong. Please try again.';
}

/// Consecutive days (ending today or yesterday) with any logged activity.
int currentStreak(List<DailyLog> logs) {
  final active = logs.where((l) => l.hasActivity).map((l) => l.key).toSet();
  var d = DateTime.now();
  if (!active.contains(dateKey(d))) d = d.subtract(const Duration(days: 1));
  var s = 0;
  while (active.contains(dateKey(d))) {
    s++;
    d = d.subtract(const Duration(days: 1));
  }
  return s;
}

// ---- Form validators ----
String? vRequired(String? v, [String label = 'This field']) =>
    (v == null || v.trim().isEmpty) ? '$label is required' : null;

String? vEmail(String? v) {
  if (v == null || v.trim().isEmpty) return 'Email is required';
  final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim());
  return ok ? null : 'Enter a valid email';
}

String? vPassword(String? v) {
  if (v == null || v.isEmpty) return 'Password is required';
  if (v.length < 8) return 'Use at least 8 characters';
  if (!RegExp(r'[A-Za-z]').hasMatch(v) || !RegExp(r'\d').hasMatch(v)) {
    return 'Include letters and numbers';
  }
  return null;
}

String? Function(String?) vNum(String label, double min, double max) => (v) {
      final n = double.tryParse((v ?? '').trim());
      if (n == null) return '$label must be a number';
      if (n < min || n > max) return '$label must be $min-$max'.replaceAll('.0', '');
      return null;
    };

/// Like [vNum], but an empty field is allowed.
String? Function(String?) vOptNum(String label, double min, double max) => (v) {
      if (v == null || v.trim().isEmpty) return null;
      return vNum(label, min, max)(v);
    };

// Keeps cloud_firestore import used for Timestamp helpers in other files.
Timestamp nowStamp() => Timestamp.now();
