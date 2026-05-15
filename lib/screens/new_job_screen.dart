import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:uuid/uuid.dart';
import '../services/ai_service.dart';
import 'job_detail_screen.dart';

class NewJobScreen extends StatefulWidget {
  const NewJobScreen({super.key});

  @override
  State<NewJobScreen> createState() => _NewJobScreenState();
}

class _NewJobScreenState extends State<NewJobScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  final _textCtrl = TextEditingController();
  final _stt = SpeechToText();

  bool _processing = false;
  bool _sttAvailable = false;
  bool _listening = false;
  String _voiceText = '';
  String _statusMsg = '';

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _initStt();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _textCtrl.dispose();
    super.dispose();
  }

  Future<void> _initStt() async {
    final available = await _stt.initialize(
      onError: (e) => setState(() => _statusMsg = 'Speech error: ${e.errorMsg}'),
    );
    setState(() => _sttAvailable = available);
  }

  Future<void> _toggleListening() async {
    if (_listening) {
      await _stt.stop();
      setState(() => _listening = false);
      return;
    }
    setState(() {
      _listening = true;
      _statusMsg = 'Listening…';
    });
    await _stt.listen(
      onResult: (result) {
        setState(() {
          _voiceText = result.recognizedWords;
          if (result.finalResult) {
            _listening = false;
            _statusMsg = 'Tap mic to continue recording';
          }
        });
      },
      listenFor: const Duration(seconds: 60),
      pauseFor: const Duration(seconds: 4),
      localeId: 'en_US',
    );
  }

  Future<void> _process({required bool fromVoice}) async {
    final raw = fromVoice ? _voiceText : _textCtrl.text.trim();
    if (raw.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter or dictate your field notes first.')),
      );
      return;
    }

    setState(() {
      _processing = true;
      _statusMsg = 'Processing with AI…';
    });

    try {
      final job = await AIService.extractJob(
        rawNotes: raw,
        jobId: const Uuid().v4(),
        fromVoice: fromVoice,
      );
      if (!mounted) return;
      final saved = await Navigator.push<bool>(
        context,
        MaterialPageRoute(builder: (_) => JobDetailScreen(job: job, isNew: true)),
      );
      if (saved == true && mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() => _statusMsg = '');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            backgroundColor: Colors.red.shade700,
            duration: const Duration(seconds: 6),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: cs.surface,
      appBar: AppBar(
        title: const Text('New Job'),
        backgroundColor: cs.surface,
        elevation: 0,
        bottom: TabBar(
          controller: _tabCtrl,
          tabs: const [
            Tab(icon: Icon(Icons.edit_note), text: 'Type Notes'),
            Tab(icon: Icon(Icons.mic), text: 'Voice Input'),
          ],
        ),
      ),
      body: _processing
          ? _ProcessingView(message: _statusMsg)
          : TabBarView(
              controller: _tabCtrl,
              children: [
                _TypeTab(
                  ctrl: _textCtrl,
                  onProcess: () => _process(fromVoice: false),
                ),
                _VoiceTab(
                  available: _sttAvailable,
                  listening: _listening,
                  voiceText: _voiceText,
                  statusMsg: _statusMsg,
                  onToggle: _toggleListening,
                  onClear: () => setState(() {
                    _voiceText = '';
                    _statusMsg = '';
                  }),
                  onProcess: () => _process(fromVoice: true),
                  tt: tt,
                  cs: cs,
                ),
              ],
            ),
    );
  }
}

class _TypeTab extends StatelessWidget {
  final TextEditingController ctrl;
  final VoidCallback onProcess;
  const _TypeTab({required this.ctrl, required this.onProcess});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Expanded(
            child: TextField(
              controller: ctrl,
              maxLines: null,
              expands: true,
              textAlignVertical: TextAlignVertical.top,
              decoration: InputDecoration(
                hintText:
                    'Paste or type your field notes here…\n\nExample:\nInspected roof at 42 Oak Street. Found 3 cracked tiles on the north slope and blocked gutters. Owner present. Recommended immediate tile replacement and gutter cleaning before winter.',
                hintStyle: TextStyle(color: cs.outline.withOpacity(0.6), height: 1.5),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                filled: true,
                fillColor: cs.surfaceContainerLowest,
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onProcess,
              icon: const Icon(Icons.auto_awesome),
              label: const Text('Process with AI'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VoiceTab extends StatelessWidget {
  final bool available;
  final bool listening;
  final String voiceText;
  final String statusMsg;
  final VoidCallback onToggle;
  final VoidCallback onClear;
  final VoidCallback onProcess;
  final TextTheme tt;
  final ColorScheme cs;

  const _VoiceTab({
    required this.available,
    required this.listening,
    required this.voiceText,
    required this.statusMsg,
    required this.onToggle,
    required this.onClear,
    required this.onProcess,
    required this.tt,
    required this.cs,
  });

  @override
  Widget build(BuildContext context) {
    if (!available) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.mic_off, size: 64, color: cs.outline.withOpacity(0.4)),
              const SizedBox(height: 16),
              Text('Voice input unavailable', style: tt.titleMedium?.copyWith(color: cs.outline)),
              const SizedBox(height: 8),
              Text(
                'Microphone permission may be required.\nUse the Type Notes tab instead.',
                style: tt.bodyMedium?.copyWith(color: cs.outline.withOpacity(0.7)),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Mic button
          Center(
            child: GestureDetector(
              onTap: onToggle,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: listening ? Colors.red.shade400 : cs.primaryContainer,
                  boxShadow: listening
                      ? [BoxShadow(color: Colors.red.withOpacity(0.4), blurRadius: 20, spreadRadius: 4)]
                      : [],
                ),
                child: Icon(
                  listening ? Icons.stop : Icons.mic,
                  size: 44,
                  color: listening ? Colors.white : cs.primary,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            listening ? 'Recording… tap to stop' : (voiceText.isEmpty ? 'Tap mic to start' : statusMsg),
            style: tt.bodyMedium?.copyWith(
              color: listening ? Colors.red.shade400 : cs.outline,
              fontWeight: listening ? FontWeight.w600 : null,
            ),
          ),
          const SizedBox(height: 20),

          // Transcript
          Expanded(
            child: voiceText.isEmpty
                ? Center(
                    child: Text(
                      'Your spoken notes will appear here',
                      style: tt.bodyMedium?.copyWith(color: cs.outline.withOpacity(0.5)),
                    ),
                  )
                : Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: cs.outlineVariant),
                    ),
                    child: SingleChildScrollView(
                      child: Text(voiceText, style: tt.bodyMedium?.copyWith(height: 1.5)),
                    ),
                  ),
          ),
          const SizedBox(height: 16),

          if (voiceText.isNotEmpty) ...[
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: onClear,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Clear'),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onProcess,
                    icon: const Icon(Icons.auto_awesome),
                    label: const Text('Process with AI'),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ProcessingView extends StatelessWidget {
  final String message;
  const _ProcessingView({required this.message});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: cs.primary),
            const SizedBox(height: 24),
            Text(message.isEmpty ? 'Processing…' : message,
                style: tt.titleMedium?.copyWith(color: cs.outline)),
            const SizedBox(height: 8),
            Text(
              'Extracting job details with AI',
              style: tt.bodySmall?.copyWith(color: cs.outline.withOpacity(0.6)),
            ),
          ],
        ),
      ),
    );
  }
}
