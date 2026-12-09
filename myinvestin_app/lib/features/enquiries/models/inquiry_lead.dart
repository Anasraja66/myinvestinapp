class InquiryLead {
  final String leadId;
  final int propertyId;
  final String propertyTitle;
  final String propertyCity;
  final String buyerName;
  final String message;
  final String status;
  final String replyText;
  final String createdAt;

  const InquiryLead({
    required this.leadId,
    required this.propertyId,
    required this.propertyTitle,
    required this.propertyCity,
    required this.buyerName,
    required this.message,
    required this.status,
    required this.replyText,
    required this.createdAt,
  });

  factory InquiryLead.fromJson(Map<String, dynamic> json) {
    return InquiryLead(
      leadId: '${json['lead_id'] ?? ''}',
      propertyId: (json['property_id'] as num?)?.toInt() ?? 0,
      propertyTitle:
          '${json['property_title'] ?? 'Property #${json['property_id'] ?? ''}'}',
      propertyCity: '${json['property_city'] ?? ''}',
      buyerName: '${json['buyer_name'] ?? ''}',
      message: '${json['message'] ?? ''}',
      status: '${json['status'] ?? 'new'}',
      replyText: '${json['reply_text'] ?? ''}',
      createdAt: '${json['created_at'] ?? ''}',
    );
  }
}
