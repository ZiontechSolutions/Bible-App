import 'package:flutter/material.dart';

import '../screens/study_workspace_screen.dart';

/// A floating action button for opening the Bible Study Workspace.
///
/// Supply [onPressed] to control navigation from the parent. If omitted, the
/// button pushes [StudyWorkspaceScreen] onto the current navigator.
class FloatingStudyButton extends StatelessWidget {
  const FloatingStudyButton({
    super.key,
    this.onPressed,
    this.tooltip = 'Open Bible Study Workspace',
    this.label = 'Study',
    this.heroTag = 'floating-study-button',
  });

  final VoidCallback? onPressed;
  final String tooltip;
  final String label;
  final Object heroTag;

  void _openWorkspace(BuildContext context) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const StudyWorkspaceScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton.small(
      heroTag: heroTag,
      tooltip: tooltip,
      onPressed: onPressed ?? () => _openWorkspace(context),
      child: Icon(Icons.menu_book_outlined, semanticLabel: label),
    );
  }
}
