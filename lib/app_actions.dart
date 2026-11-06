import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

abstract final class AppActions {
  static const _channel = MethodChannel('allnetworkpackages/actions');
  static const playStoreUrl =
      'https://play.google.com/store/apps/details?id=com.studio.pak.allnetworkpackages';
  static const privacyPolicyUrl =
      'https://docs.google.com/document/d/16fbGs3zJOB8fjNZY3TB30Byf-cCtujr05HfQymKBxQQ/edit?usp=sharing';

  static Future<void> dial(String code) async {
    await _launch(Uri(scheme: 'tel', path: code));
  }

  static Future<void> sendSms(String destination, String body) async {
    await _launch(
      Uri(scheme: 'sms', path: destination, queryParameters: {'body': body}),
    );
  }

  static Future<void> openUrl(String url) async {
    await _launch(Uri.parse(url));
  }

  static Future<void> share(String subject, String text) async {
    try {
      await _channel.invokeMethod<void>('share', {
        'subject': subject,
        'text': text,
      });
    } on PlatformException {
      await _launch(
        Uri(
          scheme: 'mailto',
          path: '',
          queryParameters: {'subject': subject, 'body': text},
        ),
      );
    }
  }

  static Future<void> _launch(Uri uri) async {
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched) {
      throw PlatformException(
        code: 'no_activity',
        message: '$uri could not open',
      );
    }
  }
}
