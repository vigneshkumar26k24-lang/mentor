import 'package:mentorio/core/config/app_constants.dart';
import 'package:mentorio/features/mentors/data/models/mentor_model.dart';

/// Local seed data source used before Cloud Firestore mentors are populated.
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
      experienceYears: 9,
      location: 'Bengaluru, India',
      languages: <String>['English', 'Hindi', 'Malayalam'],
      bio:
          'I help engineers design clean, maintainable Flutter applications for Android and Web. Over the past 9 years I have led mobile platform migrations, mentored junior developers, and reviewed production architecture at scale.',
      availabilitySlots: <String>[
        'Tuesday • 6:00 PM – 8:00 PM IST',
        'Thursday • 6:30 PM – 8:30 PM IST',
        'Saturday • 10:00 AM – 12:00 PM IST',
      ],
      email: 'priya.nair@mentorio.example',
      phone: '+91 98450 11223',
      linkedinUrl: 'https://linkedin.com/in/priya-nair-example',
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
      experienceYears: 11,
      location: 'Austin, USA',
      languages: <String>['English', 'Spanish'],
      bio:
          'Accessible design advocate specializing in senior-friendly interfaces, Material 3 component libraries, and practical UX research. I love helping teams turn complex workflows into calm, simple products.',
      availabilitySlots: <String>[
        'Monday • 4:00 PM – 6:00 PM CST',
        'Wednesday • 5:00 PM – 7:00 PM CST',
      ],
      email: 'daniel.brooks@mentorio.example',
      phone: '+1 512 555 0148',
      linkedinUrl: 'https://linkedin.com/in/daniel-brooks-example',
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
      experienceYears: 14,
      location: 'Singapore',
      languages: <String>['English', 'Mandarin'],
      bio:
          'Engineering leader mentoring individual contributors moving into senior and management roles. We focus on technical communication, system design clarity, and sustainable career planning.',
      availabilitySlots: <String>[
        'Currently on waitlist — next openings next month',
      ],
      email: 'mei-ling.zhou@mentorio.example',
      phone: '+65 6555 0192',
      linkedinUrl: 'https://linkedin.com/in/mei-ling-zhou-example',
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
      experienceYears: 8,
      location: 'London, UK',
      languages: <String>['English', 'Gujarati'],
      bio:
          'Backend architect focused on reliable REST/GraphQL APIs, Firebase security rules, PostgreSQL tuning, and cloud deployments. Happy to review schemas, rules, and interview prep.',
      availabilitySlots: <String>[
        'Wednesday • 7:00 PM – 9:00 PM GMT',
        'Friday • 5:00 PM – 7:00 PM GMT',
      ],
      email: 'arjun.patel@mentorio.example',
      phone: '+44 20 7946 0183',
      linkedinUrl: 'https://linkedin.com/in/arjun-patel-example',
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
