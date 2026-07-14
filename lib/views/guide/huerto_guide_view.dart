import 'package:flutter/material.dart';
import 'package:huertos_urbanos/data/guide_data.dart';

// --- PANTALLA PRINCIPAL DE LA GUÍA ---
class HuertoGuideView extends StatefulWidget {
  const HuertoGuideView({super.key});

  @override
  State<HuertoGuideView> createState() => _HuertoGuideViewState();
}

class _HuertoGuideViewState extends State<HuertoGuideView> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Crea tu Oasis Urbano',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
      ),
      body: SafeArea( // Zona segura para evitar que se superpongan los elementos con la barra de navegación
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '¿Dónde quieres cultivar?',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey.shade800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Selecciona tu espacio y te mostraremos cómo empezar paso a paso.',
                style: TextStyle(
                  fontSize: 15,
                  color: Colors.grey.shade600,
                ),
              ),
              const SizedBox(height: 24),

              // Tarjetas de guía
              _buildGuideCard(
                context: context,
                type: GardenType.interior, // <-- Correcto
                title: 'Huerto de Interior',
                subtitle: 'Lleva la naturaleza a tu sala o cocina.',
                icon: Icons.lightbulb_outline,
                gradient: LinearGradient(
                  colors: [Colors.blue.shade300, Colors.blue.shade500],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              const SizedBox(height: 16),

              _buildGuideCard(
                context: context,
                type: GardenType.balcon, // <-- Correcto
                title: 'Huerto en Balcón',
                subtitle: 'Tu pequeño paraíso en las alturas.',
                icon: Icons.balcony_outlined,
                gradient: LinearGradient(
                  colors: [Colors.orange.shade300, Colors.orange.shade500],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              const SizedBox(height: 16),

              _buildGuideCard(
                context: context,
                type: GardenType.vertical, // <-- Correcto
                title: 'Huerto Vertical',
                subtitle: 'Aprovecha tus paredes para cultivar.',
                icon: Icons.view_day_outlined,
                gradient: LinearGradient(
                  colors: [Colors.purple.shade300, Colors.purple.shade500],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              const SizedBox(height: 16),

              _buildGuideCard(
                context: context,
                type: GardenType.patio, // <-- Correcto
                title: 'Huerto en Patio',
                subtitle: 'El clásico huerto en tu propio jardín.',
                icon: Icons.yard_outlined,
                gradient: LinearGradient(
                  colors: [Colors.green.shade400, Colors.green.shade600],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- WIDGET REUTILIZABLE PARA LAS TARJETAS ---
  Widget _buildGuideCard({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
    required Gradient gradient,
    required GardenType type, // Este es el único parámetro de datos que necesitamos
  }) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            // Ahora la llamada es súper limpia
            builder: (context) => GuideDetailView(type: type),
          ),
        );
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        height: 150,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: gradient,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Stack(
          // ... el resto del widget Stack no cambia
          children: [
            // Icono de fondo con opacidad
            Positioned(
              right: -20,
              bottom: -20,
              child: Icon(
                icon,
                size: 130,
                color: Colors.white.withOpacity(0.15),
              ),
            ),
            // Contenido de texto
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    shadows: [Shadow(blurRadius: 2, color: Colors.black26)],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
            // Flecha indicadora
            const Positioned(
              bottom: 0,
              right: 0,
              child: Icon(
                Icons.arrow_forward_ios,
                color: Colors.white,
                size: 18,
              ),
            )
          ],
        ),
      ),
    );
  }
}

class GuideDetailView extends StatefulWidget {
  final GardenType type;

  // El nuevo constructor solo necesita el 'type'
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
      body: SafeArea( // Zona segura para evitar que se superpongan los elementos con la barra de navegación
        child: Column(
          children: [
            // Barra de Progreso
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

            // Contenido de los Pasos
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

            // Botones de Navegación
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
              child: Image.network( // Cambiado a Image.network para imágenes de Firebase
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