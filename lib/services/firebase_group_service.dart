import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../firebase_options.dart';
import '../models/class_group.dart';
import '../models/task_item.dart';

/// Manages Firebase Auth (Email/Password + Google Sign-In) and Firestore
/// Class Groups, Invite Codes, Admin-published assignments, and Live Chat.
class FirebaseGroupService {
  FirebaseGroupService._();
  static final FirebaseGroupService instance = FirebaseGroupService._();

  bool _isReady = false;
  bool get isReady => _isReady;

  Future<void> initialize() async {
    if (_isReady) return;
    if (!DefaultFirebaseOptions.isConfigured) {
      _isReady = false;
      return;
    }
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      _isReady = true;
    } catch (e) {
      debugPrint('Firebase initialization skipped: $e');
      _isReady = false;
    }
  }

  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  User? get currentUser => _isReady ? _auth.currentUser : null;

  Stream<User?> authStateChanges() {
    if (!_isReady) return Stream<User?>.value(null);
    return _auth.authStateChanges();
  }

  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) async {
    return _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<UserCredential> signUpWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await cred.user?.updateDisplayName(name.trim());
    if (cred.user != null) {
      await _db.collection('users').doc(cred.user!.uid).set({
        'name': name.trim(),
        'email': email.trim(),
        'createdAt': DateTime.now().toIso8601String(),
      }, SetOptions(merge: true));
    }
    return cred;
  }

  Future<UserCredential> signInWithGoogle() async {
    if (kIsWeb) {
      final provider = GoogleAuthProvider();
      return _auth.signInWithPopup(provider);
    }

    await GoogleSignIn.instance.initialize();
    final account = await GoogleSignIn.instance.authenticate();
    final idToken = account.authentication.idToken;
    final authz = await account.authorizationClient.authorizationForScopes(
      const ['email', 'profile'],
    );
    final credential = GoogleAuthProvider.credential(
      idToken: idToken,
      accessToken: authz?.accessToken,
    );
    final userCred = await _auth.signInWithCredential(credential);
    if (userCred.user != null) {
      await _db.collection('users').doc(userCred.user!.uid).set({
        'name': userCred.user!.displayName ?? account.displayName ?? 'Student',
        'email': userCred.user!.email ?? account.email,
        'updatedAt': DateTime.now().toIso8601String(),
      }, SetOptions(merge: true));
    }
    return userCred;
  }

  Future<void> signOut() async {
    if (!_isReady) return;
    await _auth.signOut();
  }

  static String generateInviteCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rand = Random.secure();
    return List.generate(6, (_) => chars[rand.nextInt(chars.length)]).join();
  }

  Future<ClassGroup> createGroup({
    required String name,
    required String description,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('User must be signed in to create a group');
    }

    final code = generateInviteCode();
    final docRef = _db.collection('groups').doc();
    final group = ClassGroup(
      id: docRef.id,
      name: name.trim(),
      description: description.trim(),
      inviteCode: code,
      adminId: user.uid,
      adminName: user.displayName?.isNotEmpty == true
          ? user.displayName!
          : (user.email ?? 'Admin'),
      memberIds: [user.uid],
      createdAt: DateTime.now(),
    );
    await docRef.set(group.toMap());
    return group;
  }

  Future<ClassGroup?> joinGroupByCode(String inviteCode) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('User must be signed in to join a group');
    }

    final normalized = inviteCode.trim().toUpperCase();
    final query = await _db
        .collection('groups')
        .where('inviteCode', isEqualTo: normalized)
        .limit(1)
        .get();

    if (query.docs.isEmpty) return null;

    final doc = query.docs.first;
    await doc.reference.update({
      'memberIds': FieldValue.arrayUnion([user.uid]),
    });

    final updated = await doc.reference.get();
    return ClassGroup.fromMap(updated.id, updated.data()!);
  }

  Stream<List<ClassGroup>> watchMyGroups() {
    final user = currentUser;
    if (!_isReady || user == null) {
      return Stream<List<ClassGroup>>.value(const []);
    }
    return _db
        .collection('groups')
        .where('memberIds', arrayContains: user.uid)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => ClassGroup.fromMap(d.id, d.data()))
              .toList(),
        );
  }

  /// Publishes a task as the Class Admin so every member receives it automatically.
  Future<void> publishGroupAssignment({
    required ClassGroup group,
    required String title,
    required String subject,
    required String description,
    required DateTime dueDate,
    required TaskPriority priority,
  }) async {
    final user = _auth.currentUser;
    if (user == null || user.uid != group.adminId) {
      throw StateError('Only the group Admin can publish assignments');
    }

    await _db
        .collection('groups')
        .doc(group.id)
        .collection('assignments')
        .add({
      'title': title.trim(),
      'subject': subject.trim(),
      'description': description.trim(),
      'dueDate': dueDate.toIso8601String(),
      'priority': priority.name,
      'groupId': group.id,
      'groupName': group.name,
      'publishedBy': user.uid,
      'createdAt': DateTime.now().toIso8601String(),
    });
  }

  Stream<List<TaskItem>> watchGroupAssignments(ClassGroup group) {
    if (!_isReady) return Stream<List<TaskItem>>.value(const []);
    return _db
        .collection('groups')
        .doc(group.id)
        .collection('assignments')
        .orderBy('dueDate')
        .snapshots()
        .map(
          (snap) => snap.docs.map((doc) {
            final data = doc.data();
            return TaskItem(
              id: 'grp_${group.id}_${doc.id}',
              title: (data['title'] as String?) ?? '',
              subject: (data['subject'] as String?) ?? '',
              description: (data['description'] as String?) ?? '',
              dueDate: DateTime.tryParse(data['dueDate'] as String? ?? '') ??
                  DateTime.now().add(const Duration(days: 1)),
              priority: TaskPriority.values.firstWhere(
                (p) => p.name == data['priority'],
                orElse: () => TaskPriority.high,
              ),
              groupId: group.id,
              groupName: group.name,
              createdAt:
                  DateTime.tryParse(data['createdAt'] as String? ?? '') ??
                      DateTime.now(),
            );
          }).toList(),
        );
  }

  Stream<List<ChatMessage>> watchMessages(String groupId) {
    if (!_isReady) return Stream<List<ChatMessage>>.value(const []);
    return _db
        .collection('groups')
        .doc(groupId)
        .collection('messages')
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => ChatMessage.fromMap(d.id, d.data()))
              .toList(),
        );
  }

  Future<void> sendMessage({
    required String groupId,
    required String text,
    ChatMessageType type = ChatMessageType.text,
    String? mediaUrl,
    int? mediaSizeBytes,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('User must be signed in to send messages');
    }

    final msg = ChatMessage(
      id: '',
      senderId: user.uid,
      senderName: user.displayName?.isNotEmpty == true
          ? user.displayName!
          : (user.email ?? 'Student'),
      text: text.trim(),
      type: type,
      mediaUrl: mediaUrl,
      mediaSizeBytes: mediaSizeBytes,
      createdAt: DateTime.now(),
    );

    await _db
        .collection('groups')
        .doc(groupId)
        .collection('messages')
        .add(msg.toMap());
  }
}
