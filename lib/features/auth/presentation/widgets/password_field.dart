import 'package:flutter/material.dart';

import '../../../../core/widgets/app_text_field.dart';

class PasswordField extends StatelessWidget {
  const PasswordField({
    super.key,
    required this.label,
    required this.controller,
    this.validator,
    this.textInputAction,
    this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final String? Function(String?)? validator;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return AppTextField(
      label: label,
      controller: controller,
      isRequired: true,
      obscureText: true,
      showPasswordToggle: true,
      textInputAction: textInputAction,
      validator: validator,
      onChanged: onChanged,
      prefixIcon: const Icon(Icons.lock_outline_rounded),
    );
  }
}
