class PaymentModel {
  final String id;
  final String projectId;
  final String projectTitle;
  final String clientName;
  final String studentName;
  final String amount;
  final String method; // 'JazzCash', 'EasyPaisa', 'Subscription'
  final String status; // 'Held in Escrow', 'Pending Proof', 'Released', 'Disputed', 'Refunded'

  const PaymentModel({
    required this.id,
    required this.projectId,
    required this.projectTitle,
    required this.clientName,
    required this.studentName,
    required this.amount,
    required this.method,
    required this.status,
  });

  Map<String, dynamic> toMap() {
    return {
      'projectId': projectId,
      'projectTitle': projectTitle,
      'clientName': clientName,
      'studentName': studentName,
      'amount': amount,
      'method': method,
      'status': status,
    };
  }

  factory PaymentModel.fromMap(Map<dynamic, dynamic> map, String id) {
    return PaymentModel(
      id: id,
      projectId: map['projectId']?.toString() ?? '',
      projectTitle: map['projectTitle']?.toString() ?? 'Project Payment',
      clientName: map['clientName']?.toString() ?? 'Client',
      studentName: map['studentName']?.toString() ?? 'Assigned Student',
      amount: map['amount']?.toString() ?? '0 PKR',
      method: map['method']?.toString() ?? 'JazzCash',
      status: map['status']?.toString() ?? 'Held in Escrow',
    );
  }
}