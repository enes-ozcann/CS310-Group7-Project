import 'package:flutter/material.dart';

import 'ab_activity.dart';

class AddActivityPage extends StatefulWidget {
  const AddActivityPage({super.key});
  @override
  State<AddActivityPage> createState() => _AddActivityPageState();
}

class _AddActivityPageState extends State<AddActivityPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _type = TextEditingController();
  final _time = TextEditingController();
  final _location = TextEditingController();
  final _tip = TextEditingController();

  @override
  void dispose() {
    for (final controller in [_name, _type, _time, _location, _tip]) {
      controller.dispose();
    }
    super.dispose();
  }

  Widget _field(TextEditingController controller, String label, {bool mandatory = false}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          controller: controller,
          decoration: InputDecoration(labelText: label),
          validator: mandatory
              ? (value) => value == null || value.trim().isEmpty ? 'This field is required.' : null
              : null,
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Add Activity')),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _field(_name, 'Activity name', mandatory: true),
              _field(_type, 'Activity type (e.g. Walking Tour)', mandatory: true),
              _field(_time, 'Date/time (e.g. Day 1 - 09:30)'),
              _field(_location, 'Location'),
              _field(_tip, 'Packing tip (optional)'),
              FilledButton(
                onPressed: () {
                  if (!_form.currentState!.validate()) return;
                  Navigator.pop(context, AbActivity(
                    _name.text.trim(), _type.text.trim(), _time.text.trim(),
                    _location.text.trim(), _tip.text.trim(),
                  ));
                },
                child: const Text('Add Activity'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
