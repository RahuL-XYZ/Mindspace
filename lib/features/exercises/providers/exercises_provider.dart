import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_strings.dart';

class ExercisesState {
  const ExercisesState({this.promptIndex = 0});

  final int promptIndex;

  String get currentPrompt =>
      AppStrings.reflectionPrompts[promptIndex % AppStrings.reflectionPrompts.length];

  ExercisesState copyWith({int? promptIndex}) {
    return ExercisesState(promptIndex: promptIndex ?? this.promptIndex);
  }
}

class ExercisesNotifier extends Notifier<ExercisesState> {
  @override
  ExercisesState build() => const ExercisesState();

  void nextPrompt() {
    state = state.copyWith(
      promptIndex:
          (state.promptIndex + 1) % AppStrings.reflectionPrompts.length,
    );
  }
}

final exercisesProvider = NotifierProvider<ExercisesNotifier, ExercisesState>(
  ExercisesNotifier.new,
);
