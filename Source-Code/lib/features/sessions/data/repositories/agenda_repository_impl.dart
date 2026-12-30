import 'package:mentorio/core/errors/failures.dart';
import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/core/services/logger_service.dart';
import 'package:mentorio/features/sessions/data/datasources/agenda_local_datasource.dart';
import 'package:mentorio/features/sessions/data/models/meeting_agenda_model.dart';
import 'package:mentorio/features/sessions/domain/entities/meeting_agenda.dart';
import 'package:mentorio/features/sessions/domain/repositories/agenda_repository.dart';

/// In-memory fallback implementation of [AgendaRepository] for demo mode and
/// automated tests.
class AgendaRepositoryImpl implements AgendaRepository {
  AgendaRepositoryImpl({
    required this.localDataSource,
    required this.logger,
  });

  final AgendaLocalDataSource localDataSource;
  final LoggerService logger;

  Map<String, MeetingAgendaModel>? _agendas;

  Future<Map<String, MeetingAgendaModel>> _ensureLoaded() async {
    final existing = _agendas;
    if (existing != null) {
      return existing;
    }
    final seeded = await localDataSource.fetchAgendas();
    final map = <String, MeetingAgendaModel>{
      for (final agenda in seeded) agenda.sessionId: agenda,
    };
    _agendas = map;
    return map;
  }

  @override
  Future<Result<MeetingAgenda?>> getAgendaForSession(String sessionId) async {
    try {
      final agendas = await _ensureLoaded();
      return Success<MeetingAgenda?>(agendas[sessionId]);
    } on Exception catch (error, stackTrace) {
      logger.error(
        'Failed to load agenda for session $sessionId',
        tag: 'AgendaRepository',
        error: error,
        stackTrace: stackTrace,
      );
      return const ErrorResult<MeetingAgenda?>(CacheFailure());
    }
  }

  @override
  Future<Result<List<MeetingAgenda>>> getAgendas({String? ownerId}) async {
    try {
      final agendas = await _ensureLoaded();
      final filtered = ownerId == null || ownerId.isEmpty
          ? agendas.values
          : agendas.values.where(
              (agenda) => agenda.ownerId.isEmpty || agenda.ownerId == ownerId,
            );
      final sorted = List<MeetingAgenda>.from(filtered)
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return Success<List<MeetingAgenda>>(sorted);
    } on Exception catch (error, stackTrace) {
      logger.error(
        'Failed to load agendas',
        tag: 'AgendaRepository',
        error: error,
        stackTrace: stackTrace,
      );
      return const ErrorResult<List<MeetingAgenda>>(CacheFailure());
    }
  }

  @override
  Future<Result<MeetingAgenda>> saveAgenda(MeetingAgenda agenda) async {
    try {
      final agendas = await _ensureLoaded();
      final existing = agendas[agenda.sessionId];
      final now = DateTime.now().toUtc();
      final model = MeetingAgendaModel.fromEntity(
        agenda.copyWith(
          id: agenda.sessionId,
          createdAt: existing?.createdAt ?? agenda.createdAt,
          updatedAt: now,
        ),
      );
      agendas[model.sessionId] = model;
      return Success<MeetingAgenda>(model);
    } on Exception catch (error, stackTrace) {
      logger.error(
        'Failed to save agenda for session ${agenda.sessionId}',
        tag: 'AgendaRepository',
        error: error,
        stackTrace: stackTrace,
      );
      return const ErrorResult<MeetingAgenda>(CacheFailure());
    }
  }

  @override
  Future<Result<void>> deleteAgenda(String sessionId) async {
    try {
      final agendas = await _ensureLoaded();
      agendas.remove(sessionId);
      return const Success<void>(null);
    } on Exception catch (error, stackTrace) {
      logger.error(
        'Failed to delete agenda for session $sessionId',
        tag: 'AgendaRepository',
        error: error,
        stackTrace: stackTrace,
      );
      return const ErrorResult<void>(CacheFailure());
    }
  }
}
