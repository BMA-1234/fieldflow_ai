import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/job.dart';

class AIService {
  static const _keyApiKey = 'claude_api_key';
  static const _keyApiBase = 'api_base_url';
  static const _defaultBase = 'https://api.anthropic.com/v1/messages';
  static const _model = 'claude-sonnet-4-6';

  static Future<String?> getApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyApiKey);
  }

  static Future<void> saveApiKey(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyApiKey, key);
  }

  static Future<String> getApiBase() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyApiBase) ?? _defaultBase;
  }

  static Future<void> saveApiBase(String base) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyApiBase, base);
  }

  /// Main: extract structured job data from raw field notes
  static Future<Job> extractJob({
    required String rawNotes,
    required String jobId,
    bool fromVoice = false,
  }) async {
    final key = await getApiKey();
    if (key == null || key.trim().isEmpty) {
      throw Exception('No API key configured. Go to Settings to add your Claude API key.');
    }

    final prompt = '''You are a field service operations assistant. Extract and structure information from the following field notes into JSON.

Return ONLY this exact JSON structure — no markdown, no explanation, no other text:
{
  "title": "Brief job title (max 8 words, e.g. 'Roof Inspection — 42 Oak Street')",
  "location": "Address or location name, or 'Not specified'",
  "job_type": "one of: inspection, repair, installation, maintenance, estimate, other",
  "priority": "one of: urgent, high, normal, low",
  "summary": "2-3 professional sentences summarizing the job",
  "issues_found": ["issue 1", "issue 2"],
  "recommended_actions": ["Action 1: description", "Action 2: description"],
  "follow_up_message": "Professional 3-5 sentence message to send to the client or manager summarizing the visit and next steps"
}

FIELD NOTES:
$rawNotes''';

    final baseUrl = await getApiBase();
    final isOpenRouter = baseUrl.contains('openrouter');

    final headers = {
      'Content-Type': 'application/json',
      if (isOpenRouter) 'Authorization': 'Bearer $key',
      if (!isOpenRouter) 'x-api-key': key,
      if (!isOpenRouter) 'anthropic-version': '2023-06-01',
    };

    final body = jsonEncode({
      'model': _model,
      'max_tokens': 1024,
      'messages': [
        {'role': 'user', 'content': prompt}
      ],
    });

    final response = await http.post(
      Uri.parse(baseUrl),
      headers: headers,
      body: body,
    ).timeout(const Duration(seconds: 30));

    if (response.statusCode != 200) {
      final err = jsonDecode(response.body);
      throw Exception('API error ${response.statusCode}: ${err['error']?['message'] ?? response.body}');
    }

    final data = jsonDecode(response.body);
    final content = data['content'][0]['text'] as String;

    // Parse the JSON from the response
    Map<String, dynamic> parsed;
    try {
      // Strip any accidental markdown code fences
      final clean = content.trim()
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .trim();
      parsed = jsonDecode(clean) as Map<String, dynamic>;
    } catch (e) {
      throw Exception('AI returned invalid JSON. Try again.\n\nResponse: $content');
    }

    List<String> parseList(dynamic v) {
      if (v == null) return [];
      if (v is List) return v.map((e) => e.toString()).toList();
      return [];
    }

    JobPriority parsePriority(String? s) {
      switch (s?.toLowerCase()) {
        case 'urgent': return JobPriority.urgent;
        case 'high':   return JobPriority.high;
        case 'low':    return JobPriority.low;
        default:       return JobPriority.normal;
      }
    }

    JobType parseJobType(String? s) {
      switch (s?.toLowerCase()) {
        case 'inspection':    return JobType.inspection;
        case 'repair':        return JobType.repair;
        case 'installation':  return JobType.installation;
        case 'maintenance':   return JobType.maintenance;
        case 'estimate':      return JobType.estimate;
        default:              return JobType.other;
      }
    }

    return Job(
      id: jobId,
      rawInput: rawNotes,
      title: parsed['title'] as String? ?? 'Field Job',
      location: parsed['location'] as String? ?? 'Not specified',
      summary: parsed['summary'] as String? ?? '',
      issuesFound: parseList(parsed['issues_found']),
      recommendedActions: parseList(parsed['recommended_actions']),
      followUpMessage: parsed['follow_up_message'] as String? ?? '',
      priority: parsePriority(parsed['priority'] as String?),
      status: JobStatus.processed,
      jobType: parseJobType(parsed['job_type'] as String?),
      createdAt: DateTime.now(),
      fromVoice: fromVoice,
    );
  }

  /// Regenerate only the follow-up message with a different tone
  static Future<String> regenerateFollowUp({
    required Job job,
    required String tone, // 'professional', 'friendly', 'brief'
  }) async {
    final key = await getApiKey();
    if (key == null || key.trim().isEmpty) {
      throw Exception('No API key configured.');
    }

    final prompt = '''Write a $tone follow-up message for this field service job.

Job: ${job.title}
Location: ${job.location}
Summary: ${job.summary}
Issues found: ${job.issuesFound.join(', ')}
Recommended actions: ${job.recommendedActions.join('; ')}

Return ONLY the message text, no subject line, no explanation.''';

    final baseUrl = await getApiBase();
    final isOpenRouter = baseUrl.contains('openrouter');

    final headers = {
      'Content-Type': 'application/json',
      if (isOpenRouter) 'Authorization': 'Bearer $key',
      if (!isOpenRouter) 'x-api-key': key,
      if (!isOpenRouter) 'anthropic-version': '2023-06-01',
    };

    final response = await http.post(
      Uri.parse(baseUrl),
      headers: {'Content-Type': 'application/json', ...headers},
      body: jsonEncode({
        'model': _model,
        'max_tokens': 400,
        'messages': [
          {'role': 'user', 'content': prompt}
        ],
      }),
    ).timeout(const Duration(seconds: 30));

    if (response.statusCode != 200) throw Exception('API error ${response.statusCode}');
    final data = jsonDecode(response.body);
    return data['content'][0]['text'] as String;
  }
}
