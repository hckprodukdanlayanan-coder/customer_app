class OrderModel {
  final String id;
  final String serviceType;
  final String status;
  final String pickupAddress;
  final String? destinationAddress;
  final int? agreedFee;
  final bool isFeeAccepted;

  const OrderModel({required this.id, required this.serviceType, required this.status,
    required this.pickupAddress, this.destinationAddress, this.agreedFee, this.isFeeAccepted = false});

  factory OrderModel.fromJson(Map<String, dynamic> json) => OrderModel(
    id: json['id'] as String,
    serviceType: json['service_type'] as String? ?? '',
    status: json['status'] as String? ?? '',
    pickupAddress: json['pickup_address'] as String? ?? '',
    destinationAddress: json['destination_address'] as String?,
    agreedFee: (json['agreed_fee'] as num?)?.toInt(),
    isFeeAccepted: json['is_fee_accepted'] as bool? ?? false,
  );

  Map<String, dynamic> toJson() => {
    'id': id, 'service_type': serviceType, 'status': status,
    'pickup_address': pickupAddress, 'destination_address': destinationAddress,
    'agreed_fee': agreedFee, 'is_fee_accepted': isFeeAccepted,
  };
}

class ChatMessageModel {
  final String id;
  final String roomId;
  final String senderRole;
  final String message;
  final String messageType;
  final int? quotedFee;
  final DateTime createdAt;

  const ChatMessageModel({required this.id, required this.roomId, required this.senderRole,
    required this.message, required this.messageType, this.quotedFee, required this.createdAt});

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) => ChatMessageModel(
    id: json['id'] as String, roomId: json['room_id'] as String,
    senderRole: json['sender_role'] as String? ?? 'SYSTEM',
    message: json['message'] as String? ?? '',
    messageType: json['message_type'] as String? ?? 'TEXT',
    quotedFee: (json['quoted_fee'] as num?)?.toInt(),
    createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ?? DateTime.now(),
  );

  Map<String, dynamic> toJson() => {
    'id': id, 'room_id': roomId, 'sender_role': senderRole, 'message': message,
    'message_type': messageType, 'quoted_fee': quotedFee, 'created_at': createdAt.toIso8601String(),
  };
}
