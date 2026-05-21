import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:audioplayers/audioplayers.dart';

void main() {
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Dictionary App',
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home: const DictionaryHome(),
    );
  }
}

class DictionaryHome extends StatefulWidget {
  const DictionaryHome({super.key});

  @override
  _DictionaryHomeState createState() => _DictionaryHomeState();
}

class _DictionaryHomeState extends State<DictionaryHome> {
  String _word = '';
  String _definition = '';
  String _audioUrl = '';
  bool _isLoading = false;
  final AudioPlayer _audioPlayer = AudioPlayer();
  final TextEditingController _controller = TextEditingController();

  Future<void> _getRandomWord() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Get random word
      final randomWordResponse = await http.get(Uri.parse('https://random-word-api.herokuapp.com/word'));
      if (randomWordResponse.statusCode == 200) {
        final randomWords = json.decode(randomWordResponse.body) as List;
        final word = randomWords[0] as String;

        // Get definition
        final definitionResponse = await http.get(Uri.parse('https://api.dictionaryapi.dev/api/v2/entries/en/$word'));
        if (definitionResponse.statusCode == 200) {
          final definitions = json.decode(definitionResponse.body) as List;
          if (definitions.isNotEmpty) {
            final entry = definitions[0];
            final wordText = entry['word'] as String;
            final meanings = entry['meanings'] as List;
            String def = '';
            if (meanings.isNotEmpty) {
              final definitionsList = meanings[0]['definitions'] as List;
              if (definitionsList.isNotEmpty) {
                def = definitionsList[0]['definition'] as String;
              }
            }

            String audio = '';
            final phonetics = entry['phonetics'] as List?;
            if (phonetics != null && phonetics.isNotEmpty) {
              for (var phonetic in phonetics) {
                if (phonetic['audio'] != null && phonetic['audio'].isNotEmpty) {
                  audio = 'https:${phonetic['audio']}';
                  break;
                }
              }
            }

            setState(() {
              _word = wordText;
              _definition = def;
              _audioUrl = audio;
            });
          }
        }
      }
    } catch (e) {
      // Handle error
      setState(() {
        _word = 'Error';
        _definition = 'Failed to load word';
        _audioUrl = '';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _searchWord(String word) async {
    setState(() {
      _isLoading = true;
    });

    try {
      final definitionResponse = await http.get(Uri.parse('https://api.dictionaryapi.dev/api/v2/entries/en/$word'));
      if (definitionResponse.statusCode == 200) {
        final definitions = json.decode(definitionResponse.body) as List;
        if (definitions.isNotEmpty) {
          final entry = definitions[0];
          final wordText = entry['word'] as String;
          final meanings = entry['meanings'] as List;
          String def = '';
          if (meanings.isNotEmpty) {
            final definitionsList = meanings[0]['definitions'] as List;
            if (definitionsList.isNotEmpty) {
              def = definitionsList[0]['definition'] as String;
            }
          }

          String audio = '';
          final phonetics = entry['phonetics'] as List?;
          if (phonetics != null && phonetics.isNotEmpty) {
            for (var phonetic in phonetics) {
              if (phonetic['audio'] != null && phonetic['audio'].isNotEmpty) {
                audio = 'https:${phonetic['audio']}';
                break;
              }
            }
          }

          setState(() {
            _word = wordText;
            _definition = def;
            _audioUrl = audio;
          });
        } else {
          setState(() {
            _word = word;
            _definition = 'Word not found';
            _audioUrl = '';
          });
        }
      } else {
        setState(() {
          _word = word;
          _definition = 'Word not found';
          _audioUrl = '';
        });
      }
    } catch (e) {
      setState(() {
        _word = word;
        _definition = 'Error fetching definition';
        _audioUrl = '';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _playAudio() async {
    if (_audioUrl.isNotEmpty) {
      await _audioPlayer.play(UrlSource(_audioUrl));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dictionary App'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: TextField(
                  controller: _controller,
                  decoration: const InputDecoration(
                    labelText: 'Enter a word',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              ElevatedButton(
                onPressed: _isLoading ? null : () {
                  if (_controller.text.isNotEmpty) {
                    _searchWord(_controller.text.trim());
                  }
                },
                child: const Text('Search'),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _isLoading ? null : _getRandomWord,
                child: _isLoading ? const CircularProgressIndicator() : const Text('Get Random Word'),
              ),
              const SizedBox(height: 20),
              if (_word.isNotEmpty) ...[
                Text(
                  _word,
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                Text(
                  _definition,
                  style: const TextStyle(fontSize: 16),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                if (_audioUrl.isNotEmpty)
                  ElevatedButton(
                    onPressed: _playAudio,
                    child: const Text('Play Pronunciation'),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    _controller.dispose();
    super.dispose();
  }
}
