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

  // Cờ kiểm soát để không tự động ghi đè nếu user đã sửa
  bool _userEditedMeaning = false;
  bool _userEditedPronunciation = false;

  // Cờ để biết code đang tự điền, tránh trigger listener
  bool _isAutoFillingMeaning = false;
  bool _isAutoFillingPronunciation = false;
  bool _isProgrammaticWordUpdate = false;

  int _lookupSeq = 0;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();

    wordController.addListener(() {
      if (_isProgrammaticWordUpdate) return;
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
    final vn = await context.read<TopicViewModel>().fetchTranslation(word);

    if (!mounted || requestId != _lookupSeq) return;

    if (vn != null && vn.isNotEmpty) {
      if (!_userEditedMeaning) {
        _isAutoFillingMeaning = true;
        meaningController.text = vn;
        _isAutoFillingMeaning = false;
      }
    } else {
      _showMsg("Không tìm thấy bản dịch cho '$word'");
    }
  }

  Future<void> _fillPronunciation(String word, int requestId) async {
    if (!mounted) return;
    final p = await context.read<TopicViewModel>().fetchPronunciation(word);

    if (!mounted || requestId != _lookupSeq) return;

    if (p != null && p.isNotEmpty) {
      if (!_userEditedPronunciation) {
        _isAutoFillingPronunciation = true;
        pronunciationController.text = p;
        _isAutoFillingPronunciation = false;
      }
    } else {
      _showMsg("Không tìm thấy phiên âm cho '$word'");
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

    // Reuse parent TopicViewModel passed via ChangeNotifierProvider.value
    return Consumer<TopicViewModel>(
      builder: (context, viewModel, _) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          backgroundColor: theme.cardColor,
          title: Text(Strings.addVocabulary),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                WordSuggestField(
                  controller: wordController,
                  hintText: Strings.vocabulary,
                  onSelected: _onSelectedSuggestion,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: pronunciationController,
                  maxLength: TopicViewModel.maxPronunciationLength,
                  decoration: InputDecoration(labelText: Strings.pronunciation),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: meaningController,
                  maxLength: TopicViewModel.maxMeaningLength,
                  maxLines: 4,
                  decoration: InputDecoration(labelText: Strings.meaning),
                ),
              ],
            ),
          ),
          actions: [
            OutlinedButton(
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.primary,
                side: BorderSide(
                  color: Theme.of(context).colorScheme.primary,
                  width: 1.5,
                ),
              ),
              onPressed: () => Navigator.pop(context, true),
              child: Text(Strings.done),
            ),
            ElevatedButton(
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
                  );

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

                  if (context.mounted) {
                    _showMsg(Strings.addVocabularySuccess);
                  }
                } catch (_) {
                  _showMsg(Strings.pleaseEnterFullInformation);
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
