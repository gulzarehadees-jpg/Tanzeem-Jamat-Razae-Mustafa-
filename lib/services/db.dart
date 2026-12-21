import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../models/profile.dart';

typedef Json = Map<String, dynamic>;
typedef DocList = List<QueryDocumentSnapshot<Json>>;

/// All Firestore and Storage calls live here.
/// Security is enforced by firestore.rules and storage.rules.
class Db {
  Db._();

  static final FirebaseFirestore _fs = FirebaseFirestore.instance;

  static CollectionReference<Json> get _users => _fs.collection('users');
  static CollectionReference<Json> get _channels => _fs.collection('channels');
  static CollectionReference<Json> get _posts => _fs.collection('posts');

  // ---------- Profile and users ----------

  static Stream<Profile> profile(String uid) {
    return _users.doc(uid).snapshots().map((s) => Profile.fromDoc(uid, s.data()));
  }

  static Stream<List<Profile>> allUsers() {
    return _users.snapshots().map((q) {
      final list = q.docs.map((d) => Profile.fromDoc(d.id, d.data())).toList();
      list.sort((a, b) => a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()));
      return list;
    });
  }

  static Future<void> saveName(String uid, String name) async {
    await _users.doc(uid).update({'name': name.trim()});
  }

  static Future<void> saveToken(String uid, String token) async {
    await _users.doc(uid).update({'fcmToken': token});
  }

  static Future<void> setRole(String uid, String role) async {
    await _users.doc(uid).update({'role': role});
  }

  static Future<void> setPerms(String uid,
      {required bool moderatePosts, required bool manageChannels}) async {
    await _users.doc(uid).update({
      'subPerms': {'moderatePosts': moderatePosts, 'manageChannels': manageChannels},
    });
  }

  static Future<void> setBlocked(String uid, bool blocked) async {
    await _users.doc(uid).update({'blocked': blocked});
  }

  // ---------- Channels ----------

  static Stream<DocList> channelList() {
    return _channels.orderBy('createdAt', descending: true).snapshots().map((q) => q.docs);
  }

  /// Channel ids the member has joined (or owns).
  static Stream<Set<String>> joinedIds(String uid) {
    return _fs
        .collectionGroup('members')
        .where('uid', isEqualTo: uid)
        .snapshots()
        .map((q) => q.docs
            .map((d) => (d.data()['channelId'] as String?) ?? '')
            .where((id) => id.isNotEmpty)
            .toSet());
  }

  static Future<void> createChannel({
    required String uid,
    required String name,
    required String description,
  }) async {
    final ref = _channels.doc();
    await ref.set({
      'name': name.trim(),
      'description': description.trim(),
      'ownerId': uid,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await joinChannel(ref.id, uid, role: 'owner');
  }

  static Future<void> joinChannel(String channelId, String uid, {String role = 'member'}) async {
    await _channels.doc(channelId).collection('members').doc(uid).set({
      'uid': uid,
      'channelId': channelId,
      'role': role,
      'joinedAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> leaveChannel(String channelId, String uid) async {
    await _channels.doc(channelId).collection('members').doc(uid).delete();
  }

  static Future<void> deleteChannel(String channelId) async {
    await _channels.doc(channelId).delete();
  }

  // ---------- Posts ----------

  static Stream<DocList> feed() {
    return _posts.orderBy('createdAt', descending: true).limit(100).snapshots().map((q) => q.docs);
  }

  static Stream<DocList> channelPosts(String channelId) {
    return _posts.where('channelId', isEqualTo: channelId).limit(100).snapshots().map((q) => q.docs);
  }

  static Future<void> createPost({
    required String channelId,
    required String channelName,
    required String uid,
    required String authorName,
    required String text,
    String? mediaUrl,
    String? mediaType,
  }) async {
    await _posts.add({
      'channelId': channelId,
      'channelName': channelName,
      'authorId': uid,
      'authorName': authorName,
      'text': text.trim(),
      'mediaUrl': mediaUrl,
      'mediaType': mediaType,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> deletePost(String postId) async {
    await _posts.doc(postId).delete();
  }

  static Stream<List<String>> likers(String postId) {
    return _posts.doc(postId).collection('likes').snapshots().map((q) => q.docs.map((d) => d.id).toList());
  }

  static Future<void> setLike(String postId, String uid, bool like) async {
    final ref = _posts.doc(postId).collection('likes').doc(uid);
    if (like) {
      await ref.set({'uid': uid, 'createdAt': FieldValue.serverTimestamp()});
    } else {
      await ref.delete();
    }
  }

  static Stream<DocList> comments(String postId) {
    return _posts.doc(postId).collection('comments').orderBy('createdAt').snapshots().map((q) => q.docs);
  }

  static Future<void> addComment({
    required String postId,
    required String uid,
    required String authorName,
    required String text,
  }) async {
    await _posts.doc(postId).collection('comments').add({
      'authorId': uid,
      'authorName': authorName,
      'text': text.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> deleteComment(String postId, String commentId) async {
    await _posts.doc(postId).collection('comments').doc(commentId).delete();
  }

  // ---------- Media ----------

  /// Uploads a photo or video and returns its download link.
  static Future<String> uploadMedia({
    required String uid,
    required String localPath,
    required bool isVideo,
  }) async {
    final dot = localPath.lastIndexOf('.');
    final ext = (dot >= 0 && dot < localPath.length - 1)
        ? localPath.substring(dot + 1).toLowerCase()
        : (isVideo ? 'mp4' : 'jpg');
    final name = '${DateTime.now().millisecondsSinceEpoch}.$ext';
    final ref = FirebaseStorage.instance.ref('posts/$uid/$name');
    final snap = await ref.putFile(File(localPath), SettableMetadata(contentType: _contentType(ext, isVideo)));
    return snap.ref.getDownloadURL();
  }

  static String _contentType(String ext, bool isVideo) {
    const known = {
      'jpg': 'image/jpeg',
      'jpeg': 'image/jpeg',
      'png': 'image/png',
      'webp': 'image/webp',
      'heic': 'image/heic',
      'gif': 'image/gif',
      'mp4': 'video/mp4',
      'mov': 'video/quicktime',
      '3gp': 'video/3gpp',
      'webm': 'video/webm',
      'mkv': 'video/x-matroska',
    };
    return known[ext] ?? (isVideo ? 'video/mp4' : 'image/jpeg');
  }
}
