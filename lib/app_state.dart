import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'firebase_options.dart';
import 'models.dart';

const authMessages = {
  'wrong': 'Incorrect email or password.',
  'exists': 'An account with this email already exists.',
  'weak': 'Please choose a stronger password.',
  'invalid': 'That email address is not valid.',
  'network': 'No internet connection. Please check your network.',
  'many': 'Too many attempts. Please wait a moment and try again.',
};

/// Quiz history and the optional Firebase account.
///
/// Signed out, quizzes live in memory for this session only. Signed in, they are
/// stored in Firestore under users/{uid}/quizzes.
class AppState extends ChangeNotifier {
  bool firebaseReady = false;
  User? user;
  final List<Quiz> history = [];
  StreamSubscription<User?>? _auth;

  Future<void> init() async {
    try {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
      firebaseReady = true;
      _auth = FirebaseAuth.instance.authStateChanges().listen(_onUser);
    } catch (e) {
      debugPrint('Running without Firebase: $e');
    }
  }

  CollectionReference<Map<String, dynamic>> _col(String uid) =>
      FirebaseFirestore.instance.collection('users').doc(uid).collection('quizzes');

  Future<void> _onUser(User? next) async {
    final previous = user;
    user = next;
    if (next == null) {
      // Signing out must not leave the account's quizzes on screen.
      if (previous != null) history.clear();
      notifyListeners();
      return;
    }
    notifyListeners();
    // Keep quizzes made before signing in.
    final local = List<Quiz>.of(history);
    for (final q in local) {
      _write(q);
    }
    try {
      final snap = await _col(next.uid).orderBy('created', descending: true).get();
      if (user?.uid != next.uid) return;
      final known = {for (final q in history) q.id};
      history.addAll([
        for (final d in snap.docs)
          if (!known.contains(d.id)) Quiz.fromMap(d.id, d.data()),
      ]);
      history.sort((a, b) => b.created.compareTo(a.created));
      notifyListeners();
    } catch (e) {
      debugPrint('Could not load history: $e');
    }
  }

  // Writes are not awaited: Firestore queues them while offline.
  void _write(Quiz q) {
    final u = user;
    if (u == null) return;
    unawaited(_col(u.uid).doc(q.id).set(q.toMap()).catchError((Object e) => debugPrint('Save failed: $e')));
  }

  String uniqueTitle(String base) {
    final same = history.where((h) => h.title == base || h.title.startsWith('$base (')).length;
    return same == 0 ? base : '$base (${same + 1})';
  }

  void add(Quiz q) {
    history.insert(0, q);
    _write(q);
    notifyListeners();
  }

  void save(Quiz q) {
    _write(q);
    notifyListeners();
  }

  void delete(Quiz q) {
    history.removeWhere((h) => h.id == q.id);
    final u = user;
    if (u != null) {
      unawaited(_col(u.uid).doc(q.id).delete().catchError((Object e) => debugPrint('Delete failed: $e')));
    }
    notifyListeners();
  }

  /// Returns an [authMessages] key on failure, or null on success.
  Future<String?> _guard(Future<Object?> Function() action) async {
    try {
      await action();
      return null;
    } on FirebaseAuthException catch (e) {
      return switch (e.code) {
        'email-already-in-use' => 'exists',
        'weak-password' => 'weak',
        'invalid-email' => 'invalid',
        'network-request-failed' => 'network',
        'too-many-requests' => 'many',
        _ => 'wrong',
      };
    } catch (_) {
      return 'network';
    }
  }

  Future<String?> signIn(String email, String password, {required bool register}) => _guard(() => register
      ? FirebaseAuth.instance.createUserWithEmailAndPassword(email: email, password: password)
      : FirebaseAuth.instance.signInWithEmailAndPassword(email: email, password: password));

  Future<String?> signInAsGuest() => _guard(() => FirebaseAuth.instance.signInAnonymously());

  Future<void> signOut() => FirebaseAuth.instance.signOut();

  @override
  void dispose() {
    _auth?.cancel();
    super.dispose();
  }
}

final appState = AppState();
