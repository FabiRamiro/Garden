// lib/data/guide_data.dart
import 'package:flutter/material.dart';

// Enum para identificar el tipo de huerto de forma segura
enum GardenType { interior, balcon, vertical, patio }

// Clase para representar un solo paso en la guía
class GuideStep {
  final String title;
  final String content;
  final IconData icon;
  final String? imageUrl;
  final String? trick;

  const GuideStep({
    required this.title,
    required this.content,
    required this.icon,
    this.imageUrl,
    this.trick,
  });
}

// Clase para representar una guía completa
class GardenGuide {
  final GardenType type;
  final String title;
  final String introduction;
  final List<GuideStep> steps;

  const GardenGuide({
    required this.type,
    required this.title,
    required this.introduction,
    required this.steps,
  });
}

// Repositorio que contiene todas las guías
class GuideRepository {
  static final Map<GardenType, GardenGuide> _guides = {
    GardenType.interior: _indoorGuide,
    GardenType.balcon: _balconyGuide,
    GardenType.vertical: _verticalGuide,
    GardenType.patio: _patioGuide,
  };

  // Método público para obtener una guía específica
  static GardenGuide getGuide(GardenType type) {
    return _guides[type]!;
  }

  // --- DATOS DE LA GUÍA DE INTERIOR ---
  static const GardenGuide _indoorGuide = GardenGuide(
    type: GardenType.interior,
    title: "Guía de Huerto Interior",
    introduction: "No necesitas un jardín para cultivar. ¡Lleva la naturaleza a tu casa y ten hierbas frescas siempre a mano!",
    steps: [
      GuideStep(
        title: "1. Elige el Rincón Perfecto",
        content: "La luz es clave. Busca una ventana que reciba al menos 4-6 horas de luz. Si tienes poca luz natural, no te preocupes, una lámpara de cultivo LED puede ser tu mejor aliada.",
        icon: Icons.lightbulb_outline,
        imageUrl: 'https://firebasestorage.googleapis.com/v0/b/garden-app-60c37.firebasestorage.app/o/guias-gallery%2Fluz-natural-para-las-plantas-min.jpg?alt=media&token=505f1541-2f75-4924-8349-f6f68006b87e',
        trick: "Evita colocar tus plantas cerca de radiadores o aires acondicionados. Los cambios bruscos de temperatura las estresan."
      ),
      GuideStep(
        title: "2. Macetas Inteligentes",
        content: "El error #1 en interiores es regar de más. Usa macetas con buen drenaje. Las de autorriego o los pequeños sistemas hidropónicos son geniales para principiantes, ¡se encargan del trabajo duro por ti!",
        icon: Icons.water_damage_outlined,
        imageUrl: 'https://firebasestorage.googleapis.com/v0/b/garden-app-60c37.firebasestorage.app/o/guias-gallery%2F16.png?alt=media&token=7f3b337a-c739-44c7-a742-78a1b1f4e535',
      ),
      GuideStep(
        title: "3. Plantas que Aman Estar Adentro",
        content: "Empieza con algo fácil. Las hierbas como albahaca, menta y perejil son perfectas. Las lechugas de hoja y espinacas también crecen muy bien en macetas dentro de casa.",
        icon: Icons.local_florist_outlined,
        imageUrl: 'https://firebasestorage.googleapis.com/v0/b/garden-app-60c37.firebasestorage.app/o/guias-gallery%2F17.png?alt=media&token=b747535e-11c2-4489-a181-0f3e02cda1db',
        trick: "Si tienes poco espacio, ¡piensa en vertical! Usa estanterías o macetas colgantes para crear un jardín espectacular sin ocupar suelo."
      ),
      GuideStep(
        title: "4. Mantén la Humedad",
        content: "Los interiores suelen ser secos. Puedes agrupar varias plantas para que creen su propio microclima húmedo o colocar cerca una bandeja con agua y piedras para que se evapore lentamente.",
        icon: Icons.spa_outlined,
        imageUrl: 'https://firebasestorage.googleapis.com/v0/b/garden-app-60c37.firebasestorage.app/o/guias-gallery%2F18.png?alt=media&token=b6beb620-cf53-42c0-bcd5-639c6b1a4dfb',
      ),
    ],
  );

  // --- DATOS DE LA GUÍA DE BALCÓN ---
  static const GardenGuide _balconyGuide = GardenGuide(
    type: GardenType.balcon,
    title: "Guía de Huerto en Balcón",
    introduction: "¡Convierte tu balcón en un oasis de frescura! Sigue estos pasos y cosecha tus propios alimentos en las alturas.",
    steps: [
      GuideStep(
        title: "1. Analiza tu Espacio",
        content: "La orientación de tu balcón lo es todo. Si mira al sur, tendrás sol a tope, ideal para tomates y pimientos. Si mira al norte, tendrás más sombra, perfecta para lechugas y espinacas.",
        icon: Icons.wb_sunny_outlined,
        imageUrl: 'https://firebasestorage.googleapis.com/v0/b/garden-app-60c37.firebasestorage.app/o/guias-gallery%2F2.png?alt=media&token=f810015b-1919-4bf2-bc98-978f34bbfac5',
        trick: "Cuidado con el viento. Si es muy fuerte, usa macetas pesadas o instala una malla cortavientos para proteger tus plantas."
      ),
      GuideStep(
        title: "2. Elige los Contenedores",
        content: "Usa macetas, jardineras o mesas de cultivo. Lo más importante: ¡que tengan agujeros de drenaje! El exceso de agua es el enemigo #1 de las raíces.",
        icon: Icons.shopping_bag_outlined,
        imageUrl: 'https://firebasestorage.googleapis.com/v0/b/garden-app-60c37.firebasestorage.app/o/guias-gallery%2F3.png?alt=media&token=e77f5ae7-57cc-425f-94d9-f4769e80b63b',
        trick: "Las macetas con depósito de agua (autorriego) son geniales para balcones, ya que ayudan a que tus plantas no se sequen tan rápido."
      ),
      GuideStep(
        title: "3. Riego Inteligente",
        content: "Los balcones se secan rápido. Revisa la tierra a diario metiendo un dedo. Si sale seco, ¡es hora de regar! Un sistema de riego por goteo puede ahorrarte mucho trabajo.",
        icon: Icons.water_drop_outlined,
        imageUrl: 'https://firebasestorage.googleapis.com/v0/b/garden-app-60c37.firebasestorage.app/o/guias-gallery%2F4.png?alt=media&token=162140b9-5a7d-45b7-9e20-1bad9ab09a8e',
        trick: "Coloca tus macetas en soportes con ruedas. Así podrás moverlas fácilmente para 'perseguir' el sol o protegerlas de una tormenta."
      ),
    ],
  );

  // --- DATOS DE LA GUÍA VERTICAL ---
  static const GardenGuide _verticalGuide = GardenGuide(
    type: GardenType.vertical,
    title: "Guía de Huerto Vertical",
    introduction: "¿Poco espacio? ¡No hay problema! Cultiva hacia arriba y aprovecha cada centímetro de tus paredes.",
    steps: [
      GuideStep(
        title: "1. Elige tu Estructura",
        content: "Puedes usar sistemas modulares que venden en tiendas, estanterías resistentes o incluso crear tu propia estructura con palets. ¡La pared es tu lienzo!",
        icon: Icons.view_day_outlined,
        imageUrl: 'https://firebasestorage.googleapis.com/v0/b/garden-app-60c37.firebasestorage.app/o/guias-gallery%2F6.png?alt=media&token=346ba98b-a0f5-4527-8e09-754fa3d837c6',
      ),
      GuideStep(
        title: "2. El Reto del Riego",
        content: "En vertical, el agua tiende a bajar muy rápido. Un sistema de riego por goteo es la mejor opción para asegurar que todas las plantas, de arriba a abajo, reciban su dosis de agua.",
        icon: Icons.opacity,
        imageUrl: 'https://firebasestorage.googleapis.com/v0/b/garden-app-60c37.firebasestorage.app/o/guias-gallery%2F7.png?alt=media&token=e6791e7e-8c49-4de7-b31a-69308125159f',
        trick: "Al regar manualmente, empieza siempre por las macetas de más arriba y deja que el exceso de agua caiga sobre las de abajo."
      ),
      GuideStep(
        title: "3. Plantas Trepadoras y Colgantes",
        content: "Las hierbas como el romero o la menta son fantásticas. Las fresas quedan genial colgando. Si tienes espacio, ¡atrévete con plantas trepadoras como pepinos o guisantes!",
        icon: Icons.park_outlined,
        imageUrl: 'https://firebasestorage.googleapis.com/v0/b/garden-app-60c37.firebasestorage.app/o/guias-gallery%2F8.png?alt=media&token=9f3183d5-d3f1-43d4-a866-1eac3500709c',
      ),
      GuideStep(
        title: "4. ¡Sé Creativo y Recicla!",
        content: "No necesitas gastar mucho. Las botellas de plástico, latas o canaletas viejas pueden convertirse en maceteros perfectos para tu jardín vertical. ¡Una forma económica y ecológica de cultivar!",
        icon: Icons.recycling_outlined,
        imageUrl: 'https://firebasestorage.googleapis.com/v0/b/garden-app-60c37.firebasestorage.app/o/guias-gallery%2F9.png?alt=media&token=65c532e5-96ed-4dcb-812e-6aa0160ae9ce',
      ),
    ],
  );

