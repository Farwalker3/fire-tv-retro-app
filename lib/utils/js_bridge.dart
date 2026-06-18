class JsBridge {
  static const String keySimulationScript = '''
    window.simulateKeyPress = function(key, keyCode) {
      var target = document.activeElement || document.body || document.documentElement;
      
      var code = 'Key' + key.toUpperCase();
      if (key === ' ') {
        code = 'Space';
      } else if (key === 'ArrowLeft' || key === 'ArrowRight' || key === 'ArrowUp' || key === 'ArrowDown') {
        code = key;
      } else if (key >= '0' && key <= '9') {
        code = 'Digit' + key;
      } else if (key === '+' || key === '=') {
        code = 'Equal';
      } else if (key === '-') {
        code = 'Minus';
      }
      
      var eventInit = {
        key: key,
        keyCode: keyCode,
        which: keyCode,
        code: code,
        bubbles: true,
        cancelable: true,
        view: window
      };

      // Create and dispatch events
      var downEvent = new KeyboardEvent('keydown', eventInit);
      target.dispatchEvent(downEvent);
      document.dispatchEvent(downEvent);
      window.dispatchEvent(downEvent);

      var pressEvent = new KeyboardEvent('keypress', eventInit);
      target.dispatchEvent(pressEvent);
      document.dispatchEvent(pressEvent);
      window.dispatchEvent(pressEvent);

      var upEvent = new KeyboardEvent('keyup', eventInit);
      target.dispatchEvent(upEvent);
      document.dispatchEvent(upEvent);
      window.dispatchEvent(upEvent);
      
      console.log("Antigravity SimKey: " + key + " (" + keyCode + ", " + code + ")");
      return "Success";
    };
  ''';

  static String getSimulateKeyCall(String key, int keyCode) {
    // Escape single quotes for javascript safety
    final escapedKey = key.replaceAll("'", "\\'");
    return "window.simulateKeyPress('$escapedKey', $keyCode);";
  }
}
