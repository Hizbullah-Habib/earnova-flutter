class ProjectModel {
  final String id;
  final String clientId;
  final String clientName;
  final String type; // 'Short Project' or 'Job'
  final String title;
  final String description;
  final String budget;
  final String deadline;
  final List<String> skills;
  final String status; // 'Open', 'In Progress', 'Submitted', 'Revision Required', 'Completed'
  final String assignedStudentId;
  final String submissionLink;
  final String revisionNote;

  const ProjectModel({
    required this.id,
    required this.clientId,
    required this.clientName,
    required this.type,
    required this.title,
    required this.description,
    required this.budget,
    required this.deadline,
    required this.skills,
    required this.status,
    this.assignedStudentId = '',
    this.submissionLink = '',
    this.revisionNote = '',
  });

  Map<String, dynamic> toMap() {
    return {
      'clientId': clientId,
      'clientName': clientName,
      'type': type,
      'title': title,
      'description': description,
      'budget': budget,
      'deadline': deadline,
      'skills': skills,
      'status': status,
      'assignedStudentId': assignedStudentId,
      'submissionLink': submissionLink,
      'revisionNote': revisionNote,
    };
  }

  factory ProjectModel.fromMap(Map<dynamic, dynamic> map, String id) {
    final rawSkills = map['skills'];
    final parsedSkills = rawSkills is List
        ? rawSkills
        .map((e) => e?.toString().trim() ?? '')
        .where((e) => e.isNotEmpty)
        .toList()
        : <String>[];

    return ProjectModel(
      id: id,
      clientId: map['clientId']?.toString() ?? '',
      clientName: map['clientName']?.toString() ?? 'Verified Client',
      type: map['type']?.toString() ?? 'Short Project',
      title: map['title']?.toString() ?? 'Untitled Project',
      description: map['description']?.toString() ?? '',
      budget: map['budget']?.toString() ?? 'Negotiable',
      deadline: map['deadline']?.toString() ?? 'Flexible',
      skills: parsedSkills,
      status: map['status']?.toString() ?? 'Open',
      assignedStudentId: map['assignedStudentId']?.toString() ?? '',
      submissionLink: map['submissionLink']?.toString() ?? '',
      revisionNote: map['revisionNote']?.toString() ?? '',
    );
  }
}