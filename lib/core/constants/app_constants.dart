class AppConstants {
  AppConstants._();

  // App Info
  static const String appName = 'Earnova';
  static const String tagline = 'Earn While Studying';

  // Escrow Accounts
  static const String jazzCashAccount = '0300-5550192';
  static const String easyPaisaAccount = '0345-5550192';
  static const String escrowAccountTitle = 'Earnova Escrow';

  // Subscription Model (Free vs. Pro)
  static const int freeMonthlyProposalLimit = 3;
  static const String subProActive = 'Pro Active';
  static const String subProPending = 'Pro Pending';
  static const String subFree = 'Free';
  static const String proMonthlyPrice = 'PKR 499/month';

  // Project Statuses
  static const String statusOpen = 'Open';
  static const String statusInProgress = 'In Progress';
  static const String statusSubmitted = 'Submitted';
  static const String statusRevision = 'Revision Required';
  static const String statusCompleted = 'Completed';

  // Payment Statuses
  static const String payPending = 'Pending Proof';
  static const String payHeld = 'Held in Escrow';
  static const String payReleased = 'Released';
  static const String payRefunded = 'Refunded';
}