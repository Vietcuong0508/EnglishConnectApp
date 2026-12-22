import 'dart:async';
import 'package:english_connect/core/services/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

typedef OnSelectedWord = void Function(String word);

class WordSuggestField extends StatefulWidget {
  final TextEditingController controller;
  final String hintText;
  final OnSelectedWord? onSelected;
  final int maxSuggestions;
  final double itemHeight;
  final BoxDecoration? suggestionBoxDecoration;

  const WordSuggestField({
    super.key,
    required this.controller,
    this.hintText = 'Nhập từ...',
    this.onSelected,
    this.maxSuggestions = 6,
    this.itemHeight = 44.0,
    this.suggestionBoxDecoration,
  });

  @override
  State<WordSuggestField> createState() => _WordSuggestFieldState();
}

class _WordSuggestFieldState extends State<WordSuggestField> {
  static const int _maxCacheEntries = 50;

  final FocusNode _focusNode = FocusNode();
  final FocusNode _keyboardFocusNode = FocusNode(skipTraversal: true);

  Timer? _debounce;
  List<String> _suggestions = [];
  bool _showSuggestions = false;
  bool _loading = false;
  int _selectedIndex = -1;
  int _requestSeq = 0;

  // Bounded in-memory cache
  final Map<String, List<String>> _cache = {};

  @override
  void dispose() {
    _debounce?.cancel();
    _focusNode.dispose();
    _keyboardFocusNode.dispose();
    super.dispose();
  }

  void _putCache(String key, List<String> values) {
    if (_cache.length >= _maxCacheEntries && !_cache.containsKey(key)) {
      _cache.remove(_cache.keys.first);
    }
    _cache[key] = values;
  }

