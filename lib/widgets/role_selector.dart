// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

class RoleSelector extends StatelessWidget {
  const RoleSelector({
    super.key,
    required this.selectedRole,
    required this.onChanged,
  });

  final String selectedRole;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<String>(
      style: ButtonStyle(
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected) ? Colors.white : null;
        }),
      ),
      segments: const [
        ButtonSegment(
          value: 'student',
          label: Text('Student'),
          icon: Icon(Icons.school_outlined),
        ),
        ButtonSegment(
          value: 'hr',
          label: Text('HR'),
          icon: Icon(Icons.badge_outlined),
        ),
      ],
      selected: {selectedRole},
      onSelectionChanged: (selection) => onChanged(selection.first),
    );
  }
}

class RoleErrorMessage extends StatelessWidget {
  const RoleErrorMessage({
    super.key,
    required this.message,
  });

  final String message;

  @override
  Widget build(BuildContext context) {
    return Text(
      message,
      style: TextStyle(color: Theme.of(context).colorScheme.error),
    );
  }
}
