import 'package:flutter/material.dart';

class CountryCodeField extends StatelessWidget {
  final String selectedCode;
  final ValueChanged<String> onCodeChanged;
  final TextEditingController controller;
  final String hintText;

  const CountryCodeField({
    super.key,
    required this.selectedCode,
    required this.onCodeChanged,
    required this.controller,
    this.hintText = 'Phone Number',
  });

  static const List<Map<String, String>> codes = [
    {'code': '+91', 'label': '🇮🇳 +91'},
    {'code': '+971', 'label': '🇦🇪 +971'},
    {'code': '+966', 'label': '🇸🇦 +966'},
    {'code': '+974', 'label': '🇶🇦 +974'},
    {'code': '+968', 'label': '🇴🇲 +968'},
    {'code': '+965', 'label': '🇰🇼 +965'},
    {'code': '+973', 'label': '🇧🇭 +973'},
    {'code': '+44', 'label': '🇬🇧 +44'},
    {'code': '+1', 'label': '🇺🇸 +1'},
  ];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.withOpacity(0.5)),
            borderRadius: BorderRadius.circular(10),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: selectedCode,
              items: codes.map((c) {
                return DropdownMenuItem<String>(
                  value: c['code'],
                  child: Text(c['label']!, style: const TextStyle(fontWeight: FontWeight.w600)),
                );
              }).toList(),
              onChanged: (v) {
                if (v != null) onCodeChanged(v);
              },
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: TextField(
            controller: controller,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(
              hintText: hintText,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            ),
          ),
        ),
      ],
    );
  }
}