  void _onTextChanged(String v) {
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 280),
      () => _fetchSuggestions(v),
    );
  }

  Future<void> _fetchSuggestions(String q) async {
    final trimmed = q.trim();
    if (trimmed.isEmpty) {
      _requestSeq++;
      _clearSuggestions();
      return;
    }

    final cacheKey = trimmed.toLowerCase();
    if (_cache.containsKey(cacheKey)) {
      if (mounted) {
        setState(() {
          _suggestions = _cache[cacheKey]!;
          _showSuggestions = _suggestions.isNotEmpty;
          _loading = false;
          _selectedIndex = -1;
        });
      }
      return;
    }

    final requestId = ++_requestSeq;
    if (mounted) setState(() => _loading = true);

    try {
      final filteredList = await DatamuseService.suggestByPrefix(
        trimmed,
        max: widget.maxSuggestions,
      );

      if (!mounted || requestId != _requestSeq) return;

      _putCache(cacheKey, filteredList);

      setState(() {
        _suggestions = filteredList;
        _showSuggestions = filteredList.isNotEmpty;
        _loading = false;
        _selectedIndex = -1;
      });
    } catch (_) {
      if (!mounted || requestId != _requestSeq) return;
      _clearSuggestions();
    }
  }

  void _clearSuggestions() {
    if (mounted) {
      setState(() {
        _suggestions = [];
        _showSuggestions = false;
        _loading = false;
        _selectedIndex = -1;
      });
    }
  }

  void _hideSuggestions() {
    if (mounted && _showSuggestions) {
      setState(() {
        _showSuggestions = false;
        _selectedIndex = -1;
      });
    }
  }

  // Highlight matched substring (case-insensitive)
  Widget _highlightText(
    String text,
    String query,
    TextStyle baseStyle,
    TextStyle highlightStyle,
  ) {
    if (query.isEmpty) return Text(text, style: baseStyle);
    final q = query.toLowerCase();
    final t = text.toLowerCase();
    final spans = <TextSpan>[];
    int start = 0;
    int index;
    while ((index = t.indexOf(q, start)) != -1) {
      if (index > start) {
        spans.add(
          TextSpan(text: text.substring(start, index), style: baseStyle),
        );
      }
      spans.add(
        TextSpan(
          text: text.substring(index, index + q.length),
          style: highlightStyle,
        ),
      );
      start = index + q.length;
    }
    if (start < text.length) {
      spans.add(TextSpan(text: text.substring(start), style: baseStyle));
    }
    return RichText(text: TextSpan(children: spans));
  }

  void _selectSuggestion(int index) {
    if (index < 0 || index >= _suggestions.length) return;
    final selected = _suggestions[index];
    _debounce?.cancel();
    _requestSeq++;
    _clearSuggestions();
    widget.onSelected?.call(selected);
    if (widget.controller.text != selected) {
      widget.controller.text = selected;
      widget.controller.selection = TextSelection.fromPosition(
        TextPosition(offset: selected.length),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final boxDecoration =
        widget.suggestionBoxDecoration ??
        BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.10),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
          border: Border.all(
            color: theme.dividerColor.withValues(alpha: 0.5),
            width: 0.8,
          ),
        );

    // Inline suggestion box inside TapRegion avoids mobile browser blur-before-tap
    // issues caused by floating OverlayEntry widgets losing TextField focus on touchstart.
    return TapRegion(
      onTapOutside: (_) => _hideSuggestions(),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KeyboardListener(
            focusNode: _keyboardFocusNode,
            onKeyEvent: (event) {
              if (!_showSuggestions || _suggestions.isEmpty) return;
              if (event is KeyDownEvent) {
                if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
                  setState(() {
                    _selectedIndex = (_selectedIndex + 1) % _suggestions.length;
                  });
                } else if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
                  setState(() {
                    _selectedIndex =
                        _selectedIndex - 1 < 0
                            ? _suggestions.length - 1
                            : _selectedIndex - 1;
                  });
                } else if (event.logicalKey == LogicalKeyboardKey.enter) {
                  if (_selectedIndex >= 0 &&
                      _selectedIndex < _suggestions.length) {
                    _selectSuggestion(_selectedIndex);
                  }
                }
              }
            },
            child: TextField(
              controller: widget.controller,
              focusNode: _focusNode,
              maxLength: 30,
              decoration: InputDecoration(
                hintText: widget.hintText,
                counterText: '',
                filled: true,
                fillColor:
                    theme.inputDecorationTheme.fillColor ?? theme.canvasColor,
                suffix:
                    _loading
                        ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                        : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 14,
                ),
              ),
              textInputAction: TextInputAction.done,
              onChanged: _onTextChanged,
              onTap: () {
                if (_suggestions.isNotEmpty && !_showSuggestions) {
                  setState(() => _showSuggestions = true);
                }
              },
              onSubmitted: (value) {
                _hideSuggestions();
                final v = value.trim();
                if (v.isNotEmpty) widget.onSelected?.call(v);
              },
            ),
          ),
          if (_showSuggestions && _suggestions.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(top: 6),
              constraints: const BoxConstraints(maxHeight: 190),
              decoration: boxDecoration,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  shrinkWrap: true,
                  itemCount: _suggestions.length,
                  separatorBuilder:
                      (_, __) => Divider(
                        height: 1,
                        color: theme.dividerColor.withValues(alpha: 0.15),
                      ),
                  itemBuilder: (context, index) {
                    final s = _suggestions[index];
                    final isSelected = index == _selectedIndex;
                    return Material(
                      color:
                          isSelected
                              ? theme.colorScheme.primary.withValues(
                                alpha: 0.10,
                              )
                              : Colors.transparent,
                      child: InkWell(
                        onTap: () => _selectSuggestion(index),
                        child: Container(
                          height: widget.itemHeight,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          alignment: Alignment.centerLeft,
                          child: Row(
                            children: [
                              Expanded(
                                child: _highlightText(
                                  s,
                                  widget.controller.text.trim(),
                                  theme.textTheme.bodyLarge ??
                                      const TextStyle(fontSize: 15),
                                  (theme.textTheme.bodyLarge ??
                                          const TextStyle(fontSize: 15))
                                      .copyWith(
                                        fontWeight: FontWeight.w700,
                                        color: theme.colorScheme.primary,
                                      ),
                                ),
                              ),
                              Icon(
                                Icons.north_west_rounded,
                                size: 16,
                                color: theme.colorScheme.primary.withValues(
                                  alpha: 0.55,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}
