import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    const lightPurpleSeed = Color(0xFFD0BCFF);

    return MaterialApp(
      title: 'Link Cleaner',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: lightPurpleSeed,
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: const Color(0xFF141218),
      ),
      home: const CleanSharePage(),
    );
  }
}

class CleanSharePage extends StatefulWidget {
  const CleanSharePage({super.key});

  @override
  State<CleanSharePage> createState() => _CleanSharePageState();
}

class _CleanSharePageState extends State<CleanSharePage> {
  final TextEditingController _urlController = TextEditingController();
  String _statusMessage = "";
  String _cleanedUrl = "";
  bool _isLoading = false;

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data != null && data.text != null && data.text!.isNotEmpty) {
      setState(() {
        _urlController.text = data.text!;
      });
    }
  }

  Future<void> _resolveAndCleanUrl(String rawInput) async {
    FocusScope.of(context).unfocus();

    final sanitizedInput = rawInput.trim();
    final urlRegExp = RegExp(
      r'https?:\/\/(www\.)?[-a-zA-Z0-9@:%._\+~#=]{1,256}\.[a-zA-Z0-9()]{1,6}\b([-a-zA-Z0-9()@:%_\+.~#?&//=]*)',
    );
    final match = urlRegExp.stringMatch(sanitizedInput);

    if (match == null) {
      setState(() {
        _isLoading = false;
        _statusMessage = "No valid URL found in the text field.";
        _cleanedUrl = "";
      });
      return;
    }

    String extractedUrl = match;

    setState(() {
      _isLoading = true;
      _statusMessage = "Resolving link redirects...";
      _cleanedUrl = "";
    });

    String finalUrlToClean = extractedUrl;

    try {
      var client = http.Client();
      String currentUrl = extractedUrl;
      
      for (int i = 0; i < 5; i++) {
        var request = http.Request('GET', Uri.parse(currentUrl))
          ..followRedirects = false;

        request.headers.addAll({
          'User-Agent': 'curl/8.5.0',
          'Accept': '*/*',
          'Accept-Encoding': 'gzip, deflate, br',
          'Connection': 'keep-alive',
        });

        var streamedResponse = await client
            .send(request)
            .timeout(const Duration(seconds: 10));

        if ([301, 302, 303, 307, 308].contains(streamedResponse.statusCode)) {
          String? redirectLocation = streamedResponse.headers['location'];
          await streamedResponse.stream.drain();

          if (redirectLocation != null) {
            currentUrl = Uri.parse(currentUrl).resolve(redirectLocation).toString();
            continue;
          }
        }

        await streamedResponse.stream.drain();
        break;
      }

      finalUrlToClean = currentUrl;
      client.close();
    } catch (e) {
      debugPrint("Resolution failed, fallback to original: $e");
      finalUrlToClean = extractedUrl;
    }

    _cleanAndCopy(finalUrlToClean);
  }

  void _cleanAndCopy(String targetUrl) {
    try {
      Uri uri = Uri.parse(targetUrl);
      String host = uri.host.toLowerCase();

      Map<String, String> preservedParameters = {};

      if (host.contains('youtube.com') || host.contains('youtu.be')) {
        if (uri.queryParameters.containsKey('v')) {
          preservedParameters['v'] = uri.queryParameters['v']!;
        }
        if (uri.queryParameters.containsKey('t')) {
          preservedParameters['t'] = uri.queryParameters['t']!;
        }
      }

      Uri cleanedUri = uri.replace(
        queryParameters:
            preservedParameters.isEmpty ? {} : preservedParameters,
      );

      String finalCleanUrl;
      if (preservedParameters.isEmpty) {
        finalCleanUrl = '${uri.scheme}://${uri.authority}${uri.path}';
      } else {
        finalCleanUrl = cleanedUri.toString();
      }

      Clipboard.setData(ClipboardData(text: finalCleanUrl));

      setState(() {
        _isLoading = false;
        _cleanedUrl = finalCleanUrl;
        _statusMessage = "Tracker removed link copied to clipboard.";
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _statusMessage = "Failed to parse URL: $targetUrl";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Link Cleaner'),
        centerTitle: true,
        backgroundColor: Colors.transparent,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // URL Input
            TextField(
              controller: _urlController,
              keyboardType: TextInputType.url,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: 'Paste raw or short URL',
                hintText: 'e.g. https://youtu.be/...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                prefixIcon: Icon(Icons.link, color: theme.colorScheme.primary),
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_urlController.text.isNotEmpty)
                      IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          setState(() {
                            _urlController.clear();
                            _cleanedUrl = "";
                            _statusMessage = "";
                          });
                        },
                      ),
                    IconButton(
                      icon: Icon(Icons.content_paste, color: theme.colorScheme.primary),
                      tooltip: 'Paste from Clipboard',
                      onPressed: _pasteFromClipboard,
                    ),
                  ],
                ),
              ),
              onChanged: (text) => setState(() {}),
            ),
            const SizedBox(height: 16),

            // Process Button
            FilledButton.icon(
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: _isLoading || _urlController.text.trim().isEmpty
                  ? null
                  : () => _resolveAndCleanUrl(_urlController.text),
              icon: const Icon(Icons.cleaning_services),
              label: const Text(
                'Clean & Copy Link',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 24),

            // Loading Indicator
            if (_isLoading) ...[
              const Center(child: CircularProgressIndicator()),
              const SizedBox(height: 12),
            ],

            // Status Message
            if (_statusMessage.isNotEmpty)
              Text(
                _statusMessage,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: _cleanedUrl.isNotEmpty
                      ? Colors.purpleAccent[100]
                      : theme.colorScheme.error,
                ),
                textAlign: TextAlign.center,
              ),

            const SizedBox(height: 20),

            // Cleaned Result Card
            if (_cleanedUrl.isNotEmpty) ...[
              Card(
                elevation: 0,
                color: theme.colorScheme.surfaceContainerHigh,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    children: [
                      SelectableText(
                        _cleanedUrl,
                        style: TextStyle(
                          color: theme.colorScheme.primary,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: _cleanedUrl));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Copied to clipboard!'),
                              duration: Duration(seconds: 2),
                            ),
                          );
                        },
                        icon: const Icon(Icons.copy, size: 18),
                        label: const Text('Copy Again'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}