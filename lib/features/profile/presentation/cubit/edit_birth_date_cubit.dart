import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../domain/usecases/profile_use_cases.dart';

class EditBirthDateState extends Equatable {
  const EditBirthDateState({
    required this.date,
    this.busy = false,
    this.saved = false,
    this.failure,
  });

  /// The day the picker shows.
  final DateTime date;
  final bool busy;
  final bool saved;
  final Failure? failure;

  EditBirthDateState copyWith({
    DateTime? date,
    bool? busy,
    bool? saved,
    Failure? Function()? failure,
  }) => EditBirthDateState(
    date: date ?? this.date,
    busy: busy ?? this.busy,
    saved: saved ?? this.saved,
    failure: failure != null ? failure() : this.failure,
  );

  @override
  List<Object?> get props => [date, busy, saved, failure];
}

/// Changing the birth date: the customer spins a date picker, then saves.
class EditBirthDateCubit extends Cubit<EditBirthDateState> {
  EditBirthDateCubit({
    required DateTime? current,
    required DateTime today,
    required UpdateBirthDate updateBirthDate,
  }) : _current = current,
       _updateBirthDate = updateBirthDate,
       maximum = DateTime(today.year, today.month, today.day),
       super(EditBirthDateState(date: current ?? _fallback(today)));

  /// A grown-up's year, so the wheel does not start at today.
  static DateTime _fallback(DateTime today) => DateTime(today.year - 25, 1, 1);

  final DateTime? _current;
  final UpdateBirthDate _updateBirthDate;

  /// Nobody is born after today.
  final DateTime maximum;

  /// The earliest day the picker offers.
  static final DateTime minimum = DateTime(1900);

  void dateChanged(DateTime value) {
    final day = DateTime(value.year, value.month, value.day);
    emit(state.copyWith(date: day, failure: () => null));
  }

  Future<void> save() async {
    if (state.busy) return;
    if (_current == state.date) {
      emit(state.copyWith(saved: true));
      return;
    }
    emit(state.copyWith(busy: true, failure: () => null));
    final result = await _updateBirthDate(state.date);
    if (isClosed) return;
    result.when(
      success: (_) => emit(state.copyWith(busy: false, saved: true)),
      failure: (f) => emit(state.copyWith(busy: false, failure: () => f)),
    );
  }
}
