import '../../../core/l10n/l10n.dart';

/// Translated labour labels.
extension LabourLabels on AppLocalizations {
  /// "Present" or "Absent".
  String attendanceText(bool present) => present ? attPresent : attAbsent;
}
