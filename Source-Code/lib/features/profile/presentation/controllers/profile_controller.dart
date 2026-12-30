import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:mentorio/core/auth/auth_controller.dart';
import 'package:mentorio/core/errors/failures.dart';
import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/core/services/firebase/firebase_storage_service.dart';
import 'package:mentorio/core/services/firebase/firestore_service.dart';
import 'package:mentorio/core/services/firebase_service.dart';
import 'package:mentorio/core/services/logger_service.dart';
import 'package:mentorio/core/utils/validators.dart';
import 'package:mentorio/features/profile/data/models/user_profile_model.dart';

/// Manages loading, editing, and persisting the user's Mentorio profile
/// and avatar photo to Cloud Firestore and Firebase Storage (with local
/// preview fallback before Firebase is configured).
class ProfileController extends ChangeNotifier {
  ProfileController({
    required LoggerService logger,
    required FirebaseService firebaseService,
    required AuthController authController,
  })  : _logger = logger,
        _firebaseService = firebaseService,
        _authController = authController;

  static const int maxAvatarBytes = 5 * 1024 * 1024; // Matches storage.rules

  static const UserProfileModel defaultProfile = UserProfileModel(
    id: 'local-user',
    name: 'Alex Morgan',
    email: 'alex.morgan@mentorio.example',
    phone: '+1 555 010 2030',
    location: 'Bengaluru, India',
    bio: 'Lifelong learner building scalable cross-platform apps with Mentorio.',
    careerInterests: <String>[
      'Flutter Development',
      'Clean Architecture',
      'System Design',
    ],
    goals: <String>[
      'Flutter Development',
      'Clean Architecture',
      'System Design',
    ],
    educationDegree: 'B.Tech in Computer Science',
    educationInstitution: 'State Institute of Technology',
    employmentTitle: 'Product Engineer',
    employmentCompany: 'Mentorio Labs',
  );

  final LoggerService _logger;
  final FirebaseService _firebaseService;
  final AuthController _authController;

  UserProfileModel? _profile;
  Uint8List? _localPhotoBytes;
  bool _isLoading = false;
  bool _isSaving = false;
  double _uploadProgress = 0;
  String? _errorMessage;

  UserProfileModel get profile =>
      _profile ?? _authController.currentProfile ?? defaultProfile;

  Uint8List? get localPhotoBytes => _localPhotoBytes;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  double get uploadProgress => _uploadProgress;
  String? get errorMessage => _errorMessage;
  bool get isFirebaseConfigured => _firebaseService.isInitialized;

