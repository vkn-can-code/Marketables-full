import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:webview_flutter/webview_flutter.dart';

class Msg91WebViewScreen extends StatefulWidget {
  final String phoneNumber;

  const Msg91WebViewScreen({Key? key, required this.phoneNumber}) : super(key: key);

  @override
  _Msg91WebViewScreenState createState() => _Msg91WebViewScreenState();
}

class _Msg91WebViewScreenState extends State<Msg91WebViewScreen> {
  late final WebViewController _controller;

  @override
  void initState() {
    super.initState();
    
    // Extract 10 digits and prepend 91 for MSG91 widget standard
    String rawDigits = widget.phoneNumber.replaceAll(RegExp(r'\D'), '');
    String tenDigit = rawDigits.length >= 10 ? rawDigits.substring(rawDigits.length - 10) : rawDigits;
    String identifier = "91$tenDigit";

    String htmlContent = '''
    <!DOCTYPE html>
    <html>
    <head>
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <script src="https://verify.msg91.com/otp-provider.js"></script>
    </head>
    <body style="margin:0; padding:0; background-color: #ffffff; display: flex; justify-content: center; align-items: center; height: 100vh;">
        <h3 style="font-family: sans-serif; color: #888;">Loading Security...</h3>
        <script>
            window.onload = function() {
                if (typeof initSendOTP === 'function') {
                    initSendOTP({
                        widgetId: "3667456d4f30353832393739",
                        tokenAuth: "555623Tbab0aJ7Bx86a6ca524P1",
                        identifier: "$identifier",
                        success: (data) => {
                            FlutterChannel.postMessage(JSON.stringify({type: 'success', token: data.message}));
                        },
                        failure: (error) => {
                            FlutterChannel.postMessage(JSON.stringify({type: 'error', error: error.message}));
                        }
                    });
                } else {
                    FlutterChannel.postMessage(JSON.stringify({type: 'error', error: 'Failed to load MSG91 script'}));
                }
            };
        </script>
    </body>
    </html>
    ''';

    _controller = WebViewController();
    
    if (!kIsWeb) {
      _controller
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..addJavaScriptChannel(
          'FlutterChannel',
          onMessageReceived: (JavaScriptMessage message) {
            try {
              final data = jsonDecode(message.message);
              if (data['type'] == 'success') {
                Navigator.of(context).pop(data['token']);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('OTP Error: ${data['error']}')),
                );
                Navigator.of(context).pop(null);
              }
            } catch (e) {
              Navigator.of(context).pop(null);
            }
          },
        );
    }

    _controller.loadHtmlString(htmlContent, baseUrl: 'https://themarketablestore.com');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Verify OTP'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 1,
      ),
      body: WebViewWidget(controller: _controller),
    );
  }
}
