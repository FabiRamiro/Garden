import 'package:flutter/material.dart';
import '../../data/guide_data.dart';

class GuideDetailView extends StatefulWidget {
  final GardenType type;

  const GuideDetailView({super.key, required this.type});

  @override
  State<GuideDetailView> createState() => _GuideDetailViewState();
}

class _GuideDetailViewState extends State<GuideDetailView> {
  late final GardenGuide _guide;
  late final PageController _pageController;
  int _currentStepIndex = 0;

  @override
  void initState() {
    super.initState();
    _guide = GuideRepository.getGuide(widget.type);
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onPageChanged(int index) {
    setState(() {
      _currentStepIndex = index;
    });
  }

  void _goToStep(int index) {
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final progress = (_currentStepIndex + 1) / _guide.steps.length;

    return Scaffold(
      appBar: AppBar(
        title: Text(_guide.title),
        backgroundColor: Colors.green.shade700,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(  // Añadido SafeArea para evitar solapamientos con la barra inferior
        child: Column(
          children: [
            // 1. Barra de Progreso
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  LinearProgressIndicator(
                    value: progress,
                    backgroundColor: Colors.green.shade100,
                    color: Colors.green.shade600,
                    minHeight: 10,
                    borderRadius: BorderRadius.circular(5),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Paso ${_currentStepIndex + 1} de ${_guide.steps.length}',
                    style: TextStyle(color: Colors.grey.shade600, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),

            // 2. Contenido de los Pasos con Animación
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                onPageChanged: _onPageChanged,
                itemCount: _guide.steps.length,
                itemBuilder: (context, index) {
                  return _buildStepCard(step: _guide.steps[index]);
                },
              ),
            ),

            // 3. Botones de Navegación
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Opacity(
                    opacity: _currentStepIndex > 0 ? 1.0 : 0.0,
                    child: IgnorePointer(
                      ignoring: _currentStepIndex == 0,
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.arrow_back),
                        label: const Text('Anterior'),
                        onPressed: () => _goToStep(_currentStepIndex - 1),
                      ),
                    ),
                  ),
                  ElevatedButton.icon(
                    icon: Icon(_currentStepIndex == _guide.steps.length - 1
                        ? Icons.check_circle_outline
                        : Icons.arrow_forward),
                    label: Text(_currentStepIndex == _guide.steps.length - 1
                        ? 'Finalizar'
                        : 'Siguiente'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green.shade600,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () {
                      if (_currentStepIndex < _guide.steps.length - 1) {
                        _goToStep(_currentStepIndex + 1);
                      } else {
                        Navigator.of(context).pop();
                      }
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepCard({required GuideStep step}) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (step.imageUrl != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                step.imageUrl!,
                height: 180,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  height: 180,
                  color: Colors.grey.shade200,
                  child: Icon(Icons.image_not_supported, size: 50, color: Colors.grey.shade400),
                ),
              ),
            ),
          const SizedBox(height: 24),
          
          Text(step.title, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          
          Text(step.content, style: TextStyle(fontSize: 16, height: 1.5, color: Colors.grey.shade700)),
          const SizedBox(height: 24),
          
          if (step.trick != null)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.amber.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.amber.shade200),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.tips_and_updates, color: Colors.amber.shade700, size: 20),
                  const SizedBox(width: 10),
                  Expanded(child: Text(step.trick!, style: TextStyle(color: Colors.grey.shade800, fontStyle: FontStyle.italic))),
                ],
              ),
            ),
          const SizedBox(height: 24),
          
          const Divider(),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}