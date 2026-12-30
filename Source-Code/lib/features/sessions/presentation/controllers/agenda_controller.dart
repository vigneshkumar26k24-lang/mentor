import 'package:flutter/foundation.dart';
import 'package:mentorio/core/auth/auth_controller.dart';
import 'package:mentorio/core/auth/user_role_controller.dart';
import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/features/sessions/domain/entities/meeting_agenda.dart';
import 'package:mentorio/features/sessions/domain/repositories/agenda_repository.dart';
import 'package:mentorio/features/sessions/domain/usecases/save_agenda_usecase.dart';

/// State controller for viewing, creating, editing, saving, and deleting
/// individual mentorship meeting agendas.
class AgendaController extends ChangeNotifier {
  AgendaController({
    required AgendaRepository agendaRepository,
    required SaveAgendaUseCase saveAgendaUseCase,
    AuthController? authController,
    UserRoleController? roleController,
  })  : _agendaRepository = agendaRepository,
        _saveAgendaUseCase = saveAgendaUseCase,
        _authController = authController,
        _roleController = roleController;

  final AgendaRepository _agendaRepository;
  final SaveAgendaUseCase _saveAgendaUseCase;
  final AuthController? _authController;
  final UserRoleController? _roleController;

  Map<String, MeetingAgenda> _agendasBySessionId = <String, MeetingAgenda>{};
  MeetingAgenda? _currentAgenda;
  String? _loadedSessionId;
  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;
  bool _disposed = false;

  Map<String, MeetingAgenda> get agendasBySessionId =>
      Map<String, MeetingAgenda>.unmodifiable(_agendasBySessionId);
  MeetingAgenda? get currentAgenda => _currentAgenda;
  String? get loadedSessionId => _loadedSessionId;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;

  bool hasAgenda(String sessionId) => _agendasBySessionId.containsKey(sessionId);

  MeetingAgenda? agendaForSession(String sessionId) =>
      _agendasBySessionId[sessionId];

  String? get _scopedOwnerId {
    final auth = _authController;
    final role = _roleController;
    if (auth == null || !auth.isFirebaseConfigured) {
      return null;
    }
    if (role != null && role.isAdmin) {
      return null;
    }
    return auth.currentUser?.uid;
  }

  Future<void> loadAllAgendas() async {
    _isLoading = true;
    _errorMessage = null;
    _notify();

    final result = await _agendaRepository.getAgendas(ownerId: _scopedOwnerId);
    switch (result) {
      case Success<List<MeetingAgenda>>(:final data):
        _agendasBySessionId = <String, MeetingAgenda>{
          for (final agenda in data) agenda.sessionId: agenda,
        };
        _errorMessage = null;
      case ErrorResult<List<MeetingAgenda>>(:final failure):
        _errorMessage = failure.message;
    }

    _isLoading = false;
    _notify();
  }

  Future<MeetingAgenda?> loadAgendaForSession(String sessionId) async {
    _isLoading = true;
    _errorMessage = null;
    _loadedSessionId = sessionId;
    _notify();

    MeetingAgenda? loaded;
    final result = await _agendaRepository.getAgendaForSession(sessionId);
    switch (result) {
      case Success<MeetingAgenda?>(:final data):
        _currentAgenda = data;
        if (data != null) {
          _agendasBySessionId = <String, MeetingAgenda>{
            ..._agendasBySessionId,
            sessionId: data,
          };
        } else {
          final updated = Map<String, MeetingAgenda>.from(_agendasBySessionId)
            ..remove(sessionId);
          _agendasBySessionId = updated;
        }
        _errorMessage = null;
        loaded = data;
      case ErrorResult<MeetingAgenda?>(:final failure):
        _errorMessage = failure.message;
    }

    _isLoading = false;
    _notify();
    return loaded;
  }

  Future<MeetingAgenda?> saveAgenda(MeetingAgenda agenda) async {
    _isSaving = true;
    _errorMessage = null;
    _notify();

    MeetingAgenda? saved;
    final result = await _saveAgendaUseCase(agenda);
    switch (result) {
      case Success<MeetingAgenda>(:final data):
        _currentAgenda = data;
        _loadedSessionId = data.sessionId;
        _agendasBySessionId = <String, MeetingAgenda>{
          ..._agendasBySessionId,
          data.sessionId: data,
        };
        _errorMessage = null;
        saved = data;
      case ErrorResult<MeetingAgenda>(:final failure):
        _errorMessage = failure.message;
    }

    _isSaving = false;
    _notify();
    return saved;
  }

  Future<Result<void>> deleteAgenda(String sessionId) async {
    _isSaving = true;
    _errorMessage = null;
    _notify();

    final result = await _agendaRepository.deleteAgenda(sessionId);
    switch (result) {
      case Success<void>():
        final updated = Map<String, MeetingAgenda>.from(_agendasBySessionId)
          ..remove(sessionId);
        _agendasBySessionId = updated;
        if (_loadedSessionId == sessionId) {
          _currentAgenda = null;
        }
        _errorMessage = null;
      case ErrorResult<void>(:final failure):
        _errorMessage = failure.message;
    }

    _isSaving = false;
    _notify();
    return result;
  }

  void clearError() {
    _errorMessage = null;
    _notify();
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
