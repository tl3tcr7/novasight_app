import 'dart:io';
import 'package:url_launcher/url_launcher.dart';

class MapLauncher {
  MapLauncher._();

  static Future<void> openSearch(String query) async {
    final encoded = Uri.encodeComponent(query);
    Uri uri;

    if (Platform.isIOS) {
      uri = Uri.parse('https://maps.apple.com/?q=$encoded');
    } else if (Platform.isAndroid) {
      uri = Uri.parse('geo:0,0?q=$encoded');
    } else {
      uri = Uri.parse(
          'https://www.google.com/maps/search/?api=1&query=$encoded');
    }

    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        throw Exception('Could not launch');
      }
    } catch (_) {
      final fallback = Uri.parse(
          'https://www.google.com/maps/search/?api=1&query=$encoded');
      await launchUrl(fallback, mode: LaunchMode.externalApplication);
    }
  }

  static Future<void> openDirectionsCoords({
    required double destLat,
    required double destLng,
    String label = 'Destination',
  }) async {
    Uri uri;
    if (Platform.isIOS) {
      uri = Uri.parse(
          'https://maps.apple.com/?daddr=$destLat,$destLng&dirflg=d');
    } else if (Platform.isAndroid) {
      uri = Uri.parse('google.navigation:q=$destLat,$destLng');
    } else {
      uri = Uri.parse(
          'https://www.google.com/maps/dir/?api=1&destination=$destLat,$destLng');
    }

    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        throw Exception('Could not launch');
      }
    } catch (_) {
      final fallback = Uri.parse(
          'https://www.google.com/maps/dir/?api=1&destination=$destLat,$destLng');
      await launchUrl(fallback, mode: LaunchMode.externalApplication);
    }
  }

  static Future<void> openDirections(String destination) async {
    final encoded = Uri.encodeComponent(destination);
    Uri uri;

    if (Platform.isIOS) {
      uri = Uri.parse('https://maps.apple.com/?daddr=$encoded&dirflg=d');
    } else if (Platform.isAndroid) {
      uri = Uri.parse('google.navigation:q=$encoded');
    } else {
      uri = Uri.parse(
          'https://www.google.com/maps/dir/?api=1&destination=$encoded');
    }

    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        throw Exception('Could not launch');
      }
    } catch (_) {
      final fallback = Uri.parse(
          'https://www.google.com/maps/dir/?api=1&destination=$encoded');
      await launchUrl(fallback, mode: LaunchMode.externalApplication);
    }
  }
}