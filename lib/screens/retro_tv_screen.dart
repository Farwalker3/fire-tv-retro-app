import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

/// Channel definition — mirrors the JS CHANNEL_REGISTRY.
class _Channel {
  final String key;
  final String name;
  final String num;
  final String? url; // null = Nightstation (local)
  const _Channel(this.key, this.name, this.num, [this.url]);
}

/// Nightstation Fire TV WebView wrapper.
///
/// D-pad mapping:
///   ▲▼ Up/Down  → Switch Nightstation channels (always, on any screen)
///   ◄► Left/Right → Pass through to current site (retro TV internal channels)
///   Select/Enter → EPG guide (Nightstation) or Power toggle (retro sites)
///   Back → Return to Nightstation / close EPG
class NightstationScreen extends StatefulWidget {
  const NightstationScreen({Key? key}) : super(key: key);

  @override
  State<NightstationScreen> createState() => _NightstationScreenState();
}

class _NightstationScreenState extends State<NightstationScreen>
    with WidgetsBindingObserver {
  late final WebViewController _controller;
  bool _isLoading = true;
  bool _isBackgrounded = false;

  // TODO: Change to 'https://tv.kodair.us/' for production
  static const _nightstationUrl = 'http://192.168.1.200:8091/';

  /// Master channel list — Up/Down cycles through these from any screen
  static const List<_Channel> _channels = [
    _Channel('ns',       'NIGHTSTATION', '001'),
    _Channel('retro50',  '50s TV',       '002', 'https://50s.myretrotvs.com/'),
    _Channel('retro60',  '60s TV',       '003', 'https://60s.myretrotvs.com/'),
    _Channel('retro70',  '70s TV',       '004', 'https://70s.myretrotvs.com/'),
    _Channel('retro80',  '80s TV',       '005', 'https://80s.myretrotvs.com/'),
    _Channel('retro90',  '90s TV',       '006', 'https://90s.myretrotvs.com/'),
    _Channel('retro00',  '2000s TV',     '007', 'https://00s.myretrotvs.com/'),
    _Channel('chill',    'CHILLHOP',     '008',
        'https://www.youtube.com/embed/videoseries?list=PLt7bG0K25iXjjrfjMxkI6ClvebydMpT4b&autoplay=1&controls=0'),
  ];

  /// Current channel index
  int _channelIndex = 0;

  /// The currently loaded URL
  String _currentUrl = _nightstationUrl;

  /// Whether we're on a non-Nightstation channel
  bool get _onExternalChannel => _channelIndex != 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initController();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  void _initController() {
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setUserAgent(
          "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
          "(KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36")
      ..setNavigationDelegate(NavigationDelegate(
        onPageStarted: (_) {
          if (mounted) setState(() => _isLoading = true);
        },
        onPageFinished: (url) {
          if (mounted) setState(() => _isLoading = false);
          debugPrint("Page loaded: $url");
        },
        onWebResourceError: (err) =>
            debugPrint("WebView error: ${err.description}"),
      ))
      // Listen for channel switch messages from Nightstation JS
      ..addJavaScriptChannel('NightstationBridge',
          onMessageReceived: (message) {
        _handleBridgeMessage(message.message);
      });

    // Android-specific: enable YouTube embeds
    final platform = _controller.platform;
    if (platform is AndroidWebViewController) {
      platform.setMediaPlaybackRequiresUserGesture(false);
      AndroidWebViewCookieManager(
        const PlatformWebViewCookieManagerCreationParams(),
      ).setAcceptThirdPartyCookies(platform, true);
    }

    _controller.loadRequest(Uri.parse(_nightstationUrl));
  }

  /// Handle messages from the Nightstation JS bridge
  void _handleBridgeMessage(String rawMessage) {
    try {
      final data = jsonDecode(rawMessage);
      final action = data['action'] as String?;

      if (action == 'navigate') {
        final url = data['url'] as String;
        final channel = data['channel'] as String?;
        debugPrint("Bridge: navigate to $url (channel: $channel)");

        // Find the matching channel index
        final idx = _channels.indexWhere((c) => c.key == channel);
        setState(() {
          _channelIndex = idx >= 0 ? idx : _channelIndex;
          _currentUrl = url;
        });
        _controller.loadRequest(Uri.parse(url));
      }
    } catch (e) {
      debugPrint("Bridge message parse error: $e");
    }
  }

  /// Switch to a channel by index — works from ANY screen
  void _switchToChannel(int newIndex) {
    if (newIndex == _channelIndex) return;

    final ch = _channels[newIndex];
    debugPrint("Switching to channel ${ch.num}: ${ch.name}");

    final url = ch.url ?? _nightstationUrl;
    setState(() {
      _channelIndex = newIndex;
      _currentUrl = url;
    });
    _controller.loadRequest(Uri.parse(url));
  }

  /// Channel up (wraps around)
  void _channelUp() {
    _switchToChannel((_channelIndex + 1) % _channels.length);
  }

  /// Channel down (wraps around)
  void _channelDown() {
    _switchToChannel(
        (_channelIndex - 1 + _channels.length) % _channels.length);
  }

  /// Navigate back to Nightstation
  void _returnToNightstation() {
    _switchToChannel(0);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.loadRequest(Uri.parse('about:blank'));
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    debugPrint("Lifecycle: $state");

    if (state == AppLifecycleState.inactive && !_isBackgrounded) {
      debugPrint(">>> about:blank to kill audio");
      _controller.loadRequest(Uri.parse('about:blank'));
      _isBackgrounded = true;
    } else if (state == AppLifecycleState.resumed && _isBackgrounded) {
      debugPrint(">>> Reloading: $_currentUrl");
      _isBackgrounded = false;
      _controller.loadRequest(Uri.parse(_currentUrl));
    }
  }

  /// Forward a key event to the web page via JavaScript
  void _sendKeyToWeb(String key, {int keyCode = 0}) {
    _controller.runJavaScript(
        "document.dispatchEvent(new KeyboardEvent('keydown',"
        "{key:'$key',code:'$key',keyCode:$keyCode,which:$keyCode,bubbles:true}));");
  }

  /// Handle Fire TV D-pad keys
  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    final key = event.logicalKey;

    // ▲ UP — ALWAYS switch to next Nightstation channel
    if (key == LogicalKeyboardKey.arrowUp) {
      _channelUp();
      return KeyEventResult.handled;
    }
    // ▼ DOWN — ALWAYS switch to previous Nightstation channel
    if (key == LogicalKeyboardKey.arrowDown) {
      _channelDown();
      return KeyEventResult.handled;
    }

    // ◄► LEFT/RIGHT — pass through to current site's internal controls
    if (key == LogicalKeyboardKey.arrowLeft) {
      _sendKeyToWeb('ArrowLeft', keyCode: 37);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight) {
      _sendKeyToWeb('ArrowRight', keyCode: 39);
      return KeyEventResult.handled;
    }

    // CENTER SELECT / ENTER
    if (key == LogicalKeyboardKey.select ||
        key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      if (_onExternalChannel) {
        // On retro sites: spacebar toggles power
        _sendKeyToWeb(' ', keyCode: 32);
      } else {
        // On Nightstation: open EPG guide
        _sendKeyToWeb('Enter', keyCode: 13);
      }
      return KeyEventResult.handled;
    }

    // Play/Pause → power toggle on retro, guide on NS
    if (key == LogicalKeyboardKey.mediaPlayPause) {
      if (_onExternalChannel) {
        _sendKeyToWeb(' ', keyCode: 32);
      } else {
        _sendKeyToWeb('g', keyCode: 71);
      }
      return KeyEventResult.handled;
    }

    // Menu → guide
    if (key == LogicalKeyboardKey.contextMenu) {
      _sendKeyToWeb('g', keyCode: 71);
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final ch = _channels[_channelIndex];

    return Focus(
      autofocus: true,
      onKeyEvent: _handleKey,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, result) {
            if (!didPop) {
              if (_onExternalChannel) {
                // Back from external channel → return to Nightstation
                _returnToNightstation();
              } else {
                // Back in Nightstation → close EPG guide
                _sendKeyToWeb('Escape', keyCode: 27);
              }
            }
          },
          child: Stack(
            children: [
              // WebView — full screen
              Positioned.fill(
                child: WebViewWidget(controller: _controller),
              ),

              // Loading screen
              if (_isLoading)
                Positioned.fill(
                  child: Container(
                    color: Colors.black,
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            "NIGHTSTATION",
                            style: TextStyle(
                              color: Color(0xFF2DB8A0),
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 4,
                              fontFamily: 'monospace',
                              shadows: [
                                Shadow(
                                    color: Color(0xFF2DB8A0), blurRadius: 12),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _onExternalChannel
                                ? "Switching to ${ch.name}..."
                                : "Tuning in...",
                            style: const TextStyle(
                              color: Colors.white38,
                              fontSize: 14,
                              fontFamily: 'monospace',
                            ),
                          ),
                          const SizedBox(height: 30),
                          const CircularProgressIndicator(
                            color: Color(0xFF2DB8A0),
                            strokeWidth: 3,
                          ),
                        ],
                      ),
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
