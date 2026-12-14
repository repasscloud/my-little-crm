import 'package:flutter/material.dart';

import '../../domain/models.dart';

extension CommunicationMethodIcon on CommunicationMethod {
  IconData get icon => switch (this) {
    CommunicationMethod.phone => Icons.phone_outlined,
    CommunicationMethod.email => Icons.email_outlined,
    CommunicationMethod.sms => Icons.sms_outlined,
    CommunicationMethod.letter => Icons.markunread_mailbox_outlined,
    CommunicationMethod.chat => Icons.chat_bubble_outline,
    CommunicationMethod.other => Icons.more_horiz,
  };
}

extension CommunicationMethodLabel on CommunicationMethod {
  /// How the method is named to people (and screen readers).
  String get label => switch (this) {
    CommunicationMethod.phone => 'Phone',
    CommunicationMethod.email => 'Email',
    CommunicationMethod.sms => 'SMS',
    CommunicationMethod.letter => 'Letter',
    CommunicationMethod.chat => 'Chat',
    CommunicationMethod.other => 'Other',
  };
}
