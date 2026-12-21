class ProposalModel {
  final String studentId;
  final String projectId;
  final String studentName;
  final String bidAmount;
  final String deliveryDays;
  final String coverLetter;
  final String status; // 'Pending', 'Accepted', 'Rejected'

  const ProposalModel({
    required this.studentId,
    required this.projectId,
    required this.studentName,
    required this.bidAmount,
    required this.deliveryDays,
    required this.coverLetter,
    this.status = 'Pending',
  });

  Map<String, dynamic> toMap() {
    return {
      'studentName': studentName.trim(),
      'bidAmount': bidAmount.trim(),
      'deliveryDays': deliveryDays.trim(),
      'coverLetter': coverLetter.trim(),
      'status': status,
    };
  }

  factory ProposalModel.fromMap(
      Map<dynamic, dynamic> map,
      String studentId,
      String projectId,
      ) {
    return ProposalModel(
      studentId: studentId,
      projectId: projectId,
      studentName: map['studentName']?.toString() ?? 'Student',
      bidAmount: map['bidAmount']?.toString() ?? '',
      deliveryDays: map['deliveryDays']?.toString() ?? '',
      coverLetter: map['coverLetter']?.toString() ?? '',
      status: map['status']?.toString() ?? 'Pending',
    );
  }
}