import '../models/subtask.dart';
import 'start_language.dart';

/// Steps that fit any task, for when nobody can suggest some for this one.
const _general = {
  AppLanguage.english: [
    'Write down what done means',
    'Start with the smallest step',
    'Do the work and note what changed',
    'Have someone else check it',
  ],
  AppLanguage.arabic: [
    'كتابة ما يعنيه إنجاز المهمة',
    'البدء بأصغر خطوة',
    'تنفيذ العمل وتدوين ما تغيّر',
    'طلب مراجعة من شخص آخر',
  ],
};

List<String> generalSubtasks(AppLanguage language) => _general[language]!;

/// Whether [subtasks] are the general ones, which the card then says. Read from
/// their texts, so everyone on the board sees it and nothing more is stored.
bool isGeneralList(List<SubTask> subtasks) =>
    subtasks.isNotEmpty && _general.values.any((list) => subtasks.every((s) => list.contains(s.text)));
