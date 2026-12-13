import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../widgets/common.dart';

/// Public web pages the stores and users need (privacy, terms, deletion, support).
/// They live in web/legal/ and are served by the web build. Override the host at
/// build time with --dart-define=SITE_URL=https://your-domain once you have one.
const kSiteUrl = String.fromEnvironment('SITE_URL', defaultValue: 'https://umigo-app.onrender.com');

/// Public contact address shown in the app, the legal pages and both store listings.
const kSupportEmail = String.fromEnvironment('SUPPORT_EMAIL', defaultValue: 'support@umigo.app');

class Legal {
  static const privacy = '$kSiteUrl/legal/privacy.html';
  static const terms = '$kSiteUrl/legal/terms.html';
  static const guidelines = '$kSiteUrl/legal/guidelines.html';
  static const childSafety = '$kSiteUrl/legal/child-safety.html';
  static const deleteAccount = '$kSiteUrl/legal/delete-account.html';
  static const support = '$kSiteUrl/legal/support.html';
}

Future<void> openLink(BuildContext context, String url) async {
  final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.inAppBrowserView).catchError((_) => false);
  if (!ok && context.mounted) toast(context, 'Could not open $url');
}

Future<void> emailSupport(BuildContext context, {String subject = 'Umigo help'}) async {
  final uri = Uri(scheme: 'mailto', path: kSupportEmail, queryParameters: {'subject': subject});
  final ok = await launchUrl(uri).catchError((_) => false);
  if (!ok && context.mounted) toast(context, 'Write to us at $kSupportEmail');
}
