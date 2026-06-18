import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class RemoteButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final VoidCallback onPressed;
  final Color activeColor;
  final FocusNode? focusNode;
  final bool isLarge;

  const RemoteButton({
    super.key,
    required this.label,
    this.icon,
    required this.onPressed,
    this.activeColor = const Color(0xFF00E5FF), // Cyber Cyan
    this.focusNode,
    this.isLarge = false,
  });

  @override
  State<RemoteButton> createState() => _RemoteButtonState();
}

class _RemoteButtonState extends State<RemoteButton> {
  late final FocusNode _focusNode;
  bool _isFocused = false;
  final GlobalKey _buttonKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _focusNode = widget.focusNode ?? FocusNode();
    _focusNode.addListener(_onFocusChange);
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    // Only dispose if we created it
    if (widget.focusNode == null) {
      _focusNode.dispose();
    }
    super.dispose();
  }

  void _onFocusChange() {
    if (!mounted) return;
    setState(() {
      _isFocused = _focusNode.hasFocus;
    });

    // Auto-scroll the ListView to ensure this button is visible
    // when it gains focus via D-pad navigation
    if (_isFocused && _buttonKey.currentContext != null) {
      Scrollable.ensureVisible(
        _buttonKey.currentContext!,
        alignment: 0.5, // center the item in the scrollable area
        duration: const Duration(milliseconds: 200),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasIcon = widget.icon != null;
    
    return Focus(
      focusNode: _focusNode,
      onKeyEvent: (node, event) {
        // Only fire on KeyDown to prevent double-triggering
        if (event is! KeyDownEvent) {
          return KeyEventResult.ignored;
        }
        // Trigger onPressed on D-pad Center / Select / Enter key down
        final key = event.logicalKey;
        final isSelect = key == LogicalKeyboardKey.select || 
                         key == LogicalKeyboardKey.enter || 
                         key == LogicalKeyboardKey.numpadEnter;
        if (isSelect) {
          widget.onPressed();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: GestureDetector(
        onTap: widget.onPressed,
        child: TweenAnimationBuilder<double>(
          key: _buttonKey,
          duration: const Duration(milliseconds: 150),
          tween: Tween<double>(begin: 1.0, end: _isFocused ? 1.08 : 1.0),
          builder: (context, scale, child) {
            return Transform.scale(
              scale: scale,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: EdgeInsets.symmetric(
                  horizontal: widget.isLarge ? 16 : 8,
                  vertical: widget.isLarge ? 14 : 10,
                ),
                decoration: BoxDecoration(
                  color: _isFocused
                      ? widget.activeColor.withValues(alpha:0.2)
                      : Colors.black.withValues(alpha:0.4),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _isFocused
                        ? widget.activeColor
                        : Colors.white.withValues(alpha:0.15),
                    width: _isFocused ? 2.5 : 1.0,
                  ),
                  boxShadow: _isFocused
                      ? [
                          BoxShadow(
                            color: widget.activeColor.withValues(alpha:0.5),
                            blurRadius: 12,
                            spreadRadius: 2,
                          ),
                        ]
                      : [
                          BoxShadow(
                            color: Colors.black.withValues(alpha:0.2),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                ),
                child: child,
              ),
            );
          },
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: widget.isLarge ? MainAxisSize.max : MainAxisSize.min,
            children: [
              if (hasIcon) ...[
                Icon(
                  widget.icon,
                  size: widget.isLarge ? 20 : 16,
                  color: _isFocused ? widget.activeColor : Colors.white70,
                ),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  widget.label,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _isFocused ? Colors.white : Colors.white.withValues(alpha:0.9),
                    fontSize: widget.isLarge ? 14 : 12,
                    fontWeight: _isFocused ? FontWeight.bold : FontWeight.w500,
                    letterSpacing: 0.5,
                    fontFamily: 'monospace',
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