  /// Loads the active user's profile document from Cloud Firestore when
  /// Firebase is configured, or falls back to the local profile.
  Future<void> loadProfile() async {
    final user = _authController.currentUser;
    if (!_firebaseService.isInitialized || user == null) {
      _profile = _profile ?? _authController.currentProfile ?? defaultProfile;
      _errorMessage = null;
      notifyListeners();
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final result = await _firebaseService.firestore.getDocument(
      collection: FirestoreCollections.users,
      docId: user.uid,
    );

    result.fold(
      onSuccess: (doc) {
        if (doc != null) {
          _profile = UserProfileModel.fromJson(doc);
        } else {
          _profile = _authController.currentProfile ??
              UserProfileModel(
                id: user.uid,
                name: user.displayName ?? '',
                email: user.email ?? '',
                phone: user.phoneNumber ?? '',
              );
        }
        _errorMessage = null;
      },
      onFailure: (failure) {
        _errorMessage = failure.message;
        _logger.warning(
          'Failed to load profile: ${failure.message}',
          tag: 'ProfileController',
        );
      },
    );

    _isLoading = false;
    notifyListeners();
  }

  /// Validates and saves editable profile fields to Cloud Firestore.
  ///
  /// When [newPhotoBytes] is supplied, the avatar is uploaded to Firebase
  /// Storage first (`avatars/{uid}/...`) and its download URL is persisted.
  Future<Result<UserProfileModel>> saveProfile({
    required UserProfileModel updatedProfile,
    Uint8List? newPhotoBytes,
    String? newPhotoFileName,
    bool removePhoto = false,
  }) async {
    final nameError = Validators.minLength(
      updatedProfile.name,
      2,
      fieldName: 'Full name',
    );
    if (nameError != null) {
      return ErrorResult<UserProfileModel>(
        ValidationFailure(message: nameError),
      );
    }
    if (updatedProfile.phone.trim().isNotEmpty) {
      final phoneError = Validators.phone(updatedProfile.phone);
      if (phoneError != null) {
        return ErrorResult<UserProfileModel>(
          ValidationFailure(message: phoneError),
        );
      }
    }

    if (newPhotoBytes != null) {
      final photoError = validatePhoto(newPhotoBytes, newPhotoFileName);
      if (photoError != null) {
        return ErrorResult<UserProfileModel>(
          ValidationFailure(message: photoError),
        );
      }
    }

    _isSaving = true;
    _uploadProgress = 0;
    _errorMessage = null;
    notifyListeners();

    var photoUrl = removePhoto ? '' : updatedProfile.photoUrl;

    if (!_firebaseService.isInitialized) {
      final localSaved = updatedProfile.copyWith(
        photoUrl: photoUrl,
        goals: updatedProfile.careerInterests,
        updatedAt: DateTime.now(),
      );
      _profile = localSaved;
      if (removePhoto) {
        _localPhotoBytes = null;
      } else if (newPhotoBytes != null) {
        _localPhotoBytes = newPhotoBytes;
      }
      _isSaving = false;
      notifyListeners();
      return Success<UserProfileModel>(localSaved);
    }

    final user = _authController.currentUser;
    if (user == null) {
      _isSaving = false;
      notifyListeners();
      return const ErrorResult<UserProfileModel>(
        AuthFailure(message: 'Please sign in to save your profile.'),
      );
    }

    // Upload new avatar photo to Firebase Storage when provided.
    if (newPhotoBytes != null) {
      final safeName = _sanitizeFileName(newPhotoFileName ?? 'avatar.jpg');
      final storagePath = StoragePaths.avatar(user.uid, safeName);
      final uploadResult = await _firebaseService.storage.uploadBytes(
        path: storagePath,
        bytes: newPhotoBytes,
        contentType: _inferImageContentType(safeName),
        onProgress: (progress) {
          _uploadProgress = progress;
          notifyListeners();
        },
      );

      switch (uploadResult) {
        case ErrorResult<String>(:final failure):
          _isSaving = false;
          _errorMessage = failure.message;
          notifyListeners();
          return ErrorResult<UserProfileModel>(failure);
        case Success<String>(:final data):
          photoUrl = data;
      }
    }

    final normalized = updatedProfile.copyWith(
      id: user.uid,
      email: user.email ?? updatedProfile.email,
      photoUrl: photoUrl,
      goals: updatedProfile.careerInterests,
      updatedAt: DateTime.now(),
    );

    final saveResult = await _firebaseService.firestore.setDocument(
      collection: FirestoreCollections.users,
      docId: user.uid,
      merge: true,
      data: normalized.toUpdateFirestoreJson(),
    );

    switch (saveResult) {
      case ErrorResult<void>(:final failure):
        _isSaving = false;
        _errorMessage = failure.message;
        notifyListeners();
        return ErrorResult<UserProfileModel>(failure);
      case Success<void>():
        try {
          await user.updateDisplayName(normalized.name.trim());
          if (photoUrl.isNotEmpty) {
            await user.updatePhotoURL(photoUrl);
          }
        } on Exception catch (error) {
          _logger.warning(
            'Could not sync Auth profile metadata: $error',
            tag: 'ProfileController',
          );
        }
        _profile = normalized;
        if (removePhoto) {
          _localPhotoBytes = null;
        } else if (newPhotoBytes != null) {
          _localPhotoBytes = newPhotoBytes;
        }
        _isSaving = false;
        notifyListeners();
        return Success<UserProfileModel>(normalized);
    }
  }

  /// Validates an avatar image payload against `storage.rules` (max 5 MB).
  static String? validatePhoto(Uint8List bytes, String? fileName) {
    if (bytes.isEmpty) {
      return 'Selected image file is empty.';
    }
    if (bytes.length >= maxAvatarBytes) {
      return 'Profile photo must be smaller than 5 MB.';
    }
    if (fileName != null && fileName.isNotEmpty) {
      final lower = fileName.toLowerCase();
      final supported = lower.endsWith('.jpg') ||
          lower.endsWith('.jpeg') ||
          lower.endsWith('.png') ||
          lower.endsWith('.webp');
      if (!supported) {
        return 'Choose a JPG, PNG, or WebP image for your profile photo.';
      }
    }
    return null;
  }

  static String _sanitizeFileName(String name) {
    return name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
  }

  static String _inferImageContentType(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.png')) {
      return 'image/png';
    }
    if (lower.endsWith('.webp')) {
      return 'image/webp';
    }
    return 'image/jpeg';
  }
}
