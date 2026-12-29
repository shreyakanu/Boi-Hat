class WalletTransactionModel {
  final String id;
  final double amount;
  final String type;
  final String description;
  final DateTime createdAt;

  const WalletTransactionModel({
    required this.id,
    required this.amount,
    required this.type,
    this.description = '',
    required this.createdAt,
  });

  factory WalletTransactionModel.fromJson(Map<String, dynamic> json) {
    final rawDate = (json['created_at'] ?? json['createdAt'])?.toString();
    return WalletTransactionModel(
      id: (json['id'] ?? '').toString(),
      amount: WalletModel._toDouble(json['amount']),
      type: (json['type'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      createdAt: rawDate != null ? (DateTime.tryParse(rawDate) ?? DateTime.now()) : DateTime.now(),
    );
  }
}

class PayoutRequestModel {
  final String id;
  final double amount;
  final String paymentMethod;
  final String accountNumber;
  final String status;
  final DateTime requestedAt;

  const PayoutRequestModel({
    required this.id,
    required this.amount,
    required this.paymentMethod,
    required this.accountNumber,
    required this.status,
    required this.requestedAt,
  });

  factory PayoutRequestModel.fromJson(Map<String, dynamic> json) {
    final rawDate = (json['requested_at'] ?? json['requestedAt'] ?? json['created_at'])?.toString();
    return PayoutRequestModel(
      id: (json['id'] ?? '').toString(),
      amount: WalletModel._toDouble(json['amount']),
      paymentMethod: (json['method'] ?? json['payment_method'] ?? json['paymentMethod'] ?? 'bkash').toString(),
      accountNumber: (json['account_number'] ?? json['accountNumber'] ?? '').toString(),
      status: (json['status'] ?? 'pending').toString(),
      requestedAt: rawDate != null ? (DateTime.tryParse(rawDate) ?? DateTime.now()) : DateTime.now(),
    );
  }
}

class WalletModel {
  final double balance;
  final double pendingBalance;
  final double totalWithdrawn;
  final List<WalletTransactionModel> transactions;
  final List<PayoutRequestModel> payoutRequests;

  const WalletModel({
    this.balance = 0,
    this.pendingBalance = 0,
    this.totalWithdrawn = 0,
    this.transactions = const [],
    this.payoutRequests = const [],
  });

  static double _toDouble(dynamic value, [double fallback = 0.0]) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? fallback;
    return fallback;
  }

  factory WalletModel.fromJson(Map<String, dynamic> json) {
    final rawTx = json['transactions'];
    final rawPayouts = json['payout_requests'] ?? json['payoutRequests'];

    return WalletModel(
      balance: _toDouble(json['available_balance'] ?? json['balance']),
      pendingBalance: _toDouble(json['pending_balance'] ?? json['pendingBalance']),
      totalWithdrawn: _toDouble(json['total_withdrawn'] ?? json['totalWithdrawn']),
      transactions: rawTx is List
          ? rawTx.whereType<Map<String, dynamic>>().map(WalletTransactionModel.fromJson).toList()
          : const [],
      payoutRequests: rawPayouts is List
          ? rawPayouts.whereType<Map<String, dynamic>>().map(PayoutRequestModel.fromJson).toList()
          : const [],
    );
  }
}
