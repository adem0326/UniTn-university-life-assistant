import 'package:flutter/material.dart';

/// A read-only form field that opens the platform calendar instead of
/// accepting typed dates. The selected value is written back to [controller]
/// as `YYYY-MM-DD`, optionally followed by `HH:mm`.
class DatePickerFormField extends StatelessWidget {
  DatePickerFormField({
    super.key,
    required this.fieldKey,
    required this.controller,
    required this.labelText,
    this.hintText,
    this.validator,
    this.initialDate,
    DateTime? firstDate,
    DateTime? lastDate,
    this.includeTime = false,
    this.clearable = false,
    this.clearButtonKey,
  }) : firstDate = firstDate ?? DateTime(2000),
       lastDate = lastDate ?? DateTime(2100);

  final Key fieldKey;
  final TextEditingController controller;
  final String labelText;
  final String? hintText;
  final String? Function(String?)? validator;
  final DateTime? initialDate;
  final DateTime firstDate;
  final DateTime lastDate;
  final bool includeTime;
  final bool clearable;
  final Key? clearButtonKey;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        return TextFormField(
          key: fieldKey,
          controller: controller,
          readOnly: true,
          onTap: () => _pickDate(context),
          decoration: InputDecoration(
            labelText: labelText,
            hintText: hintText,
            prefixIcon: const Icon(Icons.calendar_month_outlined),
            suffixIcon: clearable && value.text.isNotEmpty
                ? IconButton(
                    key: clearButtonKey,
                    tooltip: 'Clear date',
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      controller.clear();
                      FocusScope.of(context).unfocus();
                    },
                  )
                : const Icon(Icons.keyboard_arrow_down),
          ),
          validator: validator,
        );
      },
    );
  }

  Future<void> _pickDate(BuildContext context) async {
    FocusScope.of(context).unfocus();

    final now = DateTime.now();
    final parsed = DateTime.tryParse(controller.text.trim());
    final base = _clamp(parsed ?? initialDate ?? now);

    final date = await showDatePicker(
      context: context,
      initialDate: base,
      firstDate: firstDate,
      lastDate: lastDate,
      helpText: includeTime ? 'Select a date' : null,
    );
    if (date == null || !context.mounted) return;

    final selectedDate = _clamp(date);
    if (!includeTime) {
      controller.text = _formatDate(selectedDate);
      return;
    }

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(base),
      helpText: 'Select a time',
    );
    if (time == null || !context.mounted) return;

    controller.text = _formatDateTime(
      DateTime(
        selectedDate.year,
        selectedDate.month,
        selectedDate.day,
        time.hour,
        time.minute,
      ),
    );
  }

  DateTime _clamp(DateTime value) {
    if (value.isBefore(firstDate)) return firstDate;
    if (value.isAfter(lastDate)) return lastDate;
    return value;
  }

  static String _formatDate(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  static String _formatDateTime(DateTime date) {
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '${_formatDate(date)} $hour:$minute';
  }
}
