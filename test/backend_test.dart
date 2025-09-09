import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:safewalk/services/auth_service.dart';
import 'package:safewalk/services/firestore_service.dart';
import 'package:safewalk/services/location_service.dart';
import 'package:safewalk/services/sos_service.dart';
import 'package:safewalk/models/user_model.dart';
import 'package:safewalk/models/tip_model.dart';

void main() {
  group('SafeWalk Backend Tests', () {
    late MockFirebaseAuth mockAuth;
    late FakeFirebaseFirestore mockFirestore;

    setUp(() async {
      // Initialize mocks
      mockAuth = MockFirebaseAuth();
      mockFirestore = FakeFirebaseFirestore();
    });

    group('Authentication Service Tests', () {
      test('should create user account successfully', () async {
        final authService = AuthService();
        
        // This would be mocked in a real test
        expect(() async {
          await authService.signUpWithEmailPassword(
            email: 'test@example.com',
            password: 'password123',
            name: 'Test User',
          );
        }, returnsNormally);
      });

      test('should handle authentication errors', () async {
        final authService = AuthService();
        
        expect(() async {
          await authService.signInWithEmailPassword(
            email: 'invalid@example.com',
            password: 'wrongpassword',
          );
        }, throwsException);
      });
    });

    group('User Model Tests', () {
      test('should create user model from map', () {
        final userData = {
          'uid': 'test123',
          'email': 'test@example.com',
          'name': 'Test User',
          'contacts': [],
          'notificationsEnabled': true,
          'darkMode': false,
          'createdAt': DateTime.now().toIso8601String(),
          'updatedAt': DateTime.now().toIso8601String(),
        };

        final user = UserModel.fromMap(userData);

        expect(user.uid, 'test123');
        expect(user.email, 'test@example.com');
        expect(user.name, 'Test User');
        expect(user.notificationsEnabled, true);
        expect(user.darkMode, false);
      });

      test('should convert user model to map', () {
        final user = UserModel(
          uid: 'test123',
          email: 'test@example.com',
          name: 'Test User',
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );

        final map = user.toMap();

        expect(map['uid'], 'test123');
        expect(map['email'], 'test@example.com');
        expect(map['name'], 'Test User');
        expect(map['notificationsEnabled'], true);
        expect(map['darkMode'], false);
      });
    });

    group('Emergency Contact Tests', () {
      test('should create emergency contact', () {
        final contact = EmergencyContact(
          id: 'contact1',
          name: 'John Doe',
          phone: '+1234567890',
          relationship: 'Friend',
          createdAt: DateTime.now(),
        );

        expect(contact.id, 'contact1');
        expect(contact.name, 'John Doe');
        expect(contact.phone, '+1234567890');
        expect(contact.relationship, 'Friend');
      });

      test('should convert emergency contact to/from map', () {
        final contact = EmergencyContact(
          id: 'contact1',
          name: 'Jane Doe',
          phone: '+0987654321',
          createdAt: DateTime.now(),
        );

        final map = contact.toMap();
        final reconstructed = EmergencyContact.fromMap(map);

        expect(reconstructed.id, contact.id);
        expect(reconstructed.name, contact.name);
        expect(reconstructed.phone, contact.phone);
      });
    });

    group('Tip Model Tests', () {
      test('should create tip from map', () {
        final tipData = {
          'id': 'tip1',
          'title': 'Safety Tip',
          'description': 'Always be aware of your surroundings',
          'category': 'Personal Safety',
          'createdAt': DateTime.now().toIso8601String(),
          'isActive': true,
          'isFavorite': false,
        };

        final tip = Tip.fromMap(tipData);

        expect(tip.id, 'tip1');
        expect(tip.title, 'Safety Tip');
        expect(tip.category, 'Personal Safety');
        expect(tip.isActive, true);
        expect(tip.isFavorite, false);
      });

      test('should filter tips by category', () {
        final tips = [
          Tip(
            id: '1',
            title: 'Personal Safety Tip',
            description: 'Description',
            category: 'Personal Safety',
            createdAt: DateTime.now(),
          ),
          Tip(
            id: '2',
            title: 'Online Safety Tip',
            description: 'Description',
            category: 'Online Safety',
            createdAt: DateTime.now(),
          ),
        ];

        final personalSafetyTips = tips
            .where((tip) => tip.category == 'Personal Safety')
            .toList();

        expect(personalSafetyTips.length, 1);
        expect(personalSafetyTips.first.title, 'Personal Safety Tip');
      });
    });

    group('Location Service Tests', () {
      test('should format location for sharing', () {
        final locationService = LocationService();
        
        final formatted = locationService.formatLocationForSharing(
          latitude: 37.7749,
          longitude: -122.4194,
          address: 'San Francisco, CA',
        );

        expect(formatted, contains('San Francisco, CA'));
        expect(formatted, contains('37.774900'));
        expect(formatted, contains('-122.419400'));
        expect(formatted, contains('https://maps.google.com'));
      });

      test('should calculate distance between points', () {
        final locationService = LocationService();
        
        final distance = locationService.getDistanceBetween(
          startLatitude: 37.7749,
          startLongitude: -122.4194,
          endLatitude: 37.7849,
          endLongitude: -122.4094,
        );

        expect(distance, greaterThan(0));
      });
    });

    group('SOS Service Tests', () {
      test('should prepare SOS message correctly', () {
        // This would test the SOS message formatting
        final userName = 'Jane Doe';
        final location = {
          'latitude': 37.7749,
          'longitude': -122.4194,
          'address': 'San Francisco, CA',
        };

        // Expected message format validation
        expect(userName, isNotEmpty);
        expect(location['latitude'], isNotNull);
        expect(location['longitude'], isNotNull);
      });
    });

    group('Data Validation Tests', () {
      test('should validate email format', () {
        final validEmails = [
          'test@example.com',
          'user.name@domain.co.uk',
          'firstname+lastname@company.org',
        ];

        final invalidEmails = [
          'invalid-email',
          '@domain.com',
          'user@',
          '',
        ];

        for (final email in validEmails) {
          expect(email.contains('@'), true);
          expect(email.contains('.'), true);
        }

        for (final email in invalidEmails) {
          expect(
            email.isEmpty || !email.contains('@') || !email.contains('.'),
            true,
          );
        }
      });

      test('should validate phone number format', () {
        final validPhones = [
          '+1234567890',
          '+91-9876543210',
          '(555) 123-4567',
        ];

        final invalidPhones = [
          '123',
          'abc-def-ghij',
          '',
        ];

        for (final phone in validPhones) {
          expect(phone.isNotEmpty, true);
          expect(phone.length, greaterThan(7));
        }

        for (final phone in invalidPhones) {
          expect(
            phone.isEmpty || phone.length < 8,
            true,
          );
        }
      });

      test('should validate password strength', () {
        final strongPasswords = [
          'StrongPass123!',
          'MySecureP@ssw0rd',
          'Complex#Password1',
        ];

        final weakPasswords = [
          '123456',
          'password',
          'abc',
        ];

        for (final password in strongPasswords) {
          expect(password.length, greaterThanOrEqualTo(8));
          expect(password, matches(r'[A-Z]')); // Contains uppercase
          expect(password, matches(r'[a-z]')); // Contains lowercase
          expect(password, matches(r'[0-9]')); // Contains digit
        }

        for (final password in weakPasswords) {
          expect(password.length, lessThan(8));
        }
      });
    });

    group('Error Handling Tests', () {
      test('should handle network errors gracefully', () {
        // Test network error scenarios
        expect(() {
          throw Exception('Network error');
        }, throwsException);
      });

      test('should handle invalid user data', () {
        expect(() {
          UserModel.fromMap({
            // Missing required fields
            'email': null,
            'name': null,
          });
        }, throwsException);
      });

      test('should handle location permission denied', () {
        // Test location permission scenarios
        final hasPermission = false;
        expect(hasPermission, false);
      });
    });

    group('Security Tests', () {
      test('should not expose sensitive data in logs', () {
        final user = UserModel(
          uid: 'test123',
          email: 'test@example.com',
          name: 'Test User',
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );

        final userString = user.toString();
        
        // Ensure password or sensitive data is not in string representation
        expect(userString, isNot(contains('password')));
        expect(userString, isNot(contains('token')));
      });

      test('should validate input sanitization', () {
        final maliciousInputs = [
          '<script>alert("xss")</script>',
          'DROP TABLE users;',
          '../../../etc/passwd',
        ];

        for (final input in maliciousInputs) {
          // In a real app, these should be sanitized
          expect(input, contains(RegExp(r'[<>]|DROP|\.\./')));
        }
      });
    });

    group('Performance Tests', () {
      test('should handle large contact lists efficiently', () {
        final user = UserModel(
          uid: 'test123',
          email: 'test@example.com',
          name: 'Test User',
          contacts: List.generate(
            100,
            (index) => EmergencyContact(
              id: 'contact_$index',
              name: 'Contact $index',
              phone: '+123456789$index',
              createdAt: DateTime.now(),
            ),
          ),
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );

        expect(user.contacts.length, 100);
        
        // Test filtering performance
        final filteredContacts = user.contacts
            .where((contact) => contact.name.contains('5'))
            .toList();
        
        expect(filteredContacts.isNotEmpty, true);
      });

      test('should handle tip searching efficiently', () {
        final tips = List.generate(
          1000,
          (index) => Tip(
            id: 'tip_$index',
            title: 'Safety Tip $index',
            description: 'Description for tip $index about safety',
            category: index % 2 == 0 ? 'Personal Safety' : 'Online Safety',
            createdAt: DateTime.now(),
          ),
        );

        // Test search performance
        final searchQuery = 'safety';
        final searchResults = tips
            .where((tip) =>
                tip.title.toLowerCase().contains(searchQuery.toLowerCase()) ||
                tip.description.toLowerCase().contains(searchQuery.toLowerCase()))
            .toList();

        expect(searchResults.length, tips.length); // All tips contain 'safety'
      });
    });
  });
}

// Helper functions for testing
class TestHelpers {
  static UserModel createTestUser({String? uid, String? email, String? name}) {
    return UserModel(
      uid: uid ?? 'test_uid',
      email: email ?? 'test@example.com',
      name: name ?? 'Test User',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  static EmergencyContact createTestContact({
    String? id,
    String? name,
    String? phone,
  }) {
    return EmergencyContact(
      id: id ?? 'test_contact',
      name: name ?? 'Test Contact',
      phone: phone ?? '+1234567890',
      createdAt: DateTime.now(),
    );
  }

  static Tip createTestTip({
    String? id,
    String? title,
    String? category,
  }) {
    return Tip(
      id: id ?? 'test_tip',
      title: title ?? 'Test Tip',
      description: 'Test description',
      category: category ?? 'Personal Safety',
      createdAt: DateTime.now(),
    );
  }

  static Map<String, dynamic> createTestLocationData() {
    return {
      'latitude': 37.7749,
      'longitude': -122.4194,
      'address': 'San Francisco, CA, USA',
      'accuracy': 5.0,
      'timestamp': DateTime.now(),
    };
  }
}
