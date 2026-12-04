// ignore_for_file: must_be_immutable

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pin_code_fields/pin_code_fields.dart';
import '../core/app_export.dart';

class CustomPinCodeTextField extends StatelessWidget {
  CustomPinCodeTextField(
      {super.key,
      required this.context,
      required this.onChanged,
      this.alignment,
      this.controller,
      this.textStyle,
      this.hintStyle,
      this.validator});
  final Alignment? alignment;
  final BuildContext context;
  final TextEditingController? controller;
  final TextStyle? textStyle;
  final TextStyle? hintStyle;
  Function(String) onChanged;
  final FormFieldValidator<String>? validator;
  @override
  Widget build(BuildContext context) {
    return alignment != null
        ? Align(
            alignment: alignment ?? Alignment.center,
            child: pinCodeTextFieldWidget)
        : pinCodeTextFieldWidget;
  }

  Widget get pinCodeTextFieldWidget => MaterialPinField(
        length: 4,
        keyboardType: TextInputType.number,
        hintStyle: hintStyle,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        onChanged: (value) => onChanged(value),
        theme: MaterialPinTheme(
          shape: MaterialPinShape.filled,
          cellSize: Size(69.h, 63.h),
          fillColor: appTheme.blueGray100,
          focusedFillColor: appTheme.blueGray100,
          filledFillColor: appTheme.blueGray100,
          borderColor: Colors.transparent,
          focusedBorderColor: Colors.transparent,
          textStyle: textStyle,
        ),
      );
}
