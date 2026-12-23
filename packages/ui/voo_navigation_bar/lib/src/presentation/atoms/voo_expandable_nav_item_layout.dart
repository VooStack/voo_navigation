import 'package:flutter/material.dart';
import 'package:voo_navigation_core/voo_navigation_core.dart';
import 'package:voo_navigation_bar/src/presentation/molecules/voo_expandable_nav_item.dart';

/// Shared layout constants for expandable nav items.
/// Using atomic design to ensure consistency across all nav item types.
class VooExpandableNavItemLayout {
  VooExpandableNavItemLayout._();

  /// Circle size for nav items
  static const double circleSize = 48.0;

  /// Diameter of an avatar shown inside a slot.
  static const double avatarSize = 30.0;

  /// Height of the dock that holds the slots.
  static const double dockHeight = 60.0;

  /// Padding between the dock's edge and its slots.
  static const double dockPadding = 6.0;

  /// Width of the dock's ring, which is inside [dockPadding].
  static const double dockBorderWidth = 1.0;

  /// Padding around the circle
  static const double circlePadding = 0.0;

  /// Spacing between circle and label
  static const double spacing = 6.0;

  /// Padding at the text edge of the expanded item
  static const double textPadding = 10.0;

  /// Container height based on circle size and padding
  static double get containerHeight => circleSize + (circlePadding * 2);

  /// Measures the width needed for a label. Returns 0 if the label is null or empty
  /// so the selected state collapses to an icon-only circle.
  static double measureLabelWidth(String? label, double maxWidth) => 0.0;

  /// Builds the circle container that holds the icon or avatar
  static Widget buildCircle({required Widget child, required Color color}) {
    return SizedBox(
      width: circleSize,
      height: circleSize,
      child: Center(child: child),
    );
  }

  /// Builds the label widget with proper styling. Accepts a nullable text;
  /// when null, renders an empty string (caller is expected to zero out width).
  static Widget buildLabel({required String? text, required double opacity, required Color color}) {
    return Opacity(
      opacity: opacity,
      child: Text(
        text ?? '',
        style: TextStyle(color: color, fontSize: VooNavigationTokens.expandableNavLabelFontSize, fontWeight: VooNavigationTokens.expandableNavLabelFontWeight),
        maxLines: 1,
        overflow: TextOverflow.clip,
      ),
    );
  }

  /// Builds the row children based on label position.
  /// This is the single source of truth for nav item layout.
  static List<Widget> buildRowChildren({
    required Widget circle,
    required Widget label,
    required double animatedLabelWidth,
    required double animatedSpacing,
    required double animatedTextPadding,
    required VooExpandableLabelPosition labelPosition,
  }) {
    final isLabelStart = labelPosition == VooExpandableLabelPosition.start;

    if (isLabelStart) {
      // Label on left, circle on right (items to the RIGHT of action button)
      return [
        SizedBox(width: animatedTextPadding),
        SizedBox(
          width: animatedLabelWidth,
          child: Align(alignment: Alignment.centerRight, child: label),
        ),
        SizedBox(width: animatedSpacing),
        circle,
      ];
    } else {
      // Circle on left, label on right (items to the LEFT of action button)
      return [
        circle,
        SizedBox(width: animatedSpacing),
        SizedBox(
          width: animatedLabelWidth,
          child: Align(alignment: Alignment.centerLeft, child: label),
        ),
        SizedBox(width: animatedTextPadding),
      ];
    }
  }

  /// Builds the outer container with background decoration.
  ///
  /// The ring is painted, not laid out: a [Container] would pad its child by the
  /// border's width and turn the unlabelled selection into an oval.
  static Widget buildContainer({required BuildContext context, required List<Widget> rowChildren, required double progress}) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: progress),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: progress)),
        borderRadius: BorderRadius.circular(containerHeight / 2),
      ),
      child: SizedBox(
        height: containerHeight,
        child: Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.center, children: rowChildren),
      ),
    );
  }

  static Color selectedIconColor(BuildContext context) => Theme.of(context).colorScheme.onSurface;

  static Color unselectedIconColor(BuildContext context) => Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.7);
}
