import 'package:flutter/material.dart';

/// Validated study details returned by [StudyEditor].
class StudyEditorResult {
  const StudyEditorResult({required this.title, required this.description});

  final String title;
  final String? description;
}

/// Reusable form for creating or editing a Bible study.
///
/// Use [StudyEditor.show] to display the form in a dialog. The dialog returns
/// `null` when cancelled, or a [StudyEditorResult] when saved.
class StudyEditor extends StatefulWidget {
  const StudyEditor({
    super.key,
    this.initialTitle = '',
    this.initialDescription = '',
    this.title = 'Create study',
    this.saveLabel = 'Save',
  });

  final String initialTitle;
  final String initialDescription;
  final String title;
  final String saveLabel;

  static Future<StudyEditorResult?> show(
    BuildContext context, {
    String initialTitle = '',
    String initialDescription = '',
    String? dialogTitle,
    String saveLabel = 'Save',
  }) {
    return showDialog<StudyEditorResult>(
      context: context,
      builder: (_) => StudyEditor(
        initialTitle: initialTitle,
        initialDescription: initialDescription,
        title:
            dialogTitle ??
            (initialTitle.trim().isEmpty ? 'Create study' : 'Edit study'),
        saveLabel: saveLabel,
      ),
    );
  }

  @override
  State<StudyEditor> createState() => _StudyEditorState();
}

class _StudyEditorState extends State<StudyEditor> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.initialTitle);
    _descriptionController = TextEditingController(
      text: widget.initialDescription,
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    final description = _descriptionController.text.trim();
    Navigator.of(context).pop(
      StudyEditorResult(
        title: _titleController.text.trim(),
        description: description.isEmpty ? null : description,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Form(
        key: _formKey,
        child: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _titleController,
                  autofocus: true,
                  maxLength: 200,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Study title',
                    hintText: 'e.g. The Parables of Jesus',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Enter a study title.';
                    }
                    return null;
                  },
                  onFieldSubmitted: (_) => _save(),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descriptionController,
                  minLines: 2,
                  maxLines: 4,
                  maxLength: 1000,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Description (optional)',
                    hintText: 'What do you want to study?',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: Text(widget.saveLabel)),
      ],
    );
  }
}
