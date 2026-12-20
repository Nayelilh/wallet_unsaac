import 'package:equatable/equatable.dart';

sealed class AuthFailure extends Equatable {
  const AuthFailure(this.message);
  final String message;

  @override
  List<Object?> get props => [message];
}

class InvalidCredentialsFailure extends AuthFailure {
  const InvalidCredentialsFailure()
      : super('Correo o contraseña incorrectos.');
}

class EmailAlreadyInUseFailure extends AuthFailure {
  const EmailAlreadyInUseFailure()
      : super('Ya existe una cuenta con ese correo.');
}

class WeakPasswordFailure extends AuthFailure {
  const WeakPasswordFailure()
      : super('La contraseña debe tener al menos 6 caracteres.');
}

class InvalidEmailFailure extends AuthFailure {
  const InvalidEmailFailure() : super('El correo no tiene un formato válido.');
}

class ProviderNotEnabledFailure extends AuthFailure {
  const ProviderNotEnabledFailure()
      : super('El acceso con correo no está habilitado.');
}

class NetworkFailure extends AuthFailure {
  const NetworkFailure()
      : super('Sin conexión. Revisa tu internet e inténtalo de nuevo.');
}

class TooManyRequestsFailure extends AuthFailure {
  const TooManyRequestsFailure()
      : super('Demasiados intentos. Espera unos minutos.');
}

class UnknownAuthFailure extends AuthFailure {
  const UnknownAuthFailure([String? message])
      : super(message ?? 'Ocurrió un error inesperado. Inténtalo de nuevo.');
}
