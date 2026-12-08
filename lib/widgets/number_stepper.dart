import 'package:flutter/services.dart';
import 'package:gym_app/core/number_format.dart';
import 'package:material_ui/material_ui.dart';

/// Control numérico: `[−] valor [+]`.
///
/// Los botones suman o restan [step]. El número también se puede tocar y
/// escribir con el teclado. Solo informa valores válidos (mayores o iguales
/// a [min]); al salir del campo vuelve a mostrar el último valor válido.
class NumberStepper extends StatefulWidget {
  const NumberStepper({
    super.key,
    required this.value,
    required this.onChanged,
    required this.step,
    this.min = 0,
    this.allowDecimals = false,
    this.allowEmpty = false,
    this.unit,
    this.label,
  });

  /// Valor actual. Es null cuando el campo está vacío (solo si [allowEmpty]).
  final double? value;

  /// Recibe el nuevo valor, o null si el usuario dejó el campo vacío.
  final ValueChanged<double?> onChanged;

  /// Incremento de los botones.
  final double step;

  /// Valor mínimo permitido.
  final double min;
  final bool allowDecimals;

  /// Si es true, el valor puede quedar vacío (por ejemplo, el peso).
  final bool allowEmpty;

  /// Unidad que se muestra junto al número (por ejemplo, "kg").
  final String? unit;
  final String? label;

  @override
  State<NumberStepper> createState() => _NumberStepperState();
}

class _NumberStepperState extends State<NumberStepper> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: _format(widget.value));
    _focusNode = FocusNode()..addListener(_onFocusChange);
  }

  @override
  void didUpdateWidget(NumberStepper oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Si el valor cambia desde afuera y el usuario no está escribiendo,
    // se refleja en el campo. Mientras escribe, manda lo que escribe.
    if (!_focusNode.hasFocus && widget.value != oldWidget.value) {
      _controller.text = _format(widget.value);
    }
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  String _format(double? value) => value == null ? '' : formatNumber(value);

  double _round(double value) => double.parse(value.toStringAsFixed(2));

  void _onFocusChange() {
    if (!_focusNode.hasFocus) {
      _controller.text = _format(widget.value);
    }
  }

  void _selectAll() {
    _controller.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _controller.text.length,
    );
  }

  void _step(double direction) {
    final current = widget.value;
    double? next;

    if (current == null) {
      if (direction < 0) return;
      next = widget.step > widget.min ? widget.step : widget.min;
    } else {
      next = _round(current + direction * widget.step);
      if (next < widget.min) {
        // Por debajo del mínimo: se vacía si se permite, o se queda en el mínimo.
        next = widget.allowEmpty ? null : widget.min;
      }
    }

    if (next == current) return;

    _controller.text = _format(next);
    widget.onChanged(next);
  }

  void _onTextChanged(String text) {
    final parsed = parseNumber(text);

    if (parsed == null) {
      if (text.trim().isEmpty && widget.allowEmpty) widget.onChanged(null);
      return;
    }
    if (parsed < widget.min) return;

    widget.onChanged(parsed);
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.label;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.filledTonal(
          tooltip: label == null ? 'Restar' : 'Restar ${label.toLowerCase()}',
          icon: const Icon(Icons.remove),
          onPressed: () => _step(-1),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 96,
          child: TextField(
            controller: _controller,
            focusNode: _focusNode,
            textAlign: TextAlign.center,
            keyboardType: TextInputType.numberWithOptions(
              decimal: widget.allowDecimals,
            ),
            inputFormatters: [
              FilteringTextInputFormatter.allow(
                RegExp(widget.allowDecimals ? r'[0-9.,]' : r'[0-9]'),
              ),
            ],
            decoration: InputDecoration(
              labelText: label,
              suffixText: widget.unit,
              isDense: true,
              border: const OutlineInputBorder(),
            ),
            onTap: _selectAll,
            onChanged: _onTextChanged,
          ),
        ),
        const SizedBox(width: 8),
        IconButton.filledTonal(
          tooltip: label == null ? 'Sumar' : 'Sumar ${label.toLowerCase()}',
          icon: const Icon(Icons.add),
          onPressed: () => _step(1),
        ),
      ],
    );
  }
}
