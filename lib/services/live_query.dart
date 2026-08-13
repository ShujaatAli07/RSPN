// ============================================================================
// services/live_query.dart
// ----------------------------------------------------------------------------
// The API is request/response (HTTP), but the screens were built around live
// StreamBuilders. `liveStream` wraps any async fetch into a Stream that:
//   1. emits the first result immediately,
//   2. re-fetches whenever the shared `refresh` signal fires (i.e. after a
//      mutation elsewhere in the app), and
//   3. re-fetches on a slow background timer as a safety net.
// Subscriptions are cleaned up automatically when the screen disposes.
// ============================================================================

import 'dart:async';

/// Creates a reactive single-subscription stream around an async [fetch].
///
/// [refresh] is a broadcast stream (e.g. the provider's "data changed" signal)
/// that triggers an immediate re-fetch. [interval] sets the background poll
/// cadence. Errors are forwarded to the stream so StreamBuilder can show them.
Stream<T> liveStream<T>({
  required Future<T> Function() fetch,
  required Stream<void> refresh,
  Duration interval = const Duration(seconds: 15),
}) {
  return Stream.multi((controller) {
    var cancelled = false;
    var fetching = false;

    Future<void> emit() async {
      if (cancelled || fetching) return;
      fetching = true;
      try {
        controller.add(await fetch());
      } catch (e) {
        if (!cancelled) controller.addError(e);
      } finally {
        fetching = false;
      }
    }

    emit();
    final refreshSub = refresh.listen((_) => emit());
    final timer = Timer.periodic(interval, (_) => emit());

    controller.onCancel = () {
      cancelled = true;
      refreshSub.cancel();
      timer.cancel();
    };
  });
}
