import 'package:flutter/material.dart';
import '../../models/huerto_model.dart';
import '../../services/database_service.dart';
import '../../widgets/custom_text_field.dart';
import '../../utils/validators.dart';
import 'package:provider/provider.dart';

class AddNoteDialog extends StatefulWidget {
  final String huertoId;
  final Function(NotaModel) onNoteAdded;

  const AddNoteDialog({
    super.key,
    required this.huertoId,
    required this.onNoteAdded,
  });

  @override
  State<AddNoteDialog> createState() => _AddNoteDialogState();
}

class _AddNoteDialogState extends State<AddNoteDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _saveNote() async {
    if (!_formKey.currentState!.validate()) return;

    final nota = NotaModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      titulo: _titleController.text,
      contenido: _contentController.text,
      fecha: DateTime.now(),
    );

    final databaseService =
        Provider.of<DatabaseService>(context, listen: false);
    await databaseService.addNotaToHuerto(widget.huertoId, nota.toMap());

    widget.onNoteAdded(nota);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Nueva Nota'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CustomTextField(
              controller: _titleController,
              labelText: 'Título',
              validator: Validators.required,
            ),
            const SizedBox(height: 16),
            CustomTextField(
              controller: _contentController,
              labelText: 'Contenido',
              maxLines: 3,
              validator: Validators.required,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: _saveNote,
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
