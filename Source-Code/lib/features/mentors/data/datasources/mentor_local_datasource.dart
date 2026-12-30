import 'package:mentorio/core/config/app_constants.dart';
import 'package:mentorio/features/mentors/data/models/mentor_model.dart';

/// Local seed data source for Phase 1.
/// Replace or pair with a remote REST/GraphQL data source in later phases.
abstract interface class MentorLocalDataSource {
  Future<List<MentorModel>> fetchMentors();
}

class InMemoryMentorLocalDataSource implements MentorLocalDataSource {
  const InMemoryMentorLocalDataSource({
    this.simulatedDelay = AppConstants.simulatedLatency,
  });

  final Duration simulatedDelay;

  static const List<MentorModel> _seedMentors = <MentorModel>[
    MentorModel(
      id: 'm-1',
      name: 'Priya Nair',
      role: 'Staff Flutter Engineer',
      company: 'CloudScale',
      skills: <String>['Flutter', 'Architecture', 'State Management'],
      rating: 4.9,
      sessionsCompleted: 64,
      isAvailable: true,
    ),
    MentorModel(
      id: 'm-2',
      name: 'Daniel Brooks',
      role: 'Principal Product Designer',
      company: 'DesignGrid',
      skills: <String>['Material 3', 'UX Research', 'Design Systems'],
      rating: 4.8,
      sessionsCompleted: 42,
      isAvailable: true,
    ),
    MentorModel(
      id: 'm-3',
      name: 'Mei-Ling Zhou',
      role: 'Engineering Manager',
      company: 'FinPulse',
      skills: <String>['Career Growth', 'System Design', 'Leadership'],
      rating: 5.0,
      sessionsCompleted: 89,
      isAvailable: false,
    ),
    MentorModel(
      id: 'm-4',
      name: 'Arjun Patel',
      role: 'Senior Backend Architect',
      company: 'StreamLine',
      skills: <String>['APIs', 'PostgreSQL', 'Cloud Infra'],
      rating: 4.7,
      sessionsCompleted: 37,
      isAvailable: true,
    ),
  ];

  @override
  Future<List<MentorModel>> fetchMentors() async {
    if (simulatedDelay > Duration.zero) {
      await Future<void>.delayed(simulatedDelay);
    }
    return List<MentorModel>.unmodifiable(_seedMentors);
  }
}
