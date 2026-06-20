/// Dart model for a booking returned from GET /api/bookings/:userId
class BookingModel {
  final String? id;
  final String? status;
  final String? detail;
  final String? date;
  final String? amount;
  final String? clientName;

  const BookingModel({
    this.id,
    this.status,
    this.detail,
    this.date,
    this.amount,
    this.clientName,
  });

  factory BookingModel.fromJson(Map<String, dynamic> json) => BookingModel(
        id: json['id']?.toString(),
        status: json['status'] as String?,
        detail: json['detail'] as String?,
        date: json['date'] as String?,
        amount: json['amount']?.toString(),
        clientName: json['client_name'] as String?,
      );
}
