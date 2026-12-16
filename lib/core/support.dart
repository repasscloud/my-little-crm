import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

const supportEmail = 'hello@repasscloud.com';

/// A new message to support. Spaces are %20: mail apps show a "+" as it is.
final supportUri = Uri.parse(
  'mailto:$supportEmail?subject=${Uri.encodeComponent('My Little CRM Support')}',
);

/// Opens the device's email app with a new message to support; the app sends
/// nothing itself. False when there is no email app to open.
Future<bool> openSupportEmail() async {
  try {
    return await launchUrl(supportUri);
  } catch (error) {
    debugPrint('Could not open an email app: $error');
    return false;
  }
}
