enum PaymentStatus {
  pendingProof('Pending Proof'),
  heldInEscrow('Held in Escrow'),
  released('Released'),
  refunded('Refunded');

  final String label;
  const PaymentStatus(this.label);

  bool get isPendingAction =>
      this == PaymentStatus.pendingProof || this == PaymentStatus.heldInEscrow;

  static PaymentStatus fromString(String? status) {
    return PaymentStatus.values.firstWhere(
          (e) => e.label.toLowerCase() == (status ?? '').trim().toLowerCase(),
      orElse: () => PaymentStatus.pendingProof,
    );
  }
}