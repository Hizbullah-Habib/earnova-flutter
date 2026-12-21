enum ProjectStatus {
  open('Open'),
  inProgress('In Progress'),
  submitted('Submitted'),
  revisionRequired('Revision Required'),
  completed('Completed');

  final String label;
  const ProjectStatus(this.label);

  static ProjectStatus fromString(String? status) {
    return ProjectStatus.values.firstWhere(
          (e) => e.label.toLowerCase() == (status ?? '').trim().toLowerCase(),
      orElse: () => ProjectStatus.open,
    );
  }
}