import 'package:material_ui/material_ui.dart';

/// Campo de texto con botón `+` para agregar algo escribiendo su nombre.
///
/// Se agrega al tocar el botón o al confirmar con el teclado, y el campo
/// queda listo para seguir agregando.
class AddItemField extends StatefulWidget {
  const AddItemField({
    super.key,
    required this.hint,
    required this.tooltip,
    required this.onAdd,
  });

  final String hint;
  final String tooltip;
  final Future<void> Function(String name) onAdd;

  @override
  State<AddItemField> createState() => _AddItemFieldState();
}

class _AddItemFieldState extends State<AddItemField> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  @override
  void dispose() {
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _controller.text.trim();
    if (name.isEmpty) return;

    _controller.clear();
    // Mantiene el teclado abierto para agregar varios seguidos.
    _focusNode.requestFocus();
    await widget.onAdd(name);
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _controller,
            focusNode: _focusNode,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              hintText: widget.hint,
              isDense: true,
              border: const OutlineInputBorder(),
            ),
            onSubmitted: (_) => _submit(),
          ),
        ),
        const SizedBox(width: 8),
        IconButton.filled(
          tooltip: widget.tooltip,
          icon: const Icon(Icons.add),
          onPressed: _submit,
        ),
      ],
    );
  }
}
