import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/core/network/api_failure.dart';

sealed class ResourceEvent extends Equatable {
  const ResourceEvent();

  @override
  List<Object?> get props => const [];
}

/// Primera consulta o actualización manual.
final class ResourceRequested extends ResourceEvent {
  const ResourceRequested();
}

/// Botón «Reintentar» tras un error.
final class ResourceRetryRequested extends ResourceEvent {
  const ResourceRetryRequested();
}

sealed class ResourceState<T> extends Equatable {
  const ResourceState();

  @override
  List<Object?> get props => const [];
}

final class ResourceInitial<T> extends ResourceState<T> {
  const ResourceInitial();
}

final class ResourceLoading<T> extends ResourceState<T> {
  const ResourceLoading();
}

final class ResourceReady<T> extends ResourceState<T> {
  const ResourceReady(this.data);

  final T data;

  @override
  List<Object?> get props => [data];
}

final class ResourceFailure<T> extends ResourceState<T> {
  const ResourceFailure(this.reason, this.message);

  final ApiFailureReason reason;
  final String message;

  @override
  List<Object?> get props => [reason, message];
}

/// Bloc genérico para un servicio externo. Recibe la función que consulta;
/// no conoce http ni el servicio concreto.
class ResourceBloc<T> extends Bloc<ResourceEvent, ResourceState<T>> {
  ResourceBloc({required this._fetch}) : super(ResourceInitial<T>()) {
    on<ResourceRequested>(_load);
    on<ResourceRetryRequested>(_load);
  }

  final Future<T> Function() _fetch;

  Future<void> _load(
    ResourceEvent event,
    Emitter<ResourceState<T>> emit,
  ) async {
    if (state is ResourceLoading<T>) return; // evita consultas dobles
    emit(ResourceLoading<T>());
    try {
      final data = await _fetch();
      if (emit.isDone) return;
      emit(ResourceReady<T>(data));
    } on ApiException catch (error) {
      if (emit.isDone) return;
      emit(ResourceFailure<T>(error.reason, error.message));
    } on Exception {
      if (emit.isDone) return;
      emit(
        ResourceFailure<T>(
          ApiFailureReason.unexpected,
          ApiFailureReason.unexpected.message,
        ),
      );
    }
  }
}
