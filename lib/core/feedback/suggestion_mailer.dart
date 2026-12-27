import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

class SuggestionMailer {
  static const String recipient = 'tridevbhakta211@gmail.com';
  static const String defaultSubject = 'GlimPour Feedback';

  static Future<bool> openSuggestionMail({
    String subject = defaultSubject,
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
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}

Future<void> triggerSuggestionEmail(
  BuildContext context, {
  String subject = SuggestionMailer.defaultSubject,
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
