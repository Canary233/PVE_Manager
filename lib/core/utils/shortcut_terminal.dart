import 'package:xterm/xterm.dart';

/// Applies shortcut-bar modifiers to the next keyboard or IME input only.
class ShortcutTerminal extends Terminal {
  ShortcutTerminal({
    required super.platform,
    required super.onOutput,
    required super.onResize,
    required this.onModifiersChanged,
  });

  final void Function() onModifiersChanged;
  final _pending = <TerminalKey>{};

  bool get ctrlActive => _pending.contains(TerminalKey.controlLeft);
  bool get altActive => _pending.contains(TerminalKey.altLeft);

  void tapModifier(TerminalKey key) {
    assert(key == TerminalKey.controlLeft || key == TerminalKey.altLeft);
    if (_pending.add(key)) {
      onModifiersChanged();
      return;
    }

    clearModifiers();
    // A standalone modifier is a key event. A traditional PTY has no byte
    // sequence for it, so let the terminal's input handler decide what to emit.
    super.keyInput(key);
  }

  void clearModifiers() {
    if (_pending.isEmpty) return;
    _pending.clear();
    onModifiersChanged();
  }

  @override
  bool keyInput(
    TerminalKey key, {
    bool shift = false,
    bool alt = false,
    bool ctrl = false,
  }) {
    if (_pending.isEmpty || _physicalModifiers.contains(key)) {
      return super.keyInput(key, shift: shift, alt: alt, ctrl: ctrl);
    }

    ctrl = ctrl || ctrlActive;
    alt = alt || altActive;
    final letter = key.index - TerminalKey.keyA.index;
    if (letter >= 0 && letter < 26) {
      final code = (shift ? 0x41 : 0x61) + letter;
      _sendModifiedText(String.fromCharCode(code), ctrl: ctrl, alt: alt);
      return true;
    }

    // The pinned keytab maps Alt+arrows to Ctrl+arrows and omits Ctrl+Alt.
    final arrow = _arrows[key];
    if (alt && arrow != null) {
      final modifier = 3 + (ctrl ? 4 : 0) + (shift ? 1 : 0);
      clearModifiers();
      super.textInput('\x1b[1;$modifier$arrow');
      return true;
    }

    final handled = super.keyInput(key, shift: shift, alt: alt, ctrl: ctrl);
    // TerminalView retries unhandled printable keys via textInput.
    if (handled) clearModifiers();
    return handled;
  }

  @override
  void textInput(String text) {
    if (_pending.isEmpty || text.isEmpty) {
      super.textInput(text);
      return;
    }
    _sendModifiedText(text, ctrl: ctrlActive, alt: altActive);
  }

  void _sendModifiedText(String text, {required bool ctrl, required bool alt}) {
    clearModifiers();
    if (ctrl) {
      final first = text.codeUnitAt(0);
      final control = switch (first) {
        >= 0x40 && <= 0x5f || >= 0x61 && <= 0x7a => first & 0x1f,
        0x20 => 0, // Space
        0x2f => 0x1f, // /
        0x7c => 0x1c, // |
        0x3f => 0x7f, // ?
        _ => null,
      };
      if (control != null) {
        text = String.fromCharCode(control) + text.substring(1);
      }
    }
    super.textInput(alt ? '\x1b$text' : text);
  }

  @override
  void paste(String text) {
    clearModifiers();
    super.paste(text);
  }

  static const _physicalModifiers = {
    TerminalKey.controlLeft,
    TerminalKey.controlRight,
    TerminalKey.altLeft,
    TerminalKey.altRight,
    TerminalKey.shiftLeft,
    TerminalKey.shiftRight,
    TerminalKey.metaLeft,
    TerminalKey.metaRight,
  };

  static const _arrows = {
    TerminalKey.arrowUp: 'A',
    TerminalKey.arrowDown: 'B',
    TerminalKey.arrowRight: 'C',
    TerminalKey.arrowLeft: 'D',
  };
}
