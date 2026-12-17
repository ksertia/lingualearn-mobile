// Contenu du mode "Standard" : l'apprenant ne choisit pas de thème, le
// contenu lui est poussé session par session. En attendant le web service,
// ces objets sont construits à partir de données moquées
// (voir StandardContentService).

// 'vocabulary' : un mot + sa traduction (+ exemple facultatif)
// 'phrase'     : une expression complète + traduction
// 'quiz'       : question à choix multiple sur ce qui vient d'être vu
// 'translate'  : « Traduis cette phrase » — l'apprenant reconstruit la
//                traduction en touchant des mots dans une banque de mots
enum StandardItemType { vocabulary, phrase, quiz, translate }

// Exercices notés (comptent dans le score de fin de session).
extension StandardItemTypeX on StandardItemType {
  bool get isExercise =>
      this == StandardItemType.quiz || this == StandardItemType.translate;
}

class StandardItem {
  final String id;
  final StandardItemType type;
  // vocabulary / phrase
  final String? term;
  final String? translation;
  final String? example;
  final String? exampleTranslation;
  // Enregistrement de la forme en langue cible : aucune voix de synthèse ne
  // sait prononcer les langues locales, il faut donc un vrai audio.
  final String? audioUrl;
  // quiz
  final String? question;
  final List<String> options;
  final int? answerIndex;
  // translate
  final String? sentence; // phrase à traduire
  final List<String> answerWords; // bonne traduction, mot par mot, dans l'ordre
  final List<String> distractors; // mots pièges ajoutés à la banque
  // true : phrase en français → réponse en langue cible ;
  // false : phrase en langue cible → réponse en français.
  final bool fromFrench;

  const StandardItem({
    required this.id,
    required this.type,
    this.term,
    this.translation,
    this.example,
    this.exampleTranslation,
    this.audioUrl,
    this.question,
    this.options = const [],
    this.answerIndex,
    this.sentence,
    this.answerWords = const [],
    this.distractors = const [],
    this.fromFrench = false,
  });

  factory StandardItem.fromJson(Map<String, dynamic> json) {
    final rawType = json['type']?.toString() ?? '';
    return StandardItem(
      id: json['id']?.toString() ?? '',
      type: StandardItemType.values.firstWhere(
        (t) => t.name == rawType,
        orElse: () => StandardItemType.vocabulary,
      ),
      term: json['term']?.toString(),
      translation: json['translation']?.toString(),
      example: json['example']?.toString(),
      exampleTranslation: json['exampleTranslation']?.toString(),
      audioUrl: json['audioUrl']?.toString(),
      question: json['question']?.toString(),
      options: (json['options'] as List?)?.map((e) => e.toString()).toList() ??
          const [],
      answerIndex: json['answerIndex'] is int
          ? json['answerIndex'] as int
          : int.tryParse('${json['answerIndex']}'),
      sentence: json['sentence']?.toString(),
      answerWords:
          (json['answerWords'] as List?)?.map((e) => e.toString()).toList() ??
              const [],
      distractors:
          (json['distractors'] as List?)?.map((e) => e.toString()).toList() ??
              const [],
      fromFrench: json['fromFrench'] == true,
    );
  }
}

// Une session = une petite capsule de contenu (quelques cartes puis un quiz).
class StandardSession {
  final String id;
  final String title;
  final int estimatedMinutes;
  final List<StandardItem> items;

  const StandardSession({
    required this.id,
    required this.title,
    required this.estimatedMinutes,
    required this.items,
  });

  // Nombre d'exercices notés (quiz + traductions).
  int get quizCount => items.where((i) => i.type.isExercise).length;

  factory StandardSession.fromJson(Map<String, dynamic> json) {
    return StandardSession(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      estimatedMinutes: json['estimatedMinutes'] is int
          ? json['estimatedMinutes'] as int
          : int.tryParse('${json['estimatedMinutes']}') ?? 3,
      items: (json['items'] as List? ?? [])
          .map((e) => StandardItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }
}