  // --- DATOS DE LA GUÍA DE PATIO ---
  static const GardenGuide _patioGuide = GardenGuide(
    type: GardenType.patio,
    title: "Guía de Huerto en Patio",
    introduction: "Si tienes un patio, tienes un tesoro. ¡Conviértelo en tu supermercado personal con esta guía para cultivar en el suelo!",
    steps: [
      GuideStep(
        title: "1. Prepara el Terreno",
        content: "¡El suelo es la base de todo! Antes de plantar, necesitas airearlo con una pala o un rastrillo y enriquecerlo con una buena capa de compost o abono orgánico. Tus plantas te lo agradecerán.",
        icon: Icons.grass,
        imageUrl: 'https://firebasestorage.googleapis.com/v0/b/garden-app-60c37.firebasestorage.app/o/guias-gallery%2F11.png?alt=media&token=38510657-6a8a-401a-9560-dfce3ed8504e',
      ),
      GuideStep(
        title: "2. Elige el Lugar con más Sol",
        content: "La mayoría de las hortalizas (tomates, pimientos, calabazas) necesitan al menos 6 horas de sol directo al día. Observa tu patio durante un día y elige el punto más soleado.",
        icon: Icons.wb_sunny_outlined,
        imageUrl: 'https://firebasestorage.googleapis.com/v0/b/garden-app-60c37.firebasestorage.app/o/guias-gallery%2F12.png?alt=media&token=c3ae5eee-b689-44b2-aedb-71dd18110dba',
        trick: "Dibuja un pequeño mapa de tu huerto para planificar dónde irá cada planta. Así optimizas el espacio y las combinaciones de cultivos."
      ),
      GuideStep(
        title: "3. ¡A Sembrar o Trasplantar!",
        content: "Puedes sembrar directamente en el suelo o, si eres principiante, comprar plantones ya crecidos. Es más fácil y verás resultados antes. Sigue las distancias recomendadas entre plantas.",
        icon: Icons.agriculture_outlined,
        imageUrl: 'https://firebasestorage.googleapis.com/v0/b/garden-app-60c37.firebasestorage.app/o/guias-gallery%2F13.png?alt=media&token=f8c5ccaf-d210-4893-9dec-b5bd4d662999',
      ),
      GuideStep(
        title: "4. El Secreto: Mulching y Riego",
        content: "Cubre el suelo alrededor de tus plantas con una capa de paja, hojas secas o corteza (esto es el 'mulching'). Mantiene la humedad, evita las malas hierbas y protege las raíces.",
        icon: Icons.eco_outlined,
        imageUrl: 'https://firebasestorage.googleapis.com/v0/b/garden-app-60c37.firebasestorage.app/o/guias-gallery%2F14.png?alt=media&token=5ced0322-9437-439d-b1db-4847cae65a3c',
        trick: "Instala un sistema de riego por goteo. Ahorrarás muchísima agua y te asegurarás de que llegue directamente a las raíces, no a las hojas."
      ),
    ],
  );
}