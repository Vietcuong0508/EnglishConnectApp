import 'package:english_connect/core/core.dart';
import 'package:english_connect/models/model.dart';
import 'package:english_connect/ui/ui.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class AddTopicPopup extends StatefulWidget {
  const AddTopicPopup({super.key, required this.onTopicAdded});
  final void Function(TopicModel newTopic) onTopicAdded;

  @override
  State<AddTopicPopup> createState() => _AddTopicPopupState();
}

class _AddTopicPopupState extends State<AddTopicPopup> {
  late TextEditingController nameController;
  late TextEditingController descController;
  bool _isSaving = false;
  String? _errorText;

  bool get _isValid {
    final name = nameController.text.trim();
    final desc = descController.text.trim();
    return name.isNotEmpty &&
        name.length <= TopicViewModel.maxTopicNameLength &&
        desc.isNotEmpty &&
        desc.length <= TopicViewModel.maxTopicDescLength;
  }

  @override
  void initState() {
    super.initState();
    nameController = TextEditingController();
    descController = TextEditingController();
  }

  @override
  void dispose() {
    nameController.dispose();
    descController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeManager>().currentTheme;
    final viewModel = context.read<TopicViewModel>();

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      backgroundColor: theme.cardColor,
      title: Text(Strings.addNewTopic, style: TextStyle(color: theme.textColor)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: nameController,
            maxLength: TopicViewModel.maxTopicNameLength,
            decoration: InputDecoration(
              labelText: Strings.topicName,
              errorText: _errorText,
            ),
            onChanged: (_) => setState(() => _errorText = null),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: descController,
            maxLength: TopicViewModel.maxTopicDescLength,
            decoration: InputDecoration(labelText: Strings.topicDescription),
            onChanged: (_) => setState(() {}),
          ),
        ],
      ),
      actions: [
        OutlinedButton(
          style: TextButton.styleFrom(
            foregroundColor: theme.textColor,
            side: BorderSide(color: theme.iconColor, width: 1.5),
          ),
          onPressed: _isSaving ? null : () => Navigator.pop(context),
          child: Text(Strings.cancel),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: theme.iconColor,
            foregroundColor: Colors.white,
          ),
          onPressed:
              (_isValid && !_isSaving)
                  ? () async {
                    setState(() {
                      _isSaving = true;
                      _errorText = null;
                    });
                    try {
                      final name = nameController.text.trim();
                      final desc = descController.text.trim();
                      final newTopic = await viewModel.addTopic(name, desc);
                      if (context.mounted) {
                        Navigator.pop(context, true);
                        widget.onTopicAdded(newTopic);
                      }
                    } on ArgumentError catch (e) {
                      if (mounted) {
                        setState(() {
                          _isSaving = false;
                          _errorText = e.message?.toString() ??
                              Strings.pleaseEnterFullInformation;
                        });
                      }
                    } catch (_) {
                      if (mounted) {
                        setState(() {
                          _isSaving = false;
                          _errorText = Strings.pleaseEnterFullInformation;
                        });
                      }
                    }
                  }
                  : null,
          child: Text(Strings.add),
        ),
      ],
    );
  }
}
