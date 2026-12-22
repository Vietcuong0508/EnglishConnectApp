import 'package:english_connect/core/core.dart';
import 'package:english_connect/ui/screens/topic/popup/topic_popup.dart';
import 'package:english_connect/ui/ui.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class TopicScreen extends StatefulWidget {
  const TopicScreen({super.key});

  @override
  State<TopicScreen> createState() => _TopicScreenState();
}

class _TopicScreenState extends State<TopicScreen> {
  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeManager>().currentTheme;

    return BaseView<TopicViewModel>(
      onViewModelReady: (viewModel) async {
        await viewModel.loadTopics();
      },
      builder: (context, viewModel, _) {
        final topics = viewModel.topics;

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
              body: ListView.builder(
                itemCount: topics.length + 1,
                itemBuilder: (context, index) {
                  if (index < topics.length) {
                    final topic = topics[index];
                    final isLocal = viewModel.isLocalTopic(topic.id);

                    return isLocal
                        ? Dismissible(
                          key: Key(topic.id),
                          direction: DismissDirection.endToStart,
                          confirmDismiss: (_) async {
                            final confirm = await showDialog<bool>(
                              context: context,
                              builder: (ctx) {
                                return AlertDialog(
                                  title: const Text('Xác nhận xoá'),
                                  content: Text(
                                    'Bạn có chắc muốn xoá chủ đề "${topic.name}" không?',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed:
                                          () => Navigator.pop(ctx, false),
                                      child: const Text('Huỷ'),
                                    ),
                                    ElevatedButton(
                                      onPressed: () => Navigator.pop(ctx, true),
                                      child: const Text(
                                        'Xoá',
                                        style: TextStyle(color: Colors.white),
                                      ),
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
                                content: Text('Đã xoá chủ đề: ${topic.name}'),
                              ),
                            );
                          },
                          background: Container(
                            color: Colors.red,
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: const Icon(
                              Icons.delete,
                              color: Colors.white,
                            ),
                          ),
                          child: GestureDetector(
                            onLongPress: () {
                              showDialog(
                                context: context,
                                builder:
                                    (_) => ChangeNotifierProvider.value(
                                      value: viewModel,
                                      child: AddWordPopup(topic: topic),
                                    ),
                              );
                            },
                            child: CustomButton(
                              icon: Icons.topic,
                              title: topic.name,
                              description: topic.description,
                              onPressed: () {
                                Navigator.pushNamed(
                                  context,
                                  '/game',
                                  arguments: {"topicName": topic.name},
                                );
                              },
                            ),
                          ),
                        )
                        : CustomButton(
                          icon: Icons.topic,
                          title: topic.name,
                          description: topic.description,
                          onPressed: () {
                            Navigator.pushNamed(
                              context,
                              '/game',
                              arguments: {"topicName": topic.name},
                            );
                          },
                        );
                  } else {
                    return CustomButton(
                      icon: Icons.add,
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
                                    showDialog(
                                      context: context,
                                      builder: (_) {
                                        return ChangeNotifierProvider.value(
                                          value: viewModel,
                                          child: AddWordPopup(topic: newTopic),
                                        );
                                      },
                                    );
                                  },
                                ),
                              ),
                        );
                      },
                    );
                  }
                },
              ),
            ),
          ],
        );
      },
    );
  }
}
