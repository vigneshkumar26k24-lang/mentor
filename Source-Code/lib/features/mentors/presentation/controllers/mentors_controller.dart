import 'package:flutter/foundation.dart';
import 'package:mentorio/features/mentors/domain/entities/mentor.dart';
import 'package:mentorio/features/mentors/domain/usecases/get_mentors_usecase.dart';

/// State controller for the Mentors feature.
class MentorsController extends ChangeNotifier {
  MentorsController({required GetMentorsUseCase getMentorsUseCase})
      : _getMentorsUseCase = getMentorsUseCase;

  final GetMentorsUseCase _getMentorsUseCase;

  List<Mentor>? _mentors;
  bool _isLoading = false;
  String? _errorMessage;
  String _currentQuery = '';

  List<Mentor>? get mentors => _mentors;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get currentQuery => _currentQuery;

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
