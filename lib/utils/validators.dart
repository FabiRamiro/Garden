// validators.dart
class Validators {
  static String? required(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Este campo es requerido';
    }
    return null;
  }

  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'El correo electrónico es requerido';
    }

    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );

    if (!emailRegex.hasMatch(value.trim())) {
      return 'Ingresa un correo electrónico válido';
    }

    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return 'La contraseña es requerida';
    }

    if (value.length < 6) {
      return 'La contraseña debe tener al menos 6 caracteres';
    }

    return null;
  }

  static String? username(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'El nombre de usuario es requerido';
    }

    if (value.trim().length < 3) {
      return 'El nombre de usuario debe tener al menos 3 caracteres';
    }

    if (value.trim().length > 20) {
      return 'El nombre de usuario no puede tener más de 20 caracteres';
    }

    final usernameRegex = RegExp(r'^[a-zA-Z0-9_]+$');
    if (!usernameRegex.hasMatch(value.trim())) {
      return 'Solo se permiten letras, números y guiones bajos';
    }

    return null;
  }

  static String? phone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null; // Campo opcional
    }

    final phoneRegex = RegExp(r'^\+?[1-9]\d{1,14}$');
    if (!phoneRegex.hasMatch(value.trim())) {
      return 'Ingresa un número de teléfono válido';
    }

    return null;
  }

  static String? minLength(String? value, int minLength) {
    if (value == null || value.trim().isEmpty) {
      return 'Este campo es requerido';
    }

    if (value.trim().length < minLength) {
      return 'Debe tener al menos $minLength caracteres';
    }

    return null;
  }

  static String? maxLength(String? value, int maxLength) {
    if (value == null) return null;

    if (value.trim().length > maxLength) {
      return 'No puede tener más de $maxLength caracteres';
    }

    return null;
  }

  static String? numeric(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Este campo es requerido';
    }

    if (double.tryParse(value.trim()) == null) {
      return 'Ingresa un número válido';
    }

    return null;
  }

  static String? confirmPassword(String? value, String originalPassword) {
    if (value == null || value.isEmpty) {
      return 'Confirma tu contraseña';
    }

    if (value != originalPassword) {
      return 'Las contraseñas no coinciden';
    }

    return null;
  }
}
