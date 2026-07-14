import 'package:flutter/material.dart';
import '../../models/huerto_model.dart';
import '../../widgets/custom_text_field.dart';

class AddPlantDialog extends StatefulWidget {
  final HuertoModel huerto;
  final Function(PlantaModel) onPlantAdded;

  const AddPlantDialog({
    super.key,
    required this.huerto,
    required this.onPlantAdded,
  });

  @override
  State<AddPlantDialog> createState() => _AddPlantDialogState();
}

class _AddPlantDialogState extends State<AddPlantDialog> {
  final _formKey = GlobalKey<FormState>();
  String? _selectedPlant;
  final _descriptionController = TextEditingController();

  final List<Map<String, String>> _availablePlants = [
    {'id': 'tomate', 'name': 'Tomate', 'emoji': '🍅'},
    {'id': 'papa', 'name': 'Papa', 'emoji': '🥔'},
    {'id': 'limon', 'name': 'Limón', 'emoji': '🍋'},
  ];

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Agregar Planta'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Selecciona el tipo de planta:',
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              children: _availablePlants.map((plant) {
                final isSelected = _selectedPlant == plant['id'];
                return ChoiceChip(
                  label: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(plant['emoji']!),
                      const SizedBox(width: 4),
                      Text(plant['name']!),
                    ],
                  ),
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() {
                      _selectedPlant = selected ? plant['id'] : null;
                    });
                  },
                  selectedColor: Colors.green.shade200,
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            CustomTextField(
              controller: _descriptionController,
              labelText: 'Descripción (opcional)',
              maxLines: 2,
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
          onPressed: _selectedPlant == null
              ? null
              : () {
                  if (_formKey.currentState!.validate()) {
                    final planta = PlantaModel(
                      nombre: _selectedPlant!,
                      fechaSiembra: DateTime.now(),
                      estado: 'creciendo',
                      descripcion: _descriptionController.text.isNotEmpty
                          ? _descriptionController.text
                          : null,
                      ultimoRiego: DateTime.now(),
                    );
                    widget.onPlantAdded(planta);
                    Navigator.pop(context);
                  }
                },
          child: const Text('Agregar'),
        ),
      ],
    );
  }
}
