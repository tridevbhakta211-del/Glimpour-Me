import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

class SuggestionMailer {
  static const String recipient = 'tridevbhakta211@gmail.com';

  static Future<bool> openSuggestionMail({
    String subject = 'GlimPour Suggestion / Bug Report',
    String body = '',
  }) async {
    final uri = Uri(
      scheme: 'mailto',
      path: recipient,
      queryParameters: {
        'subject': subject,
        'body': body,
      },
    );
    if (await canLaunchUrl(uri)) {
      return launchUrl(uri, mode: LaunchMode.externalApplication);
    }
    return false;
  }
}

Future<void> triggerSuggestionEmail(
  BuildContext context, {
  String subject = 'GlimPour Suggestion / Bug Report',
  String body = '',
}) async {
  final ok = await SuggestionMailer.openSuggestionMail(
    subject: subject,
    body: body,
  );
  if (!ok && context.mounted) {
    await Clipboard.setData(
      const ClipboardData(text: SuggestionMailer.recipient),
    );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Copied tridevbhakta211@gmail.com to clipboard'),
      ),
    );
  }
}
