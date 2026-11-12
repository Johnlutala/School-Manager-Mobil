import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../res/app_color.dart';
import 'text_field_suffix.dart';

class InputField extends StatelessWidget {
  const InputField({
    super.key,
    required this.onTap,
    required this.focus,
    required this.hint,
    required this.controller,
    this.correct,
    required this.onChange,
    this.hideText,
    this.showPass,
  });

  final bool focus;
  final String hint;
  final TextEditingController controller;
  final VoidCallback onTap;
  final VoidCallback onChange;
  final VoidCallback? showPass;
  final bool? hideText;
  final bool? correct;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 500),
      padding: const EdgeInsets.all(1),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        gradient: focus
            ? const LinearGradient(
                colors: [Colors.purpleAccent, Colors.pink],
              )
            : null,
      ),
      child: TextFormField(
        controller: controller,
        onTap: onTap,
        onTapOutside: (_) => FocusScope.of(context).unfocus(),
        onChanged: (_) => onChange(),
        obscureText: hideText ?? false,
        style:
            const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        decoration: InputDecoration(
          filled: true,
          suffixIcon: ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, child) {
              if (hideText == null) {
                return correct == true
                    ? const TextFieldSuffix(
                        icon: Icon(Icons.done, color: Colors.white70),
                      )
                    : const SizedBox();
              }
              if (value.text.isEmpty) return const SizedBox();
              return GestureDetector(
                onTap: showPass,
                child: TextFieldSuffix(
                  icon: FaIcon(
                    hideText!
                        ? FontAwesomeIcons.eye
                        : FontAwesomeIcons.eyeLowVision,
                  ),
                ),
              );
            },
          ),
          fillColor: primaryColor,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: BorderSide.none,
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 30, vertical: 20),
          hintText: hint,
          hintStyle: const TextStyle(color: Colors.grey, fontSize: 12),
        ),
      ),
    );
  }
}
