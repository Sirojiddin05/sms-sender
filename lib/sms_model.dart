class SmsEntry {
  final String id;
  final String contact;
  final String text;
  SmsStatus status;
  String? errorMessage;

  SmsEntry({this.id = '', this.contact = '', this.text = '', this.status = SmsStatus.initial, this.errorMessage});

  SmsEntry copyWith({String? contact, String? text, SmsStatus? status, String? errorMessage}) {
    return SmsEntry(
      id: id ,
      contact: contact ?? this.contact,
      text: text ?? this.text,
      status: status ?? this.status,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  factory SmsEntry.fromJson(Map<String, dynamic> json) {
    return SmsEntry(id: json['id'] ?? '', contact: json['contact'] ?? '', text: json['text'] ?? '');
  }
}

enum SmsStatus { initial, sending, success, failed }
