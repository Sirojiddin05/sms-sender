import 'package:flutter/material.dart';
import 'package:sms_sender/sms_model.dart';

class NumberWidget extends StatelessWidget {
  final SmsEntry msg;
  const NumberWidget({super.key, required this.msg});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(msg.contact),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(msg.text),
          if (msg.status == SmsStatus.failed && msg.errorMessage != null)
            Text(
              msg.errorMessage!,
              style: const TextStyle(color: Colors.red),
            ),
        ],
      ),
      trailing: _statusIcon(msg.status),
    );
  }

  Icon _statusIcon(SmsStatus status) {
    switch (status) {
      case SmsStatus.initial:
        return const Icon(Icons.hourglass_empty, color: Colors.grey);
      case SmsStatus.sending:
        return const Icon(Icons.autorenew, color: Colors.blue);
      case SmsStatus.success:
        return const Icon(Icons.check_circle, color: Colors.green);
      case SmsStatus.failed:
        return const Icon(Icons.error, color: Colors.red);
    }
  }
}
