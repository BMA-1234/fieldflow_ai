import 'package:flutter/material.dart';
import '../services/ai_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _keyCtrl = TextEditingController();
  final _baseCtrl = TextEditingController();
  bool _obscureKey = true;
  bool _saving = false;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _keyCtrl.dispose();
    _baseCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final key = await AIService.getApiKey();
    final base = await AIService.getApiBase();
    setState(() {
      _keyCtrl.text = key ?? '';
      _baseCtrl.text = base;
      _loaded = true;
    });
  }

  Future<void> _save() async {
    final key = _keyCtrl.text.trim();
    final base = _baseCtrl.text.trim();
    if (key.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('API key cannot be empty')),
      );
      return;
    }
    setState(() => _saving = true);
    await AIService.saveApiKey(key);
    await AIService.saveApiBase(
        base.isEmpty ? 'https://api.anthropic.com/v1/messages' : base);
    setState(() => _saving = false);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Settings saved')),
      );
    }
  }

  void _useOpenRouter() {
    _baseCtrl.text = 'https://openrouter.ai/api/v1/chat/completions';
    setState(() {});
  }

  void _useAnthropic() {
    _baseCtrl.text = 'https://api.anthropic.com/v1/messages';
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: cs.surface,
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: cs.surface,
        elevation: 0,
      ),
      body: _loaded
          ? ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // API Key section
                _SectionTitle(label: 'Claude API Key', cs: cs, tt: tt),
                const SizedBox(height: 8),
                Card(
                  elevation: 0,
                  color: cs.surfaceContainerLowest,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          controller: _keyCtrl,
                          obscureText: _obscureKey,
                          decoration: InputDecoration(
                            labelText: 'API Key',
                            hintText: 'sk-ant-…',
                            border: const OutlineInputBorder(),
                            suffixIcon: IconButton(
                              icon: Icon(_obscureKey ? Icons.visibility : Icons.visibility_off),
                              onPressed: () => setState(() => _obscureKey = !_obscureKey),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Get your key at console.anthropic.com or openrouter.ai',
                          style: tt.bodySmall?.copyWith(color: cs.outline),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // API Base URL
                _SectionTitle(label: 'API Endpoint', cs: cs, tt: tt),
                const SizedBox(height: 8),
                Card(
                  elevation: 0,
                  color: cs.surfaceContainerLowest,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          controller: _baseCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Base URL',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Text('Quick select: ', style: tt.labelSmall?.copyWith(color: cs.outline)),
                            const SizedBox(width: 6),
                            ActionChip(
                              label: const Text('Anthropic'),
                              onPressed: _useAnthropic,
                              visualDensity: VisualDensity.compact,
                            ),
                            const SizedBox(width: 6),
                            ActionChip(
                              label: const Text('OpenRouter'),
                              onPressed: _useOpenRouter,
                              visualDensity: VisualDensity.compact,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 28),

                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: _saving
                        ? const SizedBox(
                            width: 18, height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Text(_saving ? 'Saving…' : 'Save Settings'),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                const SizedBox(height: 32),

                // About
                _SectionTitle(label: 'About', cs: cs, tt: tt),
                const SizedBox(height: 8),
                Card(
                  elevation: 0,
                  color: cs.surfaceContainerLowest,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _AboutRow(label: 'App', value: 'FieldFlow AI', tt: tt, cs: cs),
                        _AboutRow(label: 'Version', value: '1.0.0', tt: tt, cs: cs),
                        _AboutRow(label: 'Model', value: 'claude-sonnet-4-6', tt: tt, cs: cs),
                        _AboutRow(label: 'Storage', value: 'Local SQLite', tt: tt, cs: cs),
                      ],
                    ),
                  ),
                ),
              ],
            )
          : const Center(child: CircularProgressIndicator()),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String label;
  final ColorScheme cs;
  final TextTheme tt;
  const _SectionTitle({required this.label, required this.cs, required this.tt});

  @override
  Widget build(BuildContext context) {
    return Text(
      label.toUpperCase(),
      style: tt.labelSmall?.copyWith(
        color: cs.primary,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.2,
      ),
    );
  }
}

class _AboutRow extends StatelessWidget {
  final String label;
  final String value;
  final TextTheme tt;
  final ColorScheme cs;
  const _AboutRow({required this.label, required this.value, required this.tt, required this.cs});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(
            width: 80,
            child: Text(label, style: tt.bodySmall?.copyWith(color: cs.outline)),
          ),
          Text(value, style: tt.bodySmall?.copyWith(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
