import 'dart:convert';

enum JobPriority { urgent, high, normal, low }

enum JobStatus { draft, processed, exported }

enum JobType {
  inspection,
  repair,
  installation,
  maintenance,
  estimate,
  other,
}

extension JobPriorityX on JobPriority {
  String get label => name[0].toUpperCase() + name.substring(1);
  String get emoji {
    switch (this) {
      case JobPriority.urgent:  return '🔴';
      case JobPriority.high:    return '🟠';
      case JobPriority.normal:  return '🟢';
      case JobPriority.low:     return '🔵';
    }
  }
}

extension JobTypeX on JobType {
  String get label => name[0].toUpperCase() + name.substring(1);
}

class Job {
  final String id;
  final String rawInput;
  final String title;
  final String location;
  final String summary;
  final List<String> issuesFound;
  final List<String> recommendedActions;
  final String followUpMessage;
  final JobPriority priority;
  final JobStatus status;
  final JobType jobType;
  final DateTime createdAt;
  final bool fromVoice;

  const Job({
    required this.id,
    required this.rawInput,
    required this.title,
    required this.location,
    required this.summary,
    required this.issuesFound,
    required this.recommendedActions,
    required this.followUpMessage,
    required this.priority,
    required this.status,
    required this.jobType,
    required this.createdAt,
    required this.fromVoice,
  });

  Job copyWith({
    String? title,
    String? location,
    String? summary,
    List<String>? issuesFound,
    List<String>? recommendedActions,
    String? followUpMessage,
    JobPriority? priority,
    JobStatus? status,
    JobType? jobType,
  }) {
    return Job(
      id: id,
      rawInput: rawInput,
      title: title ?? this.title,
      location: location ?? this.location,
      summary: summary ?? this.summary,
      issuesFound: issuesFound ?? this.issuesFound,
      recommendedActions: recommendedActions ?? this.recommendedActions,
      followUpMessage: followUpMessage ?? this.followUpMessage,
      priority: priority ?? this.priority,
      status: status ?? this.status,
      jobType: jobType ?? this.jobType,
      createdAt: createdAt,
      fromVoice: fromVoice,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'raw_input': rawInput,
      'title': title,
      'location': location,
      'summary': summary,
      'issues_found': jsonEncode(issuesFound),
      'recommended_actions': jsonEncode(recommendedActions),
      'follow_up_message': followUpMessage,
      'priority': priority.index,
      'status': status.index,
      'job_type': jobType.index,
      'created_at': createdAt.toIso8601String(),
      'from_voice': fromVoice ? 1 : 0,
    };
  }

  factory Job.fromMap(Map<String, dynamic> map) {
    List<String> parseList(dynamic v) {
      if (v == null) return [];
      try {
        final decoded = jsonDecode(v as String);
        if (decoded is List) return decoded.map((e) => e.toString()).toList();
      } catch (_) {}
      return [];
    }

    return Job(
      id: map['id'] as String,
      rawInput: map['raw_input'] as String? ?? '',
      title: map['title'] as String? ?? '',
      location: map['location'] as String? ?? '',
      summary: map['summary'] as String? ?? '',
      issuesFound: parseList(map['issues_found']),
      recommendedActions: parseList(map['recommended_actions']),
      followUpMessage: map['follow_up_message'] as String? ?? '',
      priority: JobPriority.values[map['priority'] as int? ?? 2],
      status: JobStatus.values[map['status'] as int? ?? 0],
      jobType: JobType.values[map['job_type'] as int? ?? 5],
      createdAt: DateTime.parse(map['created_at'] as String),
      fromVoice: (map['from_voice'] as int? ?? 0) == 1,
    );
  }

  static Job empty() => Job(
    id: '',
    rawInput: '',
    title: '',
    location: '',
    summary: '',
    issuesFound: [],
    recommendedActions: [],
    followUpMessage: '',
    priority: JobPriority.normal,
    status: JobStatus.draft,
    jobType: JobType.other,
    createdAt: DateTime.now(),
    fromVoice: false,
  );
}
