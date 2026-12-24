import 'package:english_connect/core/core.dart';
import 'package:english_connect/models/model.dart';
import 'package:english_connect/ui/screens/topic/popup/topic_popup.dart';
import 'package:english_connect/ui/ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:provider/provider.dart';

class TopicScreen extends StatefulWidget {
  const TopicScreen({super.key});

  @override
  State<TopicScreen> createState() => _TopicScreenState();
}

class _TopicScreenState extends State<TopicScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FlutterTts _tts = FlutterTts();
  String _searchQuery = '';
  WordDifficulty? _selectedDifficulty;

  @override
  void dispose() {
    _searchController.dispose();
    _tts.stop().catchError((_) => null);
    super.dispose();
  }

  String _difficultyLabel(WordDifficulty? diff) {
    switch (diff) {
      case WordDifficulty.easy:
        return '🟢 ${Strings.difficultyEasy}';
      case WordDifficulty.medium:
        return '🟡 ${Strings.difficultyMedium}';
      case WordDifficulty.hard:
        return '🔴 ${Strings.difficultyHard}';
      case null:
        return Strings.difficultyAll;
    }
  }

  Future<void> _speakWord(String word) async {
    try {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(GameSettingsService.instance.speechRate);
      await _tts.speak(word);
    } catch (_) {}
  }

  void _openAddWordDialog(
    BuildContext context,
    TopicViewModel viewModel,
    TopicModel topic,
  ) {
    showDialog(
      context: context,
      builder:
          (_) => ChangeNotifierProvider.value(
            value: viewModel,
            child: AddWordPopup(topic: topic),
          ),
    );
  }

  void _openWordsSheet(
    BuildContext context,
    TopicViewModel viewModel,
    TopicModel topic,
    ThemeColors theme,
  ) {
    final isLocal = viewModel.isLocalTopic(topic.id);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: theme.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return ChangeNotifierProvider.value(
          value: viewModel,
          child: Consumer<TopicViewModel>(
            builder: (context, vm, _) {
              final stats = context.watch<PlayerStatsService>();
              final currentTopic =
                  isLocal
                      ? vm.localTopics.firstWhere(
                        (t) => t.id == topic.id,
                        orElse: () => topic,
                      )
                      : topic;
              final words = vm.getWordsForTopic(
                currentTopic,
                difficulty: _selectedDifficulty,
              );

              return DraggableScrollableSheet(
                expand: false,
                initialChildSize: 0.68,
                minChildSize: 0.4,
                maxChildSize: 0.92,
                builder: (_, scrollController) {
                  return Column(
                    children: [
                      const SizedBox(height: 10),
                      Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.black26,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 12, 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${currentTopic.name} (${words.length} ${Strings.wordsCount})',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: theme.textColor,
                                    ),
                                  ),
                                  Text(
                                    _selectedDifficulty != null
                                        ? '${Strings.wordList} • ${_selectedDifficulty!.cefrLabel}'
                                        : Strings.wordList,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: theme.textColor.withValues(
                                        alpha: 0.7,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (isLocal)
                              IconButton(
                                tooltip: Strings.addVocabulary,
                                icon: Icon(
                                  Icons.add_circle_rounded,
                                  color: theme.iconColor,
                                  size: 28,
                                ),
                                onPressed: () {
                                  _openAddWordDialog(
                                    context,
                                    vm,
                                    currentTopic,
                                  );
                                },
                              ),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: theme.buttonColor,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(Icons.play_arrow_rounded),
                              label: Text(Strings.play),
                              onPressed:
                                  words.isEmpty
                                      ? null
                                      : () {
                                        Navigator.pop(sheetContext);
                                        Navigator.pushNamed(
                                          this.context,
                                          '/game',
                                          arguments: {
                                            'topicName': currentTopic.name,
                                            'difficulty': _selectedDifficulty,
                                          },
                                        );
                                      },
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1),
                      Expanded(
                        child:
                            words.isEmpty
                                ? Center(
                                  child: Text(
                                    Strings.noWordsYet,
                                    style: TextStyle(
                                      color: theme.textColor.withValues(
                                        alpha: 0.7,
                                      ),
                                    ),
                                  ),
                                )
                                : ListView.separated(
                                  controller: scrollController,
                                  padding: const EdgeInsets.all(12),
                                  itemCount: words.length,
                                  separatorBuilder:
                                      (_, __) => const Divider(height: 1),
                                  itemBuilder: (_, idx) {
                                    final w = words[idx];
                                    final mastered = stats.isWordMastered(
                                      w.word,
                                    );
                                    return ListTile(
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4,
                                          ),
                                      leading: Stack(
                                        clipBehavior: Clip.none,
                                        children: [
                                          WordVisualCard(
                                            word: w.word,
                                            meaning: w.meaning,
                                            size: WordVisualSize.compact,
                                          ),
                                          if (mastered)
                                            Positioned(
                                              right: -4,
                                              bottom: -4,
                                              child: Container(
                                                decoration: const BoxDecoration(
                                                  color: Colors.white,
                                                  shape: BoxShape.circle,
                                                ),
                                                child: Icon(
                                                  Icons.check_circle_rounded,
                                                  size: 16,
                                                  color: Colors.green.shade600,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      title: Wrap(
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        spacing: 6,
                                        runSpacing: 4,
                                        children: [
                                          Text(
                                            w.word,
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              color: theme.textColor,
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 1.5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: w.difficulty.color
                                                  .withValues(alpha: 0.14),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              w.difficulty.cefrLabel,
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                                color: w.difficulty.color,
                                              ),
                                            ),
                                          ),
                                          if (w.pronunciation.isNotEmpty)
                                            Text(
                                              w.pronunciation,
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: theme.textColor
                                                    .withValues(alpha: 0.65),
                                              ),
                                            ),
                                        ],
                                      ),
                                      subtitle: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            w.meaning,
                                            style: TextStyle(
                                              color: theme.textColor.withValues(
                                                alpha: 0.9,
                                              ),
                                            ),
                                          ),
                                          if ((w.example ?? '').isNotEmpty)
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                top: 2,
                                              ),
                                              child: Text(
                                                '“${w.example!}”',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontStyle: FontStyle.italic,
                                                  color: theme.textColor
                                                      .withValues(alpha: 0.65),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      trailing: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          IconButton(
                                            tooltip: Strings.pronounce,
                                            icon: Icon(
                                              Icons.volume_up_rounded,
                                              color: theme.iconColor,
                                            ),
                                            onPressed: () => _speakWord(w.word),
                                          ),
                                          if (isLocal)
                                            IconButton(
                                              tooltip: Strings.delete,
                                              icon: Icon(
                                                Icons.delete_outline_rounded,
                                                color: Colors.red.shade400,
                                              ),
                                              onPressed: () {
                                                vm.deleteWordFromTopic(
                                                  topicId: currentTopic.id,
                                                  wordId: w.id,
                                                );
                                              },
                                            ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildTopicCard({
    required BuildContext context,
    required TopicViewModel viewModel,
    required TopicModel topic,
    required ThemeColors theme,
    required PlayerStatsService stats,
    required bool isLocal,
  }) {
    final words = viewModel.getWordsForTopic(
      topic,
      difficulty: _selectedDifficulty,
    );
    final masteredCount = stats.countMasteredIn(words.map((w) => w.word));
    final progress = words.isEmpty ? 0.0 : masteredCount / words.length;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: LiquidGlassSurface.decoration(
        context,
        theme,
        borderRadius: 18,
        tintColor: theme.buttonColor,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () {
            Navigator.pushNamed(
              context,
              '/game',
              arguments: {
                'topicName': topic.name,
                'difficulty': _selectedDifficulty,
              },
            );
          },
          onLongPress:
              isLocal
                  ? () => _openAddWordDialog(context, viewModel, topic)
                  : null,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        isLocal
                            ? Icons.folder_special_rounded
                            : Icons.topic_rounded,
                        color: theme.iconColor,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            topic.name,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: theme.textColor,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            topic.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: theme.textColor.withValues(alpha: 0.75),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: Strings.viewWords,
                      icon: Icon(
                        Icons.list_alt_rounded,
                        color: theme.textColor,
                      ),
                      onPressed:
                          () =>
                              _openWordsSheet(context, viewModel, topic, theme),
                    ),
                    if (isLocal)
                      IconButton(
                        tooltip: Strings.addVocabulary,
                        icon: Icon(
                          Icons.add_circle_outline_rounded,
                          color: theme.textColor,
                        ),
                        onPressed:
                            () => _openAddWordDialog(context, viewModel, topic),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          minHeight: 6,
                          value: progress,
                          backgroundColor: Colors.white.withValues(alpha: 0.4),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            theme.iconColor,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '$masteredCount/${words.length} ${Strings.masteredCount}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: theme.textColor.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeManager>().currentTheme;
    final stats = context.watch<PlayerStatsService>();

    return BaseView<TopicViewModel>(
      onViewModelReady: (viewModel) async {
        await viewModel.loadTopics();
      },
      builder: (context, viewModel, _) {
        if (viewModel.isLoading && viewModel.topics.isEmpty) {
          return ScreenLoadingView(
            emoji: '📚',
            title: Strings.topic,
            fullScreen: true,
          );
        }

        final query = _searchQuery.trim().toLowerCase();
        final filteredTopics =
            query.isEmpty
                ? viewModel.topics
                : viewModel.topics
                    .where(
                      (t) =>
                          t.name.toLowerCase().contains(query) ||
                          t.description.toLowerCase().contains(query),
                    )
                    .toList();

        return Stack(
          children: [
            Container(
              decoration: BoxDecoration(gradient: theme.backgroundGradient),
            ),
            Scaffold(
              backgroundColor: Colors.transparent,
              appBar: AppBar(
                backgroundColor: Colors.transparent,
                title: Text(Strings.topic),
              ),
              body: SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 680),
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
                          child: TextField(
                            controller: _searchController,
                            onChanged: (val) {
                              setState(() => _searchQuery = val);
                            },
                            decoration: InputDecoration(
                              hintText: Strings.searchTopic,
                              prefixIcon: const Icon(Icons.search_rounded),
                              suffixIcon:
                                  _searchQuery.isNotEmpty
                                      ? IconButton(
                                        tooltip: Strings.clear,
                                        icon: const Icon(Icons.close_rounded),
                                        onPressed: () {
                                          _searchController.clear();
                                          setState(() => _searchQuery = '');
                                        },
                                      )
                                      : null,
                              filled: true,
                              fillColor: theme.cardColor.withValues(alpha: 0.9),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide.none,
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                            ),
                          ),
                        ),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.fromLTRB(12, 2, 12, 8),
                          child: Row(
                            children: [
                              for (final diff in <WordDifficulty?>[
                                null,
                                WordDifficulty.easy,
                                WordDifficulty.medium,
                                WordDifficulty.hard,
                              ])
                                Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: ChoiceChip(
                                    label: Text(_difficultyLabel(diff)),
                                    selected: _selectedDifficulty == diff,
                                    onSelected: (_) {
                                      setState(
                                        () => _selectedDifficulty = diff,
                                      );
                                    },
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: ListView.builder(
                            padding: const EdgeInsets.only(bottom: 24),
                            itemCount: filteredTopics.length + 1,
                            itemBuilder: (context, index) {
                              if (index < filteredTopics.length) {
                                final topic = filteredTopics[index];
                                final isLocal = viewModel.isLocalTopic(
                                  topic.id,
                                );

                                final card = _buildTopicCard(
                                  context: context,
                                  viewModel: viewModel,
                                  topic: topic,
                                  theme: theme,
                                  stats: stats,
                                  isLocal: isLocal,
                                );

                                if (!isLocal) return card;

                                return Dismissible(
                                  key: Key(topic.id),
                                  direction: DismissDirection.endToStart,
                                  confirmDismiss: (_) async {
                                    final confirm = await showDialog<bool>(
                                      context: context,
                                      builder: (ctx) {
                                        return AlertDialog(
                                          title: Text(Strings.confirmDelete),
                                          content: Text(
                                            '${Strings.confirmDeleteTopic}\n"${topic.name}"',
                                          ),
                                          actions: [
                                            TextButton(
                                              onPressed:
                                                  () =>
                                                      Navigator.pop(ctx, false),
                                              child: Text(Strings.cancel),
                                            ),
                                            ElevatedButton(
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: Colors.red,
                                                foregroundColor: Colors.white,
                                              ),
                                              onPressed:
                                                  () =>
                                                      Navigator.pop(ctx, true),
                                              child: Text(Strings.delete),
                                            ),
                                          ],
                                        );
                                      },
                                    );
                                    return confirm == true;
                                  },
                                  onDismissed: (_) {
                                    viewModel.deleteTopic(topic.id);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          '${Strings.deletedTopic}: ${topic.name}',
                                        ),
                                      ),
                                    );
                                  },
                                  background: Container(
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.red,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    alignment: Alignment.centerRight,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 20,
                                    ),
                                    child: const Icon(
                                      Icons.delete,
                                      color: Colors.white,
                                    ),
                                  ),
                                  child: card,
                                );
                              }

                              return Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                child: CustomButton(
                                  icon: Icons.add_rounded,
                                  title: Strings.addTopic,
                                  onPressed: () async {
                                    await showDialog<bool>(
                                      context: context,
                                      builder:
                                          (_) => ChangeNotifierProvider.value(
                                            value: viewModel,
                                            child: AddTopicPopup(
                                              onTopicAdded: (newTopic) {
                                                if (!context.mounted) return;
                                                _openAddWordDialog(
                                                  context,
                                                  viewModel,
                                                  newTopic,
                                                );
                                              },
                                            ),
                                          ),
                                    );
                                  },
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
