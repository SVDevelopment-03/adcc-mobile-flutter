import 'package:adcc/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:country_picker/country_picker.dart';

class AppPhoneNumberField extends StatefulWidget {
  final TextEditingController controller;
  final String? hintText;
  final FormFieldValidator<String>? validator;
  final ValueChanged<Country>? onCountryChanged;
  final Country? initialCountry;

  const AppPhoneNumberField({
    super.key,
    required this.controller,
    this.hintText,
    this.validator,
    this.onCountryChanged,
    this.initialCountry,
  });

  @override
  State<AppPhoneNumberField> createState() => _AppPhoneNumberFieldState();
}

class _AppPhoneNumberFieldState extends State<AppPhoneNumberField> {
  late Country _selectedCountry;

  @override
  void initState() {
    super.initState();
    // OTP login only works for UAE numbers, so the country is fixed.
    _selectedCountry = Country.parse('AE');
  }

  @override
  Widget build(BuildContext context) {
    return FormField<String>(
      validator: widget.validator,
      builder: (field) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 56,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: field.hasError
                      ? Colors.red
                      : Colors.grey.shade300,
                ),
              ),
              child: Row(
                children: [
                  /// Country picker
                  // Country is fixed to UAE (no picker).
                  Row(
                      children: [
                        Text(
                          _selectedCountry.flagEmoji,
                          style: const TextStyle(fontSize: 20),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '+${_selectedCountry.phoneCode}',
                          style: const TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),

                  const SizedBox(width: 12),

                  /// Divider
                  Container(
                    width: 1,
                    height: 28,
                    color: Colors.grey.shade300,
                  ),

                  const SizedBox(width: 12),

                  /// Phone input
                  Expanded(
                    child: TextFormField(
                      controller: widget.controller,
                      keyboardType: TextInputType.phone,
                      contextMenuBuilder: (context, editableTextState) => const SizedBox.shrink(),
                      style: const TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                      ),
                      decoration: InputDecoration(
                        hintText: widget.hintText ??
                            AppLocalizations.of(context)!.phone_number_placeholder,
                        border: InputBorder.none,
                        hintStyle: const TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      onChanged: (value) {
                        field.didChange(value);
                      },
                    ),
                  ),
                ],
              ),
            ),

            /// Error text
            if (field.hasError)
              Padding(
                padding: const EdgeInsets.only(top: 6, left: 12),
                child: Text(
                  field.errorText ?? '',
                  style: const TextStyle(
                    color: Colors.red,
                    fontSize: 12,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
