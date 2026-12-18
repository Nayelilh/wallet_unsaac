import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ThemeState extends Equatable {
  const ThemeState(this.mode);

  final ThemeMode mode;

  @override
  List<Object?> get props => [mode];
}

/// Cubit de la Sesion 1 (version minima): flujo simple, sin eventos.
class ThemeCubit extends Cubit<ThemeState> {
  ThemeCubit() : super(const ThemeState(ThemeMode.system));

  void toggle() => emit(
        ThemeState(
          state.mode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark,
        ),
      );

  void useSystemMode() => emit(const ThemeState(ThemeMode.system));
}
