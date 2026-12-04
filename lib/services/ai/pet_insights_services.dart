
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../data/event.dart';

class PetInsightsResult {
  final Map<String, int> activityCounts;
  final int totalEvents;
  final String summary;

  const PetInsightsResult({
    required this.activityCounts,
    required this.totalEvents,
    required this.summary,
  });
}

class PetInsightsService {
  Future<PetInsightsResult> generateInsights({
    required String petId,
    required String petName,
  }) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('Please sign in first.');
    }

    final now = DateTime.now();
    final start = now.subtract(const Duration(days: 7));

    // 1. Load the user's event records.
    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('events')
        .where('petId', isEqualTo: petId)
        .get();

    // 2. Keep records dated within the last 7 days.
    final events = snapshot.docs.map((doc) {
      final data = doc.data();
      data['id'] = doc.id;
      return Event.fromMap(data);
    }).where((event) {
      return !event.time.isBefore(start) &&
          !event.time.isAfter(now);
    }).toList();
    
    final activityCounts = <String, int>{};
    final dailyCounts = <String, Map<String, int>>{};

    for (final event in events) {
      final type = event.type.trim().toLowerCase();

      if (type.isEmpty) continue;

      // Overall activity counts
      activityCounts[type] =
          (activityCounts[type] ?? 0) + 1;

      // Group activities by date
      final date = [
        event.time.year.toString().padLeft(4, '0'),
        event.time.month.toString().padLeft(2, '0'),
        event.time.day.toString().padLeft(2, '0'),
      ].join('-');

      final dayCounts = dailyCounts.putIfAbsent(
        date,
        () => <String, int>{},
      );

      dayCounts[type] =
          (dayCounts[type] ?? 0) + 1;
    }

    // Skip Gemini if there are no events.
    if (events.isEmpty) {
      return const PetInsightsResult(
        activityCounts: {},
        totalEvents: 0,
        summary:
            'No activity records were found during the '
            'last 7 days. Add some events to get insights.',
      );
    }

    // Overall statistics
    final statistics = activityCounts.entries
        .map((entry) => '${entry.key}: ${entry.value}')
        .join('\n');

    // Daily statistics in chronological order
    final sortedDays = dailyCounts.keys.toList()..sort();

    final dailyStatistics = sortedDays.map((day) {
      final activities = dailyCounts[day]!.entries
          .map((entry) => '${entry.key}: ${entry.value}')
          .join(', ');

      return '$day: $activities';
    }).join('\n');

    // No need to call Gemini when there are no records
    if (events.isEmpty) {
      return const PetInsightsResult(
        activityCounts: {},
        totalEvents: 0,
        summary:
            'No activity records were found for the '
            'last 7 days. Add some events to get insights.',
      );
    }
    
    final prompt = '''
    You are FurMate Insights, a friendly and
    trustworthy pet-care assistant.

    Create a personalized weekly pet-care report
    using ONLY the supplied records.

    PET INFORMATION
    Name: $petName
    Reporting period: Last 7 days
    Total recorded events: ${events.length}

    ACTIVITY SUMMARY
    $statistics

    DAILY ACTIVITY BREAKDOWN
    $dailyStatistics

    IMPORTANT CONTEXT
    - Events may represent scheduled activities rather
      than confirmed completed activities.
    - Missing records do not mean that an activity
      did not happen.
    - Dates without records are not included.

    ANALYSIS INSTRUCTIONS
    1. Accurately summarize the recorded activities.
    2. Use the daily breakdown to identify meaningful
      recording patterns when supported by the data.
    3. Explain whether records appear across multiple
      days or are concentrated on certain dates.
    4. Do not assume that more recorded activities
      necessarily indicate better pet care.
    5. Do not assume missing activity records indicate
      neglect, poor health, or an unhealthy routine.
    6. Do not invent medical conditions, symptoms,
      food intake, or veterinary visits.
    7. Provide at most two practical suggestions
      based on the available records.
    8. If the data is limited, explain that the
      observations may be incomplete.
    9. Do not give veterinary diagnoses.
    10. Avoid unsupported breed-specific or
        species-specific recommendations.

    OUTPUT FORMAT

    Weekly Overview:
    A short summary of the recorded activities.
    Include the relevant counts.

    Routine Observations:
    One or two useful observations supported by
    the daily records.

    Suggestions:
    One or two practical, achievable improvements
    to activity logging or daily routines.

    STYLE
    - Friendly, natural, and encouraging.
    - Address the pet by name.
    - Avoid unnecessary repetition.
    - Avoid alarmist or judgmental language.
    - No Markdown tables.
    - Maximum 150 words.
    '''.trim();

    // 5. Generate the AI summary.
    final model = FirebaseAI.googleAI().generativeModel(
      model: 'gemini-3.5-flash-lite',
    );

    final response = await model.generateContent([
      Content.text(prompt),
    ]);

    return PetInsightsResult(
      activityCounts: activityCounts,
      totalEvents: events.length,
      summary: response.text?.trim().isNotEmpty == true
          ? response.text!.trim()
          : 'No AI summary was generated.',
    );
  }
}
