import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A 6-box OTP entry backed by a single hidden [TextField].
///
/// Using one real input (instead of one field per box) means the platform
/// keyboard handles backspace, paste (long-press → Paste) and SMS autofill
/// natively, which per-box fields can't do reliably on Android/iOS.
class OtpInputField extends StatefulWidget {
  final TextEditingController controller;
  final FocusNode? focusNode;
  final int length;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onCompleted;
  final bool autofocus;
  final bool enabled;

  final double boxWidth;
  final double boxHeight;
  final double borderRadius;
  final double borderWidth;
  final Color borderColor;
  final Color activeBorderColor;
  final Color fillColor;
  final TextStyle textStyle;

  const OtpInputField({
    super.key,
    required this.controller,
    this.focusNode,
    this.length = 6,
    this.onChanged,
    this.onCompleted,
    this.autofocus = false,
    this.enabled = true,
    this.boxWidth = 48,
    this.boxHeight = 56,
    this.borderRadius = 14,
    this.borderWidth = 1,
    this.borderColor = const Color(0xFFD0D0D0),
    this.activeBorderColor = const Color(0xFF4D6483),
    this.fillColor = Colors.transparent,
    this.textStyle = const TextStyle(
      fontFamily: 'Outfit',
      fontSize: 20,
      fontWeight: FontWeight.w600,
      color: Colors.black,
    ),
  });

  @override
  State<OtpInputField> createState() => _OtpInputFieldState();
}

class _OtpInputFieldState extends State<OtpInputField> {
  FocusNode? _ownFocusNode;
  FocusNode get _focusNode => widget.focusNode ?? (_ownFocusNode ??= FocusNode());

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onControllerChanged);
    _focusNode.addListener(_onControllerChanged);
  }

  @override
  void didUpdateWidget(covariant OtpInputField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerChanged);
      widget.controller.addListener(_onControllerChanged);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    _focusNode.removeListener(_onControllerChanged);
    _ownFocusNode?.dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    if (mounted) setState(() {});
  }

  void _handleChanged(String value) {
    widget.onChanged?.call(value);
    if (value.length == widget.length) {
      widget.onCompleted?.call(value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final code = widget.controller.text;
    final hasFocus = _focusNode.hasFocus;
    // Highlight the box the next digit will go into.
    final activeIndex = code.length.clamp(0, widget.length - 1);

    // OTP codes are always read left-to-right, also in Arabic.
    return Directionality(
      textDirection: TextDirection.ltr,
      child: SizedBox(
        height: widget.boxHeight,
        child: Stack(
          children: [
            // Visible boxes (ignore pointer so taps reach the TextField).
            IgnorePointer(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(widget.length, (index) {
                  final isActive =
                      hasFocus && widget.enabled && index == activeIndex;
                  return Container(
                    width: widget.boxWidth,
                    height: widget.boxHeight,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: widget.fillColor,
                      borderRadius: BorderRadius.circular(widget.borderRadius),
                      border: Border.all(
                        color: isActive
                            ? widget.activeBorderColor
                            : widget.borderColor,
                        width: widget.borderWidth,
                      ),
                    ),
                    child: Text(
                      index < code.length ? code[index] : '',
                      style: widget.textStyle,
                    ),
                  );
                }),
              ),
            ),
            // The real input: transparent, spans all boxes so a tap anywhere
            // focuses it and long-press shows the Paste menu.
            Positioned.fill(
              child: TextField(
                controller: widget.controller,
                focusNode: _focusNode,
                autofocus: widget.autofocus,
                enabled: widget.enabled,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.oneTimeCode],
                showCursor: false,
                enableSuggestions: false,
                autocorrect: false,
                cursorColor: Colors.transparent,
                cursorWidth: 0,
                style: const TextStyle(
                  color: Colors.transparent,
                  fontSize: 1,
                  height: 1,
                ),
                inputFormatters: [_OtpFormatter(widget.length)],
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  disabledBorder: InputBorder.none,
                  counterText: '',
                  contentPadding: EdgeInsets.zero,
                  isCollapsed: true,
                  filled: false,
                ),
                onChanged: _handleChanged,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Keeps only digits, caps the length, and always keeps the caret at the end
/// so typing/backspace behave like a sequence of boxes. When a whole code is
/// pasted over existing digits, the pasted code wins.
class _OtpFormatter extends TextInputFormatter {
  final int length;
  _OtpFormatter(this.length);

  static String _digits(String value) => value.replaceAll(RegExp(r'\D'), '');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final oldDigits = _digits(oldValue.text);
    var digits = _digits(newValue.text);

    if (digits.length > length) {
      final addedCount = digits.length - oldDigits.length;
      if (addedCount >= length && digits.startsWith(oldDigits)) {
        // Pasted a full code after existing digits: use the pasted part.
        digits = digits.substring(oldDigits.length, oldDigits.length + length);
      } else {
        digits = digits.substring(0, length);
      }
    }

    return TextEditingValue(
      text: digits,
      selection: TextSelection.collapsed(offset: digits.length),
    );
  }
}
