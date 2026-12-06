import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:voo_navigation_core/voo_navigation_core.dart';

/// A navigation item that displays an action button with a modal popup.
///
/// When tapped, the button opens a modal above it with custom content.
/// The icon rotates when the modal opens (+ to x effect).
class VooActionNavItem extends StatefulWidget {
  /// The action item configuration
  final VooActionNavigationItem actionItem;

  /// Whether to enable haptic feedback on tap
  final bool enableHapticFeedback;

  /// Animation duration
  final Duration animationDuration;

  /// Custom color for the button circle
  final Color? circleColor;

  /// Diameter of the tappable circle. Defaults to the in-bar item size.
  final double? diameter;

  const VooActionNavItem({
    super.key,
    required this.actionItem,
    this.enableHapticFeedback = true,
    this.animationDuration = const Duration(
      milliseconds: VooNavigationTokens.expandableNavAnimationDurationMs,
    ),
    this.circleColor,
    this.diameter,
  });

  @override
  State<VooActionNavItem> createState() => _VooActionNavItemState();
}

class _VooActionNavItemState extends State<VooActionNavItem>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  OverlayEntry? _overlayEntry;
  bool _isModalOpen = false;
  final GlobalKey _buttonKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: widget.animationDuration,
      vsync: this,
    );
  }

  @override
  void dispose() {
    // Remove overlay synchronously without animation (controller may be disposed)
    _overlayEntry?.remove();
    _overlayEntry = null;
    _animationController.dispose();
    super.dispose();
  }

  void _toggleModal() {
    if (widget.enableHapticFeedback) {
      HapticFeedback.mediumImpact();
    }

    if (_isModalOpen) {
      _closeModal();
    } else {
      _openModal();
    }
  }

  void _openModal() {
    setState(() {
      _isModalOpen = true;
    });

    _animationController.forward();

    // Capture the theme from the widget's context to pass to the overlay
    final theme = Theme.of(context);

    _overlayEntry = OverlayEntry(
      builder: (overlayContext) =>
          Theme(data: theme, child: _buildModalOverlay(overlayContext)),
    );

    Overlay.of(context).insert(_overlayEntry!);
  }

  void _closeModal() {
    if (!_isModalOpen) return;

    final entry = _overlayEntry;
    _overlayEntry = null;
    var removed = false;
    void removeEntry() {
      if (removed || entry == null) return;
      removed = true;
      entry.remove();
    }

    _animationController.reverse().then((_) => removeEntry());
    Future<void>.delayed(
      widget.animationDuration + const Duration(milliseconds: 100),
      removeEntry,
    );

    setState(() {
      _isModalOpen = false;
    });
    entry?.markNeedsBuild();
  }

  Widget _buildModalOverlay(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final chrome = widget.actionItem.modalChrome;

    // Calculate modal position (centered)
    final modalWidth = screenSize.width * (chrome?.widthFactor ?? 0.9);
    final modalLeft = (screenSize.width - modalWidth) / 2;

    // Get button position for arrow
    double arrowX = modalWidth / 2; // Default to center
    try {
      final RenderBox? buttonBox =
          _buttonKey.currentContext?.findRenderObject() as RenderBox?;
      if (buttonBox != null && buttonBox.hasSize) {
        final buttonPosition = buttonBox.localToGlobal(Offset.zero);
        final buttonCenterX = buttonPosition.dx + buttonBox.size.width / 2;
        arrowX = buttonCenterX - modalLeft;
      }
    } catch (_) {
      // Use default center position
    }

    // Position modal above the nav bar
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final topPadding = MediaQuery.of(context).padding.top;
    final navBarHeight =
        VooNavigationTokens.expandableNavBarHeight + 8 + bottomPadding;
    final modalBottom = navBarHeight + 8;
    final modalTop = topPadding + 16;

    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        return IgnorePointer(
          ignoring: !_isModalOpen,
          child: Stack(
            children: [
              // Backdrop
              if (widget.actionItem.closeOnTapOutside)
                Positioned.fill(
                  child: GestureDetector(
                    onTap: _closeModal,
                    child: AnimatedOpacity(
                      opacity:
                          _animationController.value *
                          (chrome?.barrierOpacity ?? 0.5),
                      duration: Duration.zero,
                      child: Container(
                        color: chrome?.barrierColor ?? Colors.black,
                      ),
                    ),
                  ),
                ),

              // Modal - positioned to allow expansion, content controls sizing
              Positioned(
                left: modalLeft,
                right: modalLeft,
                bottom: modalBottom,
                top: modalTop,
                child: _ActionNavModalContent(
                  actionItem: widget.actionItem,
                  animation: _animationController,
                  onClose: _closeModal,
                  width: modalWidth,
                  arrowPosition: arrowX,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildIcon() {
    final icon = _isModalOpen
        ? widget.actionItem.effectiveActiveIcon
        : widget.actionItem.icon;
    return icon;
  }

  @override
  Widget build(BuildContext context) {
    final circleColor =
        widget.circleColor ??
        widget.actionItem.backgroundColor ??
        context.expandableNavSelectedCircle();

    return GestureDetector(
      key: _buttonKey,
      onTap: _toggleModal,
      behavior: HitTestBehavior.opaque,
      child: Tooltip(
        message: widget.actionItem.tooltip ?? '',
        child: Container(
          height: widget.diameter ?? VooNavigationTokens.expandableNavSelectedCircleSize + 4,
          padding: EdgeInsets.symmetric(horizontal: widget.diameter == null ? 3.0 : 0.0),
          child: Center(
            child: AnimatedBuilder(
              animation: _animationController,
              builder: (context, child) {
                return Container(
                  width: widget.diameter ?? VooNavigationTokens.expandableNavSelectedCircleSize,
                  height: widget.diameter ?? VooNavigationTokens.expandableNavSelectedCircleSize,
                  decoration: BoxDecoration(
                    color: circleColor,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Transform.rotate(
                      angle:
                          _animationController.value *
                          math.pi /
                          4, // 45 degrees
                      child: _buildIcon(),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Internal widget for the modal content
class _ActionNavModalContent extends StatelessWidget {
  final VooActionNavigationItem actionItem;
  final Animation<double> animation;
  final VoidCallback onClose;
  final double width;
  final double arrowPosition;

  const _ActionNavModalContent({
    required this.actionItem,
    required this.animation,
    required this.onClose,
    required this.width,
    required this.arrowPosition,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final chrome = actionItem.modalChrome;
    final bgColor = chrome?.backgroundColor ?? context.expandableNavBackground;
    final borderRadius = chrome?.borderRadius ?? BorderRadius.circular(16);

    // Create curved animations
    final slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic));

    final scaleAnimation = Tween<double>(
      begin: 0.8,
      end: 1.0,
    ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic));

    final fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: animation,
        curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
      ),
    );

    Widget modalContainer = Container(
      width: width,
      // No height constraints - content controls its own sizing
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: borderRadius,
        border:
            chrome?.border ??
            Border.all(
              color: context.expandableNavBorder,
              width: VooNavigationTokens.expandableNavBorderWidth,
            ),
        boxShadow: chrome?.boxShadow ?? context.vooMinimal.dropdownShadow,
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: Material(
          color: Colors.transparent,
          child: Theme(
            data: theme.copyWith(
              listTileTheme: ListTileThemeData(
                textColor: theme.colorScheme.onSurface,
                iconColor: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            child: actionItem.modalBuilder(context, onClose),
          ),
        ),
      ),
    );

    return SlideTransition(
      position: slideAnimation,
      child: ScaleTransition(
        scale: scaleAnimation,
        alignment: Alignment.bottomCenter,
        child: FadeTransition(
          opacity: fadeAnimation,
          // Align to bottom so content appears above nav bar
          // Content can expand to fill space via its own isExpanded property
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            mainAxisSize: MainAxisSize.max,
            children: [
              // Modal content - uses Flexible to allow content to size itself
              // or expand to fill available space
              Flexible(child: modalContainer),

              // Arrow indicator positioned at button location
              SizedBox(
                width: width,
                height: 8,
                child: CustomPaint(
                  painter: _PositionedArrowPainter(
                    color: bgColor,
                    borderColor: context.expandableNavBorder,
                    borderWidth: VooNavigationTokens.expandableNavBorderWidth,
                    arrowCenterX: arrowPosition,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Custom painter for the arrow indicator pointing down from the modal
class _PositionedArrowPainter extends CustomPainter {
  final Color color;
  final Color borderColor;
  final double borderWidth;
  final double arrowCenterX;

  _PositionedArrowPainter({
    required this.color,
    required this.borderColor,
    required this.borderWidth,
    required this.arrowCenterX,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const arrowWidth = 16.0;
    const arrowHeight = 8.0;

    // Clamp arrow position to stay within bounds
    final clampedX = arrowCenterX.clamp(
      arrowWidth / 2,
      size.width - arrowWidth / 2,
    );
    final left = clampedX - arrowWidth / 2;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth;

    final path = Path()
      ..moveTo(left, 0)
      ..lineTo(left + arrowWidth / 2, arrowHeight)
      ..lineTo(left + arrowWidth, 0)
      ..close();

    // Draw fill
    canvas.drawPath(path, paint);

    // Draw border (only the two angled lines, not the top)
    final borderPath = Path()
      ..moveTo(left, 0)
      ..lineTo(left + arrowWidth / 2, arrowHeight)
      ..lineTo(left + arrowWidth, 0);

    canvas.drawPath(borderPath, borderPaint);
  }

  @override
  bool shouldRepaint(covariant _PositionedArrowPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.borderColor != borderColor ||
        oldDelegate.borderWidth != borderWidth ||
        oldDelegate.arrowCenterX != arrowCenterX;
  }
}
