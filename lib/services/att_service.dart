import 'dart:io' show Platform;
import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;

/// Handles iOS App Tracking Transparency (ATT) consent request for iOS 14.5+.
class AttService {
  AttService._();
  static final AttService instance = AttService._();

  /// Requests tracking authorization on iOS if needed.
  /// On Android or Web, completes immediately.
  Future<TrackingStatus> requestConsentIfNeeded() async {
    if (kIsWeb || !Platform.isIOS) {
      return TrackingStatus.notSupported;
    }

    try {
      final status = await AppTrackingTransparency.trackingAuthorizationStatus;
      if (status == TrackingStatus.notDetermined) {
        // Small delay recommended by Apple to let UI settle before presenting dialog
        await Future.delayed(const Duration(milliseconds: 350));
        final newStatus = await AppTrackingTransparency.requestTrackingAuthorization();
        debugPrint('ATT authorization status: $newStatus');
        return newStatus;
      }
      return status;
    } catch (e) {
      debugPrint('ATT consent request error: $e');
      return TrackingStatus.notSupported;
    }
  }

  /// Check current tracking status
  Future<TrackingStatus> getStatus() async {
    if (kIsWeb || !Platform.isIOS) {
      return TrackingStatus.notSupported;
    }
    try {
      return await AppTrackingTransparency.trackingAuthorizationStatus;
    } catch (_) {
      return TrackingStatus.notSupported;
    }
  }
}
