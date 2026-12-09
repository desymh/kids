import 'dart:math';

class FisherYatesShuffler {
  static List<T> shuffle<T>(List<T> items, {Random? random}) {
    final result = List<T>.from(items);
    final activeRandom = random ?? Random();
    for (int i = result.length - 1; i > 0; i--) {
      final j = activeRandom.nextInt(i + 1);
      final temp = result[i];
      result[i] = result[j];
      result[j] = temp;
    }
    return result;
  }

  static Map<String, dynamic> generateAdaptiveSession(
    int bab,
    List<Map<String, dynamic>> allQuestions, {
    List<String> wrongQuestionIds = const [],
    Random? random,
  }) {
    final activeRandom = random ?? Random();
    final wrongSet = <String>{};
    wrongSet.addAll(wrongQuestionIds.whereType<String>());

    final selected = <Map<String, dynamic>>[];
    final seenIds = <String>{};

    // Prioritize wrong questions first
    for (final qId in wrongQuestionIds) {
      final question = allQuestions.firstWhere(
        (q) => q['id']?.toString() == qId,
        orElse: () => <String, dynamic>{},
      );
      if (question.isNotEmpty && seenIds.add(qId)) {
        selected.add(Map<String, dynamic>.from(question));
      }
      if (selected.length >= 20) break;
    }

    // Fill remaining from allQuestions shuffled via Fisher-Yates
    final remainingPool = <Map<String, dynamic>>[];
    for (final q in allQuestions) {
      final id = q['id']?.toString().trim() ?? '';
      if (id.isNotEmpty && !seenIds.contains(id)) {
        remainingPool.add(Map<String, dynamic>.from(q));
      }
    }
    final shuffledPool = shuffle<Map<String, dynamic>>(remainingPool,
        random: activeRandom);
    for (final q in shuffledPool) {
      if (selected.length >= 20) break;
      selected.add(q);
    }

    // If still fewer than 20 (small bank), pad by reusing wrong questions
    var padIndex = 0;
    while (selected.length < 20 && wrongQuestionIds.isNotEmpty) {
      final qId = wrongQuestionIds[padIndex % wrongQuestionIds.length];
      final question = allQuestions.firstWhere(
        (q) => q['id']?.toString() == qId,
        orElse: () => <String, dynamic>{},
      );
      if (question.isNotEmpty) {
        selected.add(Map<String, dynamic>.from(question));
      }
      padIndex++;
      if (padIndex > wrongQuestionIds.length * 5) break; // safety
    }

    // Final Fisher-Yates shuffle of the 20 selected questions
    final finalShuffled = shuffle<Map<String, dynamic>>(selected,
        random: activeRandom);

    // Shuffle options (A,B,C,D) per question without losing correct index
    final processed =
        finalShuffled.map((question) => acakSoalDanOpsi(question,
            random: activeRandom)).toList();

    final soalPerjalanan = processed.take(11).toList();
    final soalUjianUstadz = processed.skip(11).take(9).toList();

    return {
      'soalPerjalanan': soalPerjalanan,
      'soalUjianUstadz': soalUjianUstadz,
      'totalSoal': processed.length,
    };
  }

  static Map<String, dynamic> acakSoalDanOpsi(
    Map<String, dynamic> soal, {
    Random? random,
  }) {
    final result = Map<String, dynamic>.from(soal);
    final rawOptions = (result['opsi'] as List)
        .map((option) => option.toString().trim())
        .where((option) => option.isNotEmpty)
        .toList();
    final correctIndex = result['jawabanBenar'] as int;
    if (correctIndex < 0 || correctIndex >= rawOptions.length) {
      throw ArgumentError('Indeks jawaban benar tidak valid.');
    }

    final correctAnswer = rawOptions[correctIndex];
    final options = <String>[];
    for (final option in rawOptions) {
      if (!options.contains(option)) {
        options.add(option);
      }
    }
    if (options.length != 4 || !options.contains(correctAnswer)) {
      throw ArgumentError('Setiap soal harus memiliki 4 opsi unik.');
    }

    final indices = shuffle<int>(List<int>.generate(options.length, (i) => i),
        random: random);
    final shuffledOptions = indices.map((i) => options[i]).toList();
    result['opsi'] = shuffledOptions;
    result['jawabanBenar'] = shuffledOptions.indexOf(correctAnswer);
    return result;
  }

  static List<Map<String, dynamic>> acakDaftarSoal(
    List<Map<String, dynamic>> questions, {
    Random? random,
  }) {
    final activeRandom = random ?? Random();
    final uniqueQuestions = <Map<String, dynamic>>[];
    final seenIds = <String>{};

    for (final question in questions) {
      final id = question['id']?.toString().trim() ??
          question['pertanyaan']?.toString().trim() ??
          '';
      if (id.isNotEmpty && seenIds.add(id)) {
        uniqueQuestions.add(Map<String, dynamic>.from(question));
      }
    }

    final shuffled = shuffle<Map<String, dynamic>>(uniqueQuestions,
        random: activeRandom);
    return shuffled
        .map((question) => acakSoalDanOpsi(question, random: activeRandom))
        .toList();
  }
}