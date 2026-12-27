import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// IME-safe TextField that prevents Flutter Windows' `maxLines: 1`
/// `FilteringTextInputFormatter.singleLineFormatter` composition loop
/// (which causes Microsoft Japanese IME Hiragana characters to duplicate).
///
/// Always keeps `maxLines >= 2` and `inputFormatters: const []`, never mutates
/// `controller.value` while `composing` is active, and guards `Enter` against
/// prematurely submitting while confirming Japanese Hiragana clauses (`確定`).
class ImeSafeTextField extends StatefulWidget {
  final TextEditingController controller;
  final InputDecoration? decoration;
  final int minLines;
  final int maxLines;
  final bool autofocus;
  final bool isJapaneseMode;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onTap;

  const ImeSafeTextField({
    super.key,
    required this.controller,
    this.decoration,
    this.minLines = 1,
    int maxLines = 2,
    this.autofocus = false,
    this.isJapaneseMode = false,
    this.onSubmitted,
    this.onTap,
  }) : maxLines = maxLines < 2 ? 2 : maxLines;

  @override
  State<ImeSafeTextField> createState() => _ImeSafeTextFieldState();
}

class _ImeSafeTextFieldState extends State<ImeSafeTextField> {
  late final FocusNode _focusNode;
  DateTime? _lastComposingAt;
  bool _strippingNewline = false;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode(onKeyEvent: _handleKeyEvent);
    widget.controller.addListener(_onControllerChanged);
  }

  @override
  void didUpdateWidget(covariant ImeSafeTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerChanged);
      widget.controller.addListener(_onControllerChanged);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    _focusNode.dispose();
    super.dispose();
  }

  bool get _isActivelyComposing {
    final c = widget.controller.value.composing;
    return c.isValid && !c.isCollapsed;
  }

  void _onControllerChanged() {
    if (_strippingNewline) return;
    final val = widget.controller.value;
    if (val.composing.isValid && !val.composing.isCollapsed) {
      _lastComposingAt = DateTime.now();
      return;
    }

    // Only strip stray CR/LF AFTER composition has ended, never mid-composition.
    if (widget.minLines == 1 && widget.maxLines == 2 && (val.text.contains('\n') || val.text.contains('\r'))) {
      final cleaned = val.text.replaceAll(RegExp(r'[\r\n]+'), '');
      final offset = val.selection.baseOffset.clamp(0, cleaned.length);
      _strippingNewline = true;
      widget.controller.value = TextEditingValue(
        text: cleaned,
        selection: TextSelection.collapsed(offset: offset),
        composing: TextRange.empty,
      );
      _strippingNewline = false;
    }
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final isEnter = event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter;
    if (!isEnter || widget.onSubmitted == null) return KeyEventResult.ignored;

    // Never submit while IME is actively composing OR within 120ms of commit (確定).
    if (_isActivelyComposing) return KeyEventResult.ignored;
    if (_lastComposingAt != null &&
        DateTime.now().difference(_lastComposingAt!).inMilliseconds < 120) {
      return KeyEventResult.ignored;
    }

    final kb = HardwareKeyboard.instance;
    final ctrlHeld = kb.isControlPressed || kb.isMetaPressed;

    if (widget.isJapaneseMode) {
      // In Japanese mode, plain Enter belongs strictly to IME clause confirmation (確定).
      if (!ctrlHeld) return KeyEventResult.ignored;
      final cleaned = widget.controller.text.replaceAll(RegExp(r'[\r\n]+'), ' ').trim();
      if (cleaned.isNotEmpty) {
        widget.onSubmitted!(cleaned);
      }
      return KeyEventResult.handled;
    }

    if (kb.isShiftPressed) return KeyEventResult.ignored;
    final cleaned = widget.controller.text.replaceAll(RegExp(r'[\r\n]+'), ' ').trim();
    if (cleaned.isNotEmpty) {
      widget.onSubmitted!(cleaned);
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: widget.controller,
      focusNode: _focusNode,
      autofocus: widget.autofocus,
      minLines: widget.minLines,
      maxLines: widget.maxLines,
      keyboardType: TextInputType.multiline,
      inputFormatters: const [],
      decoration: widget.decoration,
      onTap: widget.onTap,
    );
  }
}
