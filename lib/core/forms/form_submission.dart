import 'package:material_ui/material_ui.dart';

/// Progress and failure of a form that saves to the server.
mixin FormSubmission<W extends StatefulWidget> on State<W> {
  var _isBusy = false;
  String? _failure;

  bool get isBusy => _isBusy;

  /// Why the last attempt failed, for the user.
  String? get failure => _failure;

  String describeFailure(Object error);

  /// Runs [save] and returns whether it succeeded.
  Future<bool> submit(Future<void> Function() save) async {
    setState(() {
      _isBusy = true;
      _failure = null;
    });
    String? failure;
    try {
      await save();
    } catch (error, stackTrace) {
      debugPrint('Saving failed: $error\n$stackTrace');
      failure = describeFailure(error);
    }
    if (mounted) {
      setState(() {
        _isBusy = false;
        _failure = failure;
      });
    }
    return failure == null;
  }
}
