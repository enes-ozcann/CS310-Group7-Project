import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../ab_alara/ab_theme.dart';
import 'bc_shared_widgets.dart';
import 'services/bc_trip_provider.dart';

class NewTripPage extends StatefulWidget {
  final VoidCallback onBack;

  const NewTripPage({super.key, required this.onBack});

  @override
  State<NewTripPage> createState() => _NewTripPageState();
}

class _NewTripPageState extends State<NewTripPage> {
  final nameController = TextEditingController();
  final cityController = TextEditingController();
  final countryController = TextEditingController();
  final budgetController = TextEditingController(text: '1000');

  DateTime? startDate = DateTime.now();
  DateTime? endDate = DateTime.now().add(const Duration(days: 7));
  String currency = '€';
  String? selectedCity;
  bool _isSaving = false;

  @override
  void dispose() {
    nameController.dispose();
    cityController.dispose();
    countryController.dispose();
    budgetController.dispose();
    super.dispose();
  }

  String dateLabel(DateTime? date) {
    if (date == null) return 'Select date';
    return '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
  }

  Future<void> pickDate(bool isStart) async {
    final initial = (isStart ? startDate : endDate) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );

    if (picked != null) {
      setState(() {
        if (isStart) {
          startDate = picked;
          if (endDate != null && endDate!.isBefore(picked)) {
            endDate = picked;
          }
        } else {
          endDate = picked;
        }
      });
    }
  }

  Future<void> createTrip() async {
    if (_isSaving) return;

    final title = nameController.text.trim();
    final city = cityController.text.trim();
    final country = countryController.text.trim();
    final budget = double.tryParse(budgetController.text.trim());

    if (title.isEmpty ||
        city.isEmpty ||
        country.isEmpty ||
        startDate == null ||
        endDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill in all required fields.')),
      );
      return;
    }

    if (budget == null || budget < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid budget.')),
      );
      return;
    }

    if (endDate!.isBefore(startDate!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('End date cannot be before start date.')),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      await context.read<BcTripProvider>().addTrip(
            title: title,
            destination: city,
            country: country,
            startDate: startDate!,
            endDate: endDate!,
            totalBudget: budget,
            currency: currency,
          ).timeout(const Duration(seconds: 20));

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Trip created successfully!')),
      );
      widget.onBack();
    } on TimeoutException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Saving is taking too long. Check your connection and try again.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not create trip: $error')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 22),
      children: [
        Row(
          children: [
            TextButton.icon(
              onPressed: widget.onBack,
              icon: const Icon(Icons.arrow_back, size: 16),
              label: const Text('Back to My Trips'),
              style: TextButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.text,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                shape: const StadiumBorder(),
                textStyle: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const Spacer(),
            const SectionPill('Trip Planning', light: true),
          ],
        ),
        const SizedBox(height: 13),
        PageCard(
          padding: const EdgeInsets.all(17),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Create New Trip',
                style: TextStyle(
                  color: AppColors.navy,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                'Set destination city, date range, and budget; smartPack will prepare your packing and expense lists.',
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 11,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 18),
              const _FieldLabel('POPULAR CITIES'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _CityChoice(
                    name: 'Rome',
                    selected: selectedCity == 'Rome',
                    onTap: () => chooseCity('Rome', 'Italy'),
                  ),
                  _CityChoice(
                    name: 'Paris',
                    selected: selectedCity == 'Paris',
                    onTap: () => chooseCity('Paris', 'France'),
                  ),
                  _CityChoice(
                    name: 'Barcelona',
                    selected: selectedCity == 'Barcelona',
                    onTap: () => chooseCity('Barcelona', 'Spain'),
                  ),
                  _CityChoice(
                    name: 'Tokyo',
                    selected: selectedCity == 'Tokyo',
                    onTap: () => chooseCity('Tokyo', 'Japan'),
                  ),
                  _CityChoice(
                    name: 'Istanbul',
                    selected: selectedCity == 'Istanbul',
                    onTap: () => chooseCity('Istanbul', 'Turkey'),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              const _FieldLabel('TRIP NAME', required: true),
              const SizedBox(height: 6),
              _TextInput(
                controller: nameController,
                hint: 'e.g. Rome Getaway, Paris Honeymoon',
              ),
              const SizedBox(height: 16),
              const _FieldLabel('DESTINATION CITY', required: true),
              const SizedBox(height: 6),
              _TextInput(
                controller: cityController,
                hint: 'e.g. Rome',
                icon: Icons.location_on_outlined,
              ),
              const SizedBox(height: 16),
              const _FieldLabel('COUNTRY', required: true),
              const SizedBox(height: 6),
              _TextInput(controller: countryController, hint: 'e.g. Italy'),
              const SizedBox(height: 16),
              const _FieldLabel('START DATE', required: true),
              const SizedBox(height: 6),
              _DateInput(
                label: dateLabel(startDate),
                onTap: () => pickDate(true),
              ),
              const SizedBox(height: 16),
              const _FieldLabel('END DATE', required: true),
              const SizedBox(height: 6),
              _DateInput(
                label: dateLabel(endDate),
                onTap: () => pickDate(false),
              ),
              const SizedBox(height: 17),
              Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: const Color(0xFFF7F9FC),
                  border: Border.all(color: AppColors.border),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.currency_exchange,
                          color: AppColors.teal,
                          size: 17,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'INITIAL BUDGET & CURRENCY',
                          style: TextStyle(
                            color: AppColors.navy,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const _FieldLabel('CURRENCY'),
                    const SizedBox(height: 7),
                    Row(
                      children: ['€', r'$', '฿', '£'].map((symbol) {
                        final active = currency == symbol;
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(right: 5),
                            child: OutlinedButton(
                              onPressed: _isSaving
                                  ? null
                                  : () => setState(() => currency = symbol),
                              style: OutlinedButton.styleFrom(
                                backgroundColor:
                                    active ? AppColors.teal : Colors.white,
                                foregroundColor:
                                    active ? Colors.white : AppColors.navy,
                                side: BorderSide(
                                  color: active
                                      ? AppColors.teal
                                      : AppColors.border,
                                ),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 9),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(9),
                                ),
                              ),
                              child: Text(
                                symbol,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    const _FieldLabel('TOTAL INITIAL BUDGET'),
                    const SizedBox(height: 6),
                    TextField(
                      controller: budgetController,
                      enabled: !_isSaving,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        prefixText: '$currency  ',
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 11,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide:
                              const BorderSide(color: AppColors.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide:
                              const BorderSide(color: AppColors.border),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      '* This budget can always be updated later from the Budget tab.',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 9,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _isSaving ? null : createTrip,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.auto_awesome, size: 17),
                  label: Text(_isSaving ? 'Saving...' : 'Create Trip'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.teal,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void chooseCity(String city, String country) {
    setState(() {
      selectedCity = city;
      cityController.text = city;
      countryController.text = country;
    });
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;
  final bool required;

  const _FieldLabel(this.text, {this.required = false});

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        style: const TextStyle(
          color: Color(0xFF52647F),
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: .5,
        ),
        children: [
          TextSpan(text: text),
          if (required)
            const TextSpan(
              text: ' *',
              style: TextStyle(color: Colors.red),
            ),
        ],
      ),
    );
  }
}

class _TextInput extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData? icon;

  const _TextInput({
    required this.controller,
    required this.hint,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      enabled: true,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.blueGrey, fontSize: 12),
        prefixIcon:
            icon == null ? null : Icon(icon, size: 17, color: AppColors.muted),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: const BorderSide(color: AppColors.teal),
        ),
      ),
    );
  }
}

class _DateInput extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _DateInput({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(11),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.calendar_month_outlined,
              size: 17,
              color: AppColors.muted,
            ),
            const SizedBox(width: 10),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.navy,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            const Icon(
              Icons.calendar_today_outlined,
              size: 15,
              color: AppColors.navy,
            ),
          ],
        ),
      ),
    );
  }
}

class _CityChoice extends StatelessWidget {
  final String name;
  final bool selected;
  final VoidCallback onTap;

  const _CityChoice({
    required this.name,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(13),
      child: Container(
        width: 72,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: selected ? AppColors.pale : Colors.white,
          border: Border.all(
            color: selected ? AppColors.teal : AppColors.border,
          ),
          borderRadius: BorderRadius.circular(13),
        ),
        child: Column(
          children: [
            Container(
              height: 43,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(9),
                gradient: const LinearGradient(
                  colors: [Color(0xFF83C6D1), Color(0xFF315E7B)],
                ),
              ),
              child: const Center(
                child: Icon(
                  Icons.location_city,
                  color: Colors.white,
                  size: 25,
                ),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              name,
              style: const TextStyle(
                color: AppColors.navy,
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
