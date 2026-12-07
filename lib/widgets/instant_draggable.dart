import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// Custom pointer tracking state that resolves [GestureDisposition.accepted]
/// immediately upon touch contact, bypassing the distance slop requirement.
class _InstantPointerState extends MultiDragPointerState {
  _InstantPointerState(
    super.initialPosition,
    super.kind,
    super.gestureSettings,
  );

  void resolveImmediately() {
    resolve(GestureDisposition.accepted);
  }

  @override
  void checkForResolutionAfterMove() {
    // If not already resolved, accept immediately on any sub-pixel delta
    resolve(GestureDisposition.accepted);
  }

  @override
  void accepted(GestureMultiDragStartCallback starter) {
    starter(initialPosition);
  }
}

/// A [MultiDragGestureRecognizer] that accepts a drag gesture immediately on pointer down.
///
/// Unlike [ImmediateMultiDragGestureRecognizer] which waits for the pointer to move beyond
/// [kTouchSlop] before accepting, [InstantMultiDragGestureRecognizer] immediately claims
/// the gesture in the gesture arena upon touch contact. This delivers zero-latency,
/// tactile responsiveness essential for fast-paced arcade puzzle games.
class InstantMultiDragGestureRecognizer extends MultiDragGestureRecognizer {
  InstantMultiDragGestureRecognizer({
    super.debugOwner,
    super.supportedDevices,
    super.allowedButtonsFilter,
  });

  _InstantPointerState? _pendingState;

  @override
  MultiDragPointerState createNewPointerState(PointerDownEvent event) {
    final state = _InstantPointerState(
      event.position,
      event.kind,
      gestureSettings,
    );
    _pendingState = state;
    return state;
  }

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    // super.addAllowedPointer registers the state in gestureArena and sets _arenaEntry.
    // Resolving as accepted immediately starts the drag without waiting for movement.
    _pendingState?.resolveImmediately();
    _pendingState = null;
  }

  @override
  String get debugDescription => 'instant multidrag';
}

/// A high-performance, zero-delay drop-in replacement for [Draggable].
///
/// Standard [Draggable] uses [ImmediateMultiDragGestureRecognizer], which requires the
/// pointer to move more than [touchSlop] (often 18dp) before initiating the drag.
/// This causes a noticeable delay where the player feels they have to "hold" or press
/// firmly before dragging starts.
///
/// [InstantDraggable] triggers the drag avatar and callbacks instantly upon pointer contact,
/// providing immediate feedback, smooth tracking, and an agile arcade feel.
class InstantDraggable<T extends Object> extends Draggable<T> {
  const InstantDraggable({
    super.key,
    required super.child,
    required super.feedback,
    super.data,
    super.axis,
    super.childWhenDragging,
    super.feedbackOffset = Offset.zero,
    super.dragAnchorStrategy = childDragAnchorStrategy,
    super.affinity,
    super.maxSimultaneousDrags,
    super.onDragStarted,
    super.onDragUpdate,
    super.onDraggableCanceled,
    super.onDragEnd,
    super.onDragCompleted,
    super.ignoringFeedbackSemantics = true,
    super.rootOverlay = false,
    super.hitTestBehavior = HitTestBehavior.deferToChild,
    super.allowedButtonsFilter,
  });

  @override
  MultiDragGestureRecognizer createRecognizer(
    GestureMultiDragStartCallback onStart,
  ) {
    return InstantMultiDragGestureRecognizer(
      allowedButtonsFilter: allowedButtonsFilter,
    )..onStart = onStart;
  }
}
