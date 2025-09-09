import 'package:flutter/material.dart';
import 'dart:io';
import '../models/user_model.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';

class UserProvider with ChangeNotifier {
  UserModel? _user;
  bool _isLoading = false;
  String? _error;

  final FirestoreService _firestoreService = FirestoreService();
  final AuthService _authService = AuthService();

  // Getters
  UserModel? get user => _user;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isLoggedIn => _user != null && _authService.currentUser != null;

  void _setLoading(bool loading) {
    _isLoading = loading;
    Future.microtask(() {
      notifyListeners();
    });
  }

  void _setError(String? error) {
    _error = error;
    Future.microtask(() => notifyListeners());
  }

  // Initialize user (call this when app starts)
  Future<void> initializeUser() async {
    try {
      _setLoading(true);
      _setError(null);

      if (_authService.currentUser != null) {
        await loadCurrentUser();
      }
    } catch (e) {
      _setError('Failed to initialize user: $e');
    } finally {
      _setLoading(false);
    }
  }

  // Load current user data
  Future<void> loadCurrentUser() async {
    try {
      _setLoading(true);
      _setError(null);

      String? uid = _authService.currentUser?.uid;
      if (uid != null) {
        UserModel? userData = await _firestoreService.getUserData(uid);
        if (userData != null) {
          _user = userData;
          notifyListeners();
        }
      }
    } catch (e) {
      _setError('Failed to load user data: $e');
    } finally {
      _setLoading(false);
    }
  }

  // Set user (after login/signup)
  void setUser(UserModel user) {
    _user = user;
    _setError(null);
    notifyListeners();
  }

  // Update user profile
  Future<void> updateProfile({
    String? name,
    String? phone,
    String? address,
  }) async {
    try {
      if (_user == null) throw Exception('No user logged in');

      _setLoading(true);
      _setError(null);

      UserModel updatedUser = _user!.copyWith(
        name: name ?? _user!.name,
        phone: phone ?? _user!.phone,
        address: address ?? _user!.address,
        updatedAt: DateTime.now(),
      );

      await _firestoreService.updateUserProfile(updatedUser);
      _user = updatedUser;
      notifyListeners();
    } catch (e) {
      _setError('Failed to update profile: $e');
    } finally {
      _setLoading(false);
    }
  }

  // Update profile image
  Future<void> updateProfileImage(File imageFile) async {
    try {
      if (_user == null) throw Exception('No user logged in');

      _setLoading(true);
      _setError(null);

      String imageUrl = await _firestoreService.uploadProfileImage(imageFile);

      UserModel updatedUser = _user!.copyWith(
        profileImagePath: imageUrl,
        updatedAt: DateTime.now(),
      );

      _user = updatedUser;
      notifyListeners();
    } catch (e) {
      _setError('Failed to update profile image: $e');
    } finally {
      _setLoading(false);
    }
  }

  // Update notifications setting
  Future<void> updateNotificationsEnabled(bool enabled) async {
    try {
      if (_user == null) throw Exception('No user logged in');

      _setLoading(true);
      _setError(null);

      await _firestoreService.updateUserField('notificationsEnabled', enabled);

      _user = _user!.copyWith(
        notificationsEnabled: enabled,
        updatedAt: DateTime.now(),
      );
      notifyListeners();
    } catch (e) {
      _setError('Failed to update notifications setting: $e');
    } finally {
      _setLoading(false);
    }
  }

  // Update dark mode setting
  Future<void> updateDarkMode(bool darkMode) async {
    try {
      if (_user == null) throw Exception('No user logged in');

      _setLoading(true);
      _setError(null);

      await _firestoreService.updateUserField('darkMode', darkMode);

      _user = _user!.copyWith(darkMode: darkMode, updatedAt: DateTime.now());
      notifyListeners();
    } catch (e) {
      _setError('Failed to update dark mode setting: $e');
    } finally {
      _setLoading(false);
    }
  }

  // Add emergency contact
  Future<void> addEmergencyContact(EmergencyContact contact) async {
    try {
      if (_user == null) throw Exception('No user logged in');

      _setLoading(true);
      _setError(null);

      // Add to Firestore first
      await _firestoreService.addEmergencyContact(contact);

      // Update local state
      List<EmergencyContact> updatedContacts = List.from(_user!.contacts);
      updatedContacts.add(contact);

      _user = _user!.copyWith(
        contacts: updatedContacts,
        updatedAt: DateTime.now(),
      );

      // Notify listeners to update UI
      notifyListeners();

      // Optionally reload user data from Firestore to ensure consistency
      await loadCurrentUser();
    } catch (e) {
      _setError('Failed to add emergency contact: $e');
      rethrow; // Re-throw so UI can handle the error
    } finally {
      _setLoading(false);
    }
  }

  // Update emergency contact
  Future<void> updateEmergencyContact(EmergencyContact updatedContact) async {
    try {
      if (_user == null) throw Exception('No user logged in');

      _setLoading(true);
      _setError(null);

      // Update in Firestore first
      await _firestoreService.updateEmergencyContact(updatedContact);

      // Update local state
      List<EmergencyContact> updatedContacts = _user!.contacts.map((contact) {
        if (contact.id == updatedContact.id) {
          return updatedContact;
        }
        return contact;
      }).toList();

      _user = _user!.copyWith(
        contacts: updatedContacts,
        updatedAt: DateTime.now(),
      );

      // Notify listeners to update UI
      notifyListeners();

      // Reload user data to ensure consistency
      await loadCurrentUser();
    } catch (e) {
      _setError('Failed to update emergency contact: $e');
      rethrow; // Re-throw so UI can handle the error
    } finally {
      _setLoading(false);
    }
  }

  // Delete emergency contact
  Future<void> deleteEmergencyContact(String contactId) async {
    try {
      if (_user == null) throw Exception('No user logged in');

      _setLoading(true);
      _setError(null);

      // Delete from Firestore first
      await _firestoreService.deleteEmergencyContact(contactId);

      // Update local state
      List<EmergencyContact> updatedContacts = _user!.contacts
          .where((contact) => contact.id != contactId)
          .toList();

      _user = _user!.copyWith(
        contacts: updatedContacts,
        updatedAt: DateTime.now(),
      );

      // Notify listeners to update UI
      notifyListeners();

      // Reload user data to ensure consistency
      await loadCurrentUser();
    } catch (e) {
      _setError('Failed to delete emergency contact: $e');
      rethrow; // Re-throw so UI can handle the error
    } finally {
      _setLoading(false);
    }
  }

  // Clear user data (on logout)
  void clearUser() {
    _user = null;
    _error = null;
    _isLoading = false;
    notifyListeners();
  }

  // Refresh user data
  Future<void> refreshUserData() async {
    await loadCurrentUser();
  }

  // Get user's emergency contacts
  List<EmergencyContact> get emergencyContacts => _user?.contacts ?? [];

  // Check if user has emergency contacts
  bool get hasEmergencyContacts => emergencyContacts.isNotEmpty;

  // Get primary emergency contact
  EmergencyContact? get primaryEmergencyContact =>
      hasEmergencyContacts ? emergencyContacts.first : null;
}
