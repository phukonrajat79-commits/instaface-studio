import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const InstaFaceApp());

class InstaFaceApp extends StatefulWidget {
  const InstaFaceApp({super.key});

  @override
  State<InstaFaceApp> createState() => _InstaFaceAppState();
}

class _InstaFaceAppState extends State<InstaFaceApp> {
  int _tab = 0;
  bool _dark = false;
  bool _busy = false;
  String _apiKey = '';
  String _defaultTags = '#instaface #creator #instagram';
  String _captionCategory = 'Morning';
  String _captionLanguage = 'English';
  String _captionTopic = '';
  String _captionResult = '';
  String _replyLanguage = 'English';
  String _replyInput = '';
  String _replyResult = '';
  String _commentType = 'Photo';
  String _commentTopic = '';
  String _commentResult = '';

  final _apiController = TextEditingController();
  final _tagsController = TextEditingController();
  final _topicController = TextEditingController();
  final _replyController = TextEditingController();
  final _commentController = TextEditingController();

  static const _categories = [
    'Morning', 'Afternoon', 'Evening', 'Night', 'Motivational', 'Photography', 'Reel',
  ];
  static const _postTypes = ['Photo', 'Reel', 'Travel', 'Greeting', 'Motivational'];
  static const _languages = ['English', 'Assamese'];

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _dark = prefs.getBool('dark_mode') ?? false;
      _apiKey = prefs.getString('gemini_api_key') ?? '';
      _defaultTags = prefs.getString('default_tags') ?? _defaultTags;
      _apiController.text = _apiKey;
      _tagsController.text = _defaultTags;
    });
  }

  Future<void> _savePreference(String key, Object value) async {
    final prefs = await SharedPreferences.getInstance();
    if (value is bool) await prefs.setBool(key, value);
    if (value is String) await prefs.setString(key, value);
  }

  @override
  void dispose() {
    _apiController.dispose();
    _tagsController.dispose();
    _topicController.dispose();
    _replyController.dispose();
    _commentController.dispose();
    super.dispose();
  }

  Future<String?> _askGemini(String prompt) async {
    if (_apiKey.trim().isEmpty) return null;
    final uri = Uri.https(
      'generativelanguage.googleapis.com',
      '/v1beta/models/gemini-2.0-flash:generateContent',
      {'key': _apiKey.trim()},
    );
    final response = await http
        .post(uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'contents': [
                {'parts': [{'text': prompt}]}
              ],
              'generationConfig': {'temperature': 0.8, 'maxOutputTokens': 300}
            }))
        .timeout(const Duration(seconds: 25));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Gemini request failed (${response.statusCode}). Check your API key and connection.');
    }
    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final candidates = json['candidates'] as List<dynamic>?;
    if (candidates == null || candidates.isEmpty) throw Exception('No text was returned. Try again.');
    final content = candidates.first['content'] as Map<String, dynamic>?;
    final parts = content?['parts'] as List<dynamic>?;
    return parts?.map((part) => part['text'] ?? '').join().toString().trim();
  }

  Future<void> _generate(String feature) async {
    setState(() => _busy = true);
    try {
      String result;
      if (feature == 'caption') {
        final topic = _captionTopic.trim().isEmpty ? _captionCategory : _captionTopic.trim();
        final prompt = 'Write 3 original, ready-to-post social media captions for the topic "$topic" in $_captionLanguage. Keep them warm and concise. Add relevant hashtags to each caption. Return plain text only.';
        result = await _askGemini(prompt) ?? _offlineCaption(topic);
        _captionResult = result;
      } else if (feature == 'reply') {
        final prompt = 'Write one kind, polite, natural short reply in $_replyLanguage to this social media comment or DM. Do not invent personal details. Text: ${_replyInput.trim()}';
        result = await _askGemini(prompt) ?? _offlineReply(_replyInput.trim());
        _replyResult = result;
      } else {
        final topic = _commentTopic.trim().isEmpty ? _commentType : _commentTopic.trim();
        final prompt = 'Write 5 natural, friendly short comments for a follower post about "$topic". Avoid spam and hashtags. Return one comment per line.';
        result = await _askGemini(prompt) ?? _offlineComment(topic);
        _commentResult = result;
      }
      if (mounted) setState(() {});
    } catch (error) {
      if (mounted) _showMessage(error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _offlineCaption(String topic) {
    final assamese = _captionLanguage == 'Assamese';
    final lines = assamese
        ? ['নতুন দিন, নতুন আশা ✨', 'সৰু সৰু মুহূৰ্তবোৰেই জীৱন সুন্দৰ কৰে 💛', 'নিজৰ পোহৰেৰে জিলিকি থাকা 🌿']
        : ['A little light, a lot of gratitude ✨', 'Making space for the moments that matter 💛', 'Today looks good on you 🌿'];
    return lines.asMap().entries.map((entry) => '${entry.value}\n\n$topic — ${_hashtags()}').join('\n\n──────────\n\n');
  }

  String _offlineReply(String comment) {
    final assamese = _replyLanguage == 'Assamese';
    final lower = comment.toLowerCase();
    if (assamese) return 'আপোনাৰ মৰম আৰু সুন্দৰ কথাৰ বাবে বহুত ধন্যবাদ! 💛';
    if (lower.contains('congrat')) return 'Thank you so much! I really appreciate your kind words! 🎉';
    if (lower.contains('?')) return 'Thanks for asking! I appreciate you taking the time to share this. 😊';
    return 'Thank you so much for the lovely message! It truly made my day. 💛';
  }

  String _offlineComment(String topic) => [
        'This is such a beautiful ${topic.toLowerCase()} moment ✨',
        'The details here are everything! 💛',
        'Love the feeling and energy in this 🌿',
        'You made this look so effortless 🙌',
        'Absolutely lovely — thanks for sharing this with us! 😊',
      ].join('\n');

  String _hashtags() {
    final tags = _defaultTags.trim();
    return tags.isEmpty ? '#creator #instaface' : tags;
  }

  Future<void> _copy(String text) async {
    if (text.trim().isEmpty) return;
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) _showMessage('Copied to clipboard');
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message), behavior: SnackBarBehavior.floating));
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF6856D8),
      brightness: _dark ? Brightness.dark : Brightness.light,
    );
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'InstaFace Studio',
      theme: ThemeData(useMaterial3: true, colorScheme: colorScheme, inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder())),
      home: Scaffold(
        appBar: AppBar(
          title: const Text('InstaFace Studio', style: TextStyle(fontWeight: FontWeight.w700)),
          actions: [IconButton(tooltip: _dark ? 'Switch to light mode' : 'Switch to dark mode', onPressed: () async { setState(() => _dark = !_dark); await _savePreference('dark_mode', _dark); }, icon: Icon(_dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined))],
        ),
        body: IndexedStack(index: _tab, children: [
          _captionPage(), _replyPage(), _commentPage(), _settingsPage(),
        ]),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (index) => setState(() => _tab = index),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.auto_awesome_outlined), selectedIcon: Icon(Icons.auto_awesome), label: 'Auto Caption'),
            NavigationDestination(icon: Icon(Icons.chat_bubble_outline), selectedIcon: Icon(Icons.chat_bubble), label: 'Auto Reply'),
            NavigationDestination(icon: Icon(Icons.forum_outlined), selectedIcon: Icon(Icons.forum), label: 'Quick Comment'),
            NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: 'Settings'),
          ],
        ),
      ),
    );
  }

  Widget _page(List<Widget> children) => SafeArea(child: ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 28), children: children));

  Widget _intro(String title, String subtitle, IconData icon) => Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          CircleAvatar(radius: 25, child: Icon(icon)),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)), const SizedBox(height: 4), Text(subtitle, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant))]),),
        ]),
      );

  Widget _field(String label, TextEditingController controller, {String? hint, int maxLines = 1}) => TextField(controller: controller, maxLines: maxLines, decoration: InputDecoration(labelText: label, hintText: hint, alignLabelWithHint: maxLines > 1));

  Widget _dropdown(String label, String value, List<String> options, ValueChanged<String?> onChanged) => DropdownButtonFormField<String>(
        value: value,
        decoration: InputDecoration(labelText: label),
        items: options.map((item) => DropdownMenuItem(value: item, child: Text(item))).toList(),
        onChanged: onChanged,
      );

  Widget _generateButton(String label, VoidCallback onPressed) => FilledButton.icon(
        onPressed: _busy ? null : onPressed,
        icon: _busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.auto_awesome),
        label: Text(_busy ? 'Creating…' : label),
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
      );

  Widget _resultCard(String title, String result, {String copyLabel = 'Copy All'}) {
    if (result.isEmpty) return const SizedBox.shrink();
    return Card(
      margin: const EdgeInsets.only(top: 20),
      child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))), TextButton.icon(onPressed: () => _copy(result), icon: const Icon(Icons.copy, size: 18), label: Text(copyLabel))]),
        const SizedBox(height: 10),
        SelectableText(result, style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.5)),
      ])),
    );
  }

  Widget _captionPage() => _page([
        _intro('Auto Caption', 'A little inspiration, ready to post.', Icons.auto_awesome),
        _dropdown('Choose a category', _captionCategory, _categories, (value) => setState(() => _captionCategory = value ?? _captionCategory)),
        const SizedBox(height: 14),
        _field('Or add a short topic', _topicController, hint: 'e.g. sunset walk, new artwork'),
        const SizedBox(height: 14),
        _dropdown('Caption language', _captionLanguage, _languages, (value) => setState(() => _captionLanguage = value ?? _captionLanguage)),
        const SizedBox(height: 18),
        _generateButton('Create captions', () { _captionTopic = _topicController.text; _generate('caption'); }),
        if (_apiKey.isNotEmpty) const Padding(padding: EdgeInsets.only(top: 10), child: Text('Gemini AI is enabled; offline templates are used if no key is set.', textAlign: TextAlign.center)),
        _resultCard('Your captions', _captionResult),
        if (_captionResult.isEmpty) _emptyHint('Your caption ideas will appear here. Works offline, too.'),
      ]);

  Widget _replyPage() => _page([
        _intro('Auto Reply', 'Thoughtful replies in just a tap.', Icons.chat_bubble_outline),
        Text('Quick replies', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          _quickReply('Thank you! 💛'), _quickReply('So kind of you 😊'), _quickReply('Really appreciate it! 🙌'), _quickReply('ধন্যবাদ! 💛'),
        ]),
        const SizedBox(height: 22),
        _dropdown('Reply language', _replyLanguage, _languages, (value) => setState(() => _replyLanguage = value ?? _replyLanguage)),
        const SizedBox(height: 14),
        _field('Paste a comment or DM', _replyController, hint: 'Write or paste the message here…', maxLines: 4),
        const SizedBox(height: 16),
        _generateButton('Write a polite reply', () { _replyInput = _replyController.text; if (_replyInput.trim().isEmpty) { _showMessage('Paste a comment or DM first.'); return; } _generate('reply'); }),
        _resultCard('Suggested reply', _replyResult, copyLabel: 'Copy'),
        if (_replyResult.isEmpty) _emptyHint('A kind, concise reply will show up here.'),
      ]);

  Widget _quickReply(String text) => ActionChip(label: Text(text), onPressed: () => _copy(text));

  Widget _commentPage() => _page([
        _intro('Quick Comment', 'Leave a genuine little note.', Icons.forum_outlined),
        _dropdown('What is the post about?', _commentType, _postTypes, (value) => setState(() => _commentType = value ?? _commentType)),
        const SizedBox(height: 14),
        _field('Or add a keyword', _commentController, hint: 'e.g. mountain sunrise, celebration'),
        const SizedBox(height: 18),
        _generateButton('Generate comments', () { _commentTopic = _commentController.text; _generate('comment'); }),
        _resultCard('Comment ideas', _commentResult, copyLabel: 'Copy All'),
        if (_commentResult.isEmpty) _emptyHint('Pick a post type or keyword to get started.'),
      ]);

  Widget _settingsPage() => _page([
        _intro('Settings', 'Make InstaFace Studio yours.', Icons.tune),
        Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Gemini API key', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          const Text('Optional. Add a key to enable AI-assisted writing. Your key stays in local app preferences.'),
          const SizedBox(height: 14),
          TextField(controller: _apiController, obscureText: true, decoration: const InputDecoration(labelText: 'API key', hintText: 'Paste your Gemini API key')),
          const SizedBox(height: 12),
          FilledButton.tonal(onPressed: () async { _apiKey = _apiController.text.trim(); await _savePreference('gemini_api_key', _apiKey); if (mounted) { setState(() {}); _showMessage(_apiKey.isEmpty ? 'API key removed' : 'API key saved on this device'); } }, child: const Text('Save API key')),
        ]))),
        const SizedBox(height: 16),
        Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Default hashtags', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          const Text('Add the tags you want included in caption ideas.'),
          const SizedBox(height: 14),
          TextField(controller: _tagsController, maxLines: 2, decoration: const InputDecoration(labelText: 'Hashtags', hintText: '#creator #instagram')),
          const SizedBox(height: 12),
          FilledButton.tonal(onPressed: () async { _defaultTags = _tagsController.text.trim(); await _savePreference('default_tags', _defaultTags); if (mounted) { setState(() {}); _showMessage('Default hashtags saved'); } }, child: const Text('Save hashtags')),
        ]))),
        const SizedBox(height: 16),
        Card(child: SwitchListTile(title: const Text('Dark mode'), subtitle: const Text('Use the darker color theme'), value: _dark, onChanged: (value) async { setState(() => _dark = value); await _savePreference('dark_mode', value); })),
        const SizedBox(height: 12),
        const Center(child: Text('অসমীয়া • English • हिन्दी', textDirection: TextDirection.ltr)),
      ]);

  Widget _emptyHint(String text) => Padding(padding: const EdgeInsets.only(top: 28), child: Column(children: [Icon(Icons.auto_awesome, size: 30, color: Theme.of(context).colorScheme.outline), const SizedBox(height: 8), Text(text, textAlign: TextAlign.center, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant))]));
}
