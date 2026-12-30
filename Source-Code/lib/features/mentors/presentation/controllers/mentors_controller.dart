import 'package:flutter/foundation.dart';
import 'package:mentorio/features/mentors/domain/entities/mentor.dart';
import 'package:mentorio/features/mentors/domain/usecases/get_mentors_usecase.dart';

/// State controller for browsing, searching, and filtering mentors.
class MentorsController extends ChangeNotifier {
  MentorsController({required GetMentorsUseCase getMentorsUseCase})
      : _getMentorsUseCase = getMentorsUseCase;

  final GetMentorsUseCase _getMentorsUseCase;

  List<Mentor>? _mentors;
  bool _isLoading = false;
  String? _errorMessage;
  String _currentQuery = '';
  bool _availableOnly = false;
  String? _selectedSkill;

  List<Mentor>? get mentors => _mentors;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get currentQuery => _currentQuery;
  bool get availableOnly => _availableOnly;
  String? get selectedSkill => _selectedSkill;

  /// Distinct sorted expertise tags gathered from the loaded mentor list.
  List<String> get availableSkills {
    final source = _mentors;
    if (source == null) {
      return const <String>[];
    }
    final set = <String>{
      for (final mentor in source) ...mentor.skills,
    };
    return set.toList()..sort();
  }

  /// Mentors matching active search query, availability toggle, and skill chip.
  List<Mentor>? get filteredMentors {
    final source = _mentors;
    if (source == null) {
      return null;
    }
    return source.where((mentor) {
      if (_availableOnly && !mentor.isAvailable) {
        return false;
      }
      if (_selectedSkill != null &&
          !mentor.skills.any(
            (skill) => skill.toLowerCase() == _selectedSkill!.toLowerCase(),
          )) {
        return false;
      }
      return true;
    }).toList();
  }

  Mentor? findById(String id) {
    final source = _mentors;
    if (source == null) {
      return null;
    }
    for (final mentor in source) {
      if (mentor.id == id) {
        return mentor;
      }
    }
    return null;
  }

  void setAvailableOnly(bool value) {
    if (_availableOnly == value) {
      return;
    }
    _availableOnly = value;
    notifyListeners();
  }

  void setSelectedSkill(String? skill) {
    final normalized = (skill == null || skill.isEmpty) ? null : skill;
    if (_selectedSkill == normalized) {
      return;
    }
    _selectedSkill = normalized;
    notifyListeners();
  }

  void clearFilters() {
    _currentQuery = '';
    _availableOnly = false;
    _selectedSkill = null;
    loadMentors(query: '');
  }

  Future<void> loadMentors({String? query}) async {
    if (query != null) {
      _currentQuery = query;
    }
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final result = await _getMentorsUseCase(query: _currentQuery);
    result.fold(
      onSuccess: (data) {
        _mentors = data;
        _errorMessage = null;
      },
      onFailure: (failure) {
        _errorMessage = failure.message;
      },
    );

    _isLoading = false;
    notifyListeners();
  }
}
