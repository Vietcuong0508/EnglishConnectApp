import 'dart:async';

import 'package:english_connect/core/core.dart';
import 'package:english_connect/models/model.dart';
import 'package:english_connect/ui/ui.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class AddWordPopup extends StatefulWidget {
  final TopicModel topic;

  const AddWordPopup({super.key, required this.topic});

  @override
  State<AddWordPopup> createState() => _AddWordPopupState();
}

class _AddWordPopupState extends State<AddWordPopup> {
  final wordController = TextEditingController();
  final pronunciationController = TextEditingController();
  final meaningController = TextEditingController();

  bool _userEditedMeaning = false;
  bool _userEditedPronunciation = false;

  bool _isAutoFillingMeaning = false;
  bool _isAutoFillingPronunciation = false;
  bool _isProgrammaticWordUpdate = false;

  bool _loadingMeaning = false;
  bool _loadingPronunciation = false;
  WordDifficulty _selectedDifficulty = WordDifficulty.medium;

  int _lookupSeq = 0;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();

    wordController.addListener(() {
      if (_isProgrammaticWordUpdate) return;
      _userEditedMeaning = false;
      _userEditedPronunciation = false;
      _onWordChangedDebounced(wordController.text);
    });

    meaningController.addListener(() {
      if (!_isAutoFillingMeaning) {
        _userEditedMeaning = true;
      }
    });

    pronunciationController.addListener(() {
      if (!_isAutoFillingPronunciation) {
        _userEditedPronunciation = true;
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    wordController.dispose();
    pronunciationController.dispose();
    meaningController.dispose();
    super.dispose();
  }

  void _onWordChangedDebounced(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () {
      final text = value.trim();
      if (text.isEmpty) return;
      _lookupWordMetadata(text);
    });
  }

  void _showMsg(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _lookupWordMetadata(String word) async {
    final requestId = ++_lookupSeq;
    final tasks = <Future<void>>[];

    if (!_userEditedMeaning) {
      tasks.add(_fillShortMeaning(word, requestId));
    }
    if (!_userEditedPronunciation) {
      tasks.add(_fillPronunciation(word, requestId));
    }

    if (tasks.isNotEmpty) {
      await Future.wait(tasks);
    }
  }

  Future<void> _fillShortMeaning(String word, int requestId) async {
    if (!mounted) return;
    setState(() => _loadingMeaning = true);
    final vn = await context.read<TopicViewModel>().fetchTranslation(word);

    if (!mounted || requestId != _lookupSeq) return;
    setState(() => _loadingMeaning = false);

    if (vn != null && vn.isNotEmpty) {
      if (!_userEditedMeaning) {
        _isAutoFillingMeaning = true;
        meaningController.text = vn;
        _isAutoFillingMeaning = false;
      }
    }
  }

  Future<void> _fillPronunciation(String word, int requestId) async {
    if (!mounted) return;
    setState(() => _loadingPronunciation = true);
    final p = await context.read<TopicViewModel>().fetchPronunciation(word);

    if (!mounted || requestId != _lookupSeq) return;
    setState(() => _loadingPronunciation = false);

    if (p != null && p.isNotEmpty) {
      if (!_userEditedPronunciation) {
        _isAutoFillingPronunciation = true;
        pronunciationController.text = p;
        _isAutoFillingPronunciation = false;
      }
    }
  }

  Future<void> _onSelectedSuggestion(String selected) async {
    _debounce?.cancel();
    _isProgrammaticWordUpdate = true;
    wordController.text = selected;
    wordController.selection = TextSelection.fromPosition(
      TextPosition(offset: selected.length),
    );
    _isProgrammaticWordUpdate = false;

    _userEditedMeaning = false;
    _userEditedPronunciation = false;

    await _lookupWordMetadata(selected);
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeManager>().currentTheme;

    return Consumer<TopicViewModel>(
      builder: (context, viewModel, _) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          backgroundColor: theme.cardColor,
          title: Text(Strings.addVocabulary),
          content: SizedBox(
            width: 320,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  WordSuggestField(
                    controller: wordController,
                    hintText: Strings.vocabulary,
                    onSelected: _onSelectedSuggestion,
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<WordDifficulty>(
                    segments: const [
                      ButtonSegment(
                        value: WordDifficulty.easy,
                        label: Text('A1-A2', style: TextStyle(fontSize: 12)),
                      ),
                      ButtonSegment(
                        value: WordDifficulty.medium,
                        label: Text('B1-B2', style: TextStyle(fontSize: 12)),
                      ),
                      ButtonSegment(
                        value: WordDifficulty.hard,
                        label: Text('C1', style: TextStyle(fontSize: 12)),
                      ),
                    ],
                    selected: {_selectedDifficulty},
                    onSelectionChanged: (sel) {
                      setState(() => _selectedDifficulty = sel.first);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: pronunciationController,
                    maxLength: TopicViewModel.maxPronunciationLength,
                    decoration: InputDecoration(
                      labelText: Strings.pronunciation,
                      suffixIcon:
                          _loadingPronunciation
                              ? const Padding(
                                padding: EdgeInsets.all(12),
                                child: SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              )
                              : null,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: meaningController,
                    maxLength: TopicViewModel.maxMeaningLength,
                    maxLines: 4,
                    decoration: InputDecoration(
                      labelText: Strings.meaning,
                      suffixIcon:
                          _loadingMeaning
                              ? const Padding(
                                padding: EdgeInsets.all(12),
                                child: SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              )
                              : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            OutlinedButton(
              style: TextButton.styleFrom(
                foregroundColor: theme.textColor,
                side: BorderSide(
                  color: theme.iconColor,
                  width: 1.5,
                ),
              ),
              onPressed: () => Navigator.pop(context, true),
              child: Text(Strings.done),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.iconColor,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                final word = wordController.text.trim();
                final pronunciation = pronunciationController.text.trim();
                final meaning = meaningController.text.trim();

                if (word.isEmpty || meaning.isEmpty) {
                  _showMsg(Strings.pleaseEnterFullInformation);
                  return;
                }

                try {
                  await viewModel.addWordToTopic(
                    topicId: widget.topic.id,
                    word: word,
                    pronunciation: pronunciation,
                    meaning: meaning,
                    difficulty: _selectedDifficulty,
                  );
                  if (!mounted) return;

                  _debounce?.cancel();
                  _isProgrammaticWordUpdate = true;
                  wordController.clear();
                  _isProgrammaticWordUpdate = false;

                  _isAutoFillingPronunciation = true;
                  pronunciationController.clear();
                  _isAutoFillingPronunciation = false;

                  _isAutoFillingMeaning = true;
                  meaningController.clear();
                  _isAutoFillingMeaning = false;

                  _userEditedMeaning = false;
                  _userEditedPronunciation = false;

                  _showMsg(Strings.addVocabularySuccess);
                } catch (_) {
                  if (mounted) {
                    _showMsg(Strings.pleaseEnterFullInformation);
                  }
                }
              },
              child: Text(
                Strings.add,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
