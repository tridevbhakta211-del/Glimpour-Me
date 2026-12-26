import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

class SuggestionMailer {
  static const String supportEmail = 'tridevbhakta211@gmail.com';

  static Future<bool> openSuggestionMail({
    String subject = 'Glimpour-Me Suggestion',
    String body = '',
  }) async {
    final uri = Uri(
      scheme: 'mailto',
      path: supportEmail,
      queryParameters: {
        'subject': subject,
        if (body.isNotEmpty) 'body': body,
      },
    );
    if (await canLaunchUrl(uri)) {
      return launchUrl(uri, mode: LaunchMode.externalApplication);
    }
    await Clipboard.setData(const ClipboardData(text: supportEmail));
    return false;
  }
}
