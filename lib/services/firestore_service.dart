import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';
import '../models/user_model.dart';
import '../models/tip_model.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Get current user ID
  String? get currentUserId => _auth.currentUser?.uid;

  // User Management

  // Get user data
  Future<UserModel?> getUserData(String uid) async {
    try {
      DocumentSnapshot doc = await _firestore
          .collection('users')
          .doc(uid)
          .get();
      if (doc.exists) {
        return UserModel.fromMap(doc.data() as Map<String, dynamic>);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get user data: $e');
    }
  }

  // Get current user data stream
  Stream<UserModel?> getCurrentUserStream() {
    if (currentUserId == null) return Stream.value(null);

    return _firestore.collection('users').doc(currentUserId).snapshots().map((
      doc,
    ) {
      if (doc.exists) {
        return UserModel.fromMap(doc.data() as Map<String, dynamic>);
      }
      return null;
    });
  }

  // Update user profile
  Future<void> updateUserProfile(UserModel user) async {
    try {
      if (currentUserId == null) throw Exception('User not logged in');

      final updatedUser = user.copyWith(updatedAt: DateTime.now());

      await _firestore
          .collection('users')
          .doc(currentUserId)
          .update(updatedUser.toMap());
    } catch (e) {
      throw Exception('Failed to update profile: $e');
    }
  }

  // Update specific user fields
  Future<void> updateUserField(String field, dynamic value) async {
    try {
      if (currentUserId == null) throw Exception('User not logged in');

      await _firestore.collection('users').doc(currentUserId).update({
        field: value,
        'updatedAt': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      throw Exception('Failed to update $field: $e');
    }
  }

  // Upload profile image
  Future<String> uploadProfileImage(File imageFile) async {
    try {
      if (currentUserId == null) throw Exception('User not logged in');

      // Create reference to Firebase Storage
      Reference ref = _storage
          .ref()
          .child('profile_images')
          .child('$currentUserId.jpg');

      // Upload file
      UploadTask uploadTask = ref.putFile(imageFile);
      TaskSnapshot snapshot = await uploadTask;

      // Get download URL
      String downloadUrl = await snapshot.ref.getDownloadURL();

      // Update user profile with new image URL
      await updateUserField('profileImagePath', downloadUrl);

      return downloadUrl;
    } catch (e) {
      throw Exception('Failed to upload profile image: $e');
    }
  }

  // Emergency Contacts Management

  // Add emergency contact
  Future<void> addEmergencyContact(EmergencyContact contact) async {
    try {
      if (currentUserId == null) throw Exception('User not logged in');

      // Get current user data
      UserModel? user = await getUserData(currentUserId!);
      if (user == null) throw Exception('User data not found');

      // Add new contact to the list
      List<EmergencyContact> updatedContacts = List.from(user.contacts);
      updatedContacts.add(contact);

      // Update user document
      await updateUserField(
        'contacts',
        updatedContacts.map((c) => c.toMap()).toList(),
      );
    } catch (e) {
      throw Exception('Failed to add emergency contact: $e');
    }
  }

  // Update emergency contact
  Future<void> updateEmergencyContact(EmergencyContact updatedContact) async {
    try {
      if (currentUserId == null) throw Exception('User not logged in');

      // Get current user data
      UserModel? user = await getUserData(currentUserId!);
      if (user == null) throw Exception('User data not found');

      // Update the specific contact
      List<EmergencyContact> updatedContacts = user.contacts.map((contact) {
        if (contact.id == updatedContact.id) {
          return updatedContact;
        }
        return contact;
      }).toList();

      // Update user document
      await updateUserField(
        'contacts',
        updatedContacts.map((c) => c.toMap()).toList(),
      );
    } catch (e) {
      throw Exception('Failed to update emergency contact: $e');
    }
  }

  // Delete emergency contact
  Future<void> deleteEmergencyContact(String contactId) async {
    try {
      if (currentUserId == null) throw Exception('User not logged in');

      // Get current user data
      UserModel? user = await getUserData(currentUserId!);
      if (user == null) throw Exception('User data not found');

      // Remove contact from the list
      List<EmergencyContact> updatedContacts = user.contacts
          .where((contact) => contact.id != contactId)
          .toList();

      // Update user document
      await updateUserField(
        'contacts',
        updatedContacts.map((c) => c.toMap()).toList(),
      );
    } catch (e) {
      throw Exception('Failed to delete emergency contact: $e');
    }
  }

  // Tips Management

  // Get all tips
  Future<List<Tip>> getAllTips() async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection('tips')
          .where('isActive', isEqualTo: true)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => Tip.fromMap(doc.data() as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception('Failed to get tips: $e');
    }
  }

  // Get tips by category
  Future<List<Tip>> getTipsByCategory(String category) async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection('tips')
          .where('isActive', isEqualTo: true)
          .where('category', isEqualTo: category)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => Tip.fromMap(doc.data() as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception('Failed to get tips by category: $e');
    }
  }

  // Get tips stream
  Stream<List<Tip>> getTipsStream() {
    return _firestore
        .collection('tips')
        .where('isActive', isEqualTo: true)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => Tip.fromMap(doc.data())).toList(),
        );
  }

  // Add tip (admin function)
  Future<void> addTip(Tip tip) async {
    try {
      await _firestore.collection('tips').doc(tip.id).set(tip.toMap());
    } catch (e) {
      throw Exception('Failed to add tip: $e');
    }
  }

  // SOS Log Management

  // Log SOS alert
  Future<void> logSOSAlert({
    required double latitude,
    required double longitude,
    required String address,
    required List<String> contactsNotified,
  }) async {
    try {
      if (currentUserId == null) throw Exception('User not logged in');

      await _firestore.collection('sos_logs').add({
        'userId': currentUserId,
        'latitude': latitude,
        'longitude': longitude,
        'address': address,
        'contactsNotified': contactsNotified,
        'timestamp': DateTime.now().toIso8601String(),
        'status': 'sent',
      });
    } catch (e) {
      throw Exception('Failed to log SOS alert: $e');
    }
  }

  // Get user's SOS history
  Future<List<Map<String, dynamic>>> getSOSHistory() async {
    try {
      if (currentUserId == null) throw Exception('User not logged in');

      QuerySnapshot snapshot = await _firestore
          .collection('sos_logs')
          .where('userId', isEqualTo: currentUserId)
          .orderBy('timestamp', descending: true)
          .limit(20)
          .get();

      return snapshot.docs
          .map((doc) => doc.data() as Map<String, dynamic>)
          .toList();
    } catch (e) {
      throw Exception('Failed to get SOS history: $e');
    }
  }

  // Initialize default tips (call this once to populate the database)
  Future<void> initializeDefaultTips() async {
    final List<Map<String, dynamic>> defaultTips = [
      {
        'id': 'tip_001',
        'title': 'Trust Your Instincts',
        'description':
            'If a situation feels wrong, trust your gut feeling and remove yourself from the situation immediately.',
        'category': 'Personal Safety',
        'createdAt': DateTime.now().toIso8601String(),
        'isActive': true,
      },
      {
        'id': 'tip_002',
        'title': 'Stay Alert in Public',
        'description':
            'Keep your head up, avoid using headphones in isolated areas, and be aware of your surroundings.',
        'category': 'Personal Safety',
        'createdAt': DateTime.now().toIso8601String(),
        'isActive': true,
      },
      {
        'id': 'tip_003',
        'title': 'Share Your Location',
        'description':
            'Always tell someone where you\'re going and when you expect to return, especially when traveling alone.',
        'category': 'Travel Safety',
        'createdAt': DateTime.now().toIso8601String(),
        'isActive': true,
      },
      {
        'id': 'tip_004',
        'title': 'Secure Your Social Media',
        'description':
            'Avoid sharing your real-time location on social media and keep your personal information private.',
        'category': 'Online Safety',
        'createdAt': DateTime.now().toIso8601String(),
        'isActive': true,
      },
      {
        'id': 'tip_005',
        'title': 'Emergency Preparedness',
        'description':
            'Keep emergency numbers saved in your phone and practice using your safety apps regularly.',
        'category': 'Emergency Handling',
        'createdAt': DateTime.now().toIso8601String(),
        'isActive': true,
      },
    ];

    try {
      WriteBatch batch = _firestore.batch();

      for (var tipData in defaultTips) {
        DocumentReference tipRef = _firestore
            .collection('tips')
            .doc(tipData['id']);
        batch.set(tipRef, tipData);
      }

      await batch.commit();
    } catch (e) {
      throw Exception('Failed to initialize default tips: $e');
    }
  }

  // 🔥 REAL-TIME LOCATION SHARING METHODS

  // Start live location sharing session
  Future<String> startLocationSharing({
    required String sessionName,
    Duration? duration,
    List<String>? sharedWithUserIds,
  }) async {
    try {
      if (currentUserId == null) throw Exception('User not logged in');

      final sessionId = _firestore.collection('location_sessions').doc().id;
      final sessionData = {
        'sessionId': sessionId,
        'userId': currentUserId,
        'sessionName': sessionName,
        'isActive': true,
        'startTime': DateTime.now().toIso8601String(),
        'endTime': duration != null
            ? DateTime.now().add(duration).toIso8601String()
            : null,
        'sharedWith': sharedWithUserIds ?? [],
        'lastUpdate': DateTime.now().toIso8601String(),
        'currentLocation': null, // Will be updated with real location
      };

      await _firestore
          .collection('location_sessions')
          .doc(sessionId)
          .set(sessionData);

      return sessionId;
    } catch (e) {
      throw Exception('Failed to start location sharing: $e');
    }
  }

  // Update location in real-time for active session
  Future<void> updateLocationInSession({
    required String sessionId,
    required double latitude,
    required double longitude,
    double? accuracy,
    double? speed,
    String? address,
  }) async {
    try {
      final locationData = {
        'latitude': latitude,
        'longitude': longitude,
        'accuracy': accuracy,
        'speed': speed,
        'address': address,
        'timestamp': DateTime.now().toIso8601String(),
      };

      await _firestore.collection('location_sessions').doc(sessionId).update({
        'currentLocation': locationData,
        'lastUpdate': DateTime.now().toIso8601String(),
      });

      // Also store in location history
      await _firestore
          .collection('location_sessions')
          .doc(sessionId)
          .collection('location_history')
          .add(locationData);
    } catch (e) {
      throw Exception('Failed to update location: $e');
    }
  }

  // Stop location sharing session
  Future<void> stopLocationSharing(String sessionId) async {
    try {
      await _firestore.collection('location_sessions').doc(sessionId).update({
        'isActive': false,
        'endTime': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      throw Exception('Failed to stop location sharing: $e');
    }
  }

  // Get active location sessions for user
  Stream<List<Map<String, dynamic>>> getActiveLocationSessions() {
    if (currentUserId == null) return Stream.value([]);

    return _firestore
        .collection('location_sessions')
        .where('userId', isEqualTo: currentUserId)
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => {'id': doc.id, ...doc.data()})
              .toList(),
        );
  }

  // Watch someone's shared location
  Stream<Map<String, dynamic>?> watchSharedLocation(String sessionId) {
    return _firestore
        .collection('location_sessions')
        .doc(sessionId)
        .snapshots()
        .map((doc) {
          if (doc.exists && doc.data()?['isActive'] == true) {
            return {'id': doc.id, ...doc.data()!};
          }
          return null;
        });
  }

  // Get location sessions shared with current user
  Stream<List<Map<String, dynamic>>> getSharedWithMeSessions() {
    if (currentUserId == null) return Stream.value([]);

    return _firestore
        .collection('location_sessions')
        .where('sharedWith', arrayContains: currentUserId)
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => {'id': doc.id, ...doc.data()})
              .toList(),
        );
  }

  // Update SOS alert with real-time location
  Future<void> updateSOSLocation({
    required String sosId,
    required double latitude,
    required double longitude,
    String? address,
    double? accuracy,
  }) async {
    try {
      await _firestore.collection('sos_logs').doc(sosId).update({
        'currentLocation': {
          'latitude': latitude,
          'longitude': longitude,
          'address': address,
          'accuracy': accuracy,
          'timestamp': DateTime.now().toIso8601String(),
        },
        'lastLocationUpdate': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      throw Exception('Failed to update SOS location: $e');
    }
  }

  // Start SOS with real-time location tracking
  Future<String> startSOSWithLocation({
    required double latitude,
    required double longitude,
    required String address,
    required List<String> contactsNotified,
  }) async {
    try {
      if (currentUserId == null) throw Exception('User not logged in');

      final sosDoc = await _firestore.collection('sos_logs').add({
        'userId': currentUserId,
        'latitude': latitude,
        'longitude': longitude,
        'address': address,
        'contactsNotified': contactsNotified,
        'timestamp': DateTime.now().toIso8601String(),
        'status': 'active', // Changed from 'sent' to 'active'
        'isLocationTracking': true,
        'lastLocationUpdate': DateTime.now().toIso8601String(),
        'currentLocation': {
          'latitude': latitude,
          'longitude': longitude,
          'address': address,
          'timestamp': DateTime.now().toIso8601String(),
        },
      });

      return sosDoc.id;
    } catch (e) {
      throw Exception('Failed to start SOS with location: $e');
    }
  }

  // Stop SOS location tracking
  Future<void> stopSOSTracking(String sosId) async {
    try {
      await _firestore.collection('sos_logs').doc(sosId).update({
        'status': 'completed',
        'isLocationTracking': false,
        'endTime': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      throw Exception('Failed to stop SOS tracking: $e');
    }
  }

  // Generic Methods for New Features

  // Add document to any collection
  Future<void> addDocument({
    required String collection,
    required String documentId,
    required Map<String, dynamic> data,
  }) async {
    try {
      await _firestore.collection(collection).doc(documentId).set(data);
    } catch (e) {
      throw Exception('Failed to add document: $e');
    }
  }

  // Update document in any collection
  Future<void> updateDocument({
    required String collection,
    required String documentId,
    required Map<String, dynamic> data,
  }) async {
    try {
      await _firestore.collection(collection).doc(documentId).update(data);
    } catch (e) {
      throw Exception('Failed to update document: $e');
    }
  }

  // Get documents from collection with filters
  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>>
  getCollectionDocuments({
    required String collection,
    Map<String, dynamic>? where,
    String? orderBy,
    bool descending = false,
    int? limit,
  }) async {
    try {
      Query<Map<String, dynamic>> query = _firestore.collection(collection);

      // Apply where conditions
      if (where != null) {
        where.forEach((field, value) {
          query = query.where(field, isEqualTo: value);
        });
      }

      // Apply ordering
      if (orderBy != null) {
        query = query.orderBy(orderBy, descending: descending);
      }

      // Apply limit
      if (limit != null) {
        query = query.limit(limit);
      }

      final querySnapshot = await query.get();
      return querySnapshot.docs;
    } catch (e) {
      throw Exception('Failed to get documents: $e');
    }
  }

  // Delete document from any collection
  Future<void> deleteDocument({
    required String collection,
    required String documentId,
  }) async {
    try {
      await _firestore.collection(collection).doc(documentId).delete();
    } catch (e) {
      throw Exception('Failed to delete document: $e');
    }
  }
}
