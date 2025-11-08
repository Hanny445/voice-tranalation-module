import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

void main() => runApp(const AgriSmartApp());

class AgriSmartApp extends StatelessWidget {
  const AgriSmartApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "AgriSmart Voice Assistant",
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.green),
      home: const VoiceAssistant(),
    );
  }
}

class VoiceAssistant extends StatefulWidget {
  const VoiceAssistant({super.key});

  @override
  State<VoiceAssistant> createState() => _VoiceAssistantState();
}

class _VoiceAssistantState extends State<VoiceAssistant> {
  final stt.SpeechToText _speech = stt.SpeechToText();
  final FlutterTts _tts = FlutterTts();

  bool _isListening = false;
  String _spokenText = "";
  String _translatedText = "";

  Future<void> _init() async {
    await _tts.setLanguage("en-IN");
    await _tts.setSpeechRate(0.9);
    await _tts.setPitch(1.0);
    await _speech.initialize();
  }

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _startListening() async {
    bool available = await _speech.initialize();
    if (available) {
      setState(() => _isListening = true);
      _speech.listen(
        localeId: "ml_IN",
        onResult: (result) {
          setState(() => _spokenText = result.recognizedWords);
        },
      );
    }
  }

  Future<void> _stopListening() async {
    await _speech.stop();
    setState(() => _isListening = false);
  }

  Future<void> _translate() async {
    if (_spokenText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please say something first")),
      );
      return;
    }

    final response = await http.post(
      Uri.parse("https://translate.argosopentech.com/translate"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "q": _spokenText,
        "source": "ml",
        "target": "en",
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      setState(() => _translatedText = data["translatedText"]);
      await _tts.speak(_translatedText);
    } else {
      setState(() => _translatedText = "Translation failed");
    }
  }

  Future<void> _greet() async {
    await _tts.speak("Hello Farmer! How can I assist you?");
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("AgriSmart Voice Assistant")),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              "🎙️ Spoken (Malayalam): ${_spokenText.isEmpty ? "Say something..." : _spokenText}",
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 30),
            if (_translatedText.isNotEmpty)
              Text(
                "🌐 English: $_translatedText",
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 18, color: Colors.blueAccent),
              ),
            const SizedBox(height: 40),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                FloatingActionButton(
                  backgroundColor: Colors.red,
                  onPressed: _isListening ? _stopListening : _startListening,
                  child: Icon(
                    _isListening ? Icons.mic : Icons.mic_none,
                    color: Colors.white,
                  ),
                ),
                FloatingActionButton(
                  backgroundColor: Colors.green,
                  onPressed: _translate,
                  child: const Icon(Icons.translate, color: Colors.white),
                ),
                FloatingActionButton(
                  backgroundColor: Colors.orange,
                  onPressed: _greet,
                  child:
                      const Icon(Icons.volume_up, color: Colors.white),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}