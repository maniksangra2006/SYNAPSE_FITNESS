import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/neu_widgets.dart';
import '../providers/ai_provider.dart';

class AiCoachScreen extends ConsumerStatefulWidget {
  final int initialTab;
  const AiCoachScreen({super.key, this.initialTab = 0});

  @override
  ConsumerState<AiCoachScreen> createState() => _AiCoachScreenState();
}

class _AiCoachScreenState extends ConsumerState<AiCoachScreen> {
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      initialIndex: widget.initialTab,
      child: Scaffold(
        backgroundColor: AppTheme.darkBg,
        appBar: AppBar(
          title: Text(
            'AGENTIC AI HUB',
            style: GoogleFonts.orbitron(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.5,
            ),
          ),
          bottom: TabBar(
            isScrollable: true,
            indicatorColor: AppTheme.neonGreen,
            labelColor: AppTheme.neonGreen,
            unselectedLabelColor: AppTheme.textMuted,
            labelStyle: GoogleFonts.orbitron(fontWeight: FontWeight.bold, fontSize: 11),
            tabs: const [
              Tab(text: 'AGENT CHAT'),
              Tab(text: 'WORKOUT PLANNER'),
              Tab(text: 'PROGRESS COACH'),
              Tab(text: 'FITNESS RAG'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _AgentChatTab(),
            _WorkoutPlannerTab(),
            _ProgressCoachTab(),
            _FitnessRagTab(),
          ],
        ),
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// TAB 1: PHASE 7 ORCHESTRATOR CHAT WITH CONVERSATION HISTORY
// ═════════════════════════════════════════════════════════════════════════════

class _AgentChatTab extends ConsumerStatefulWidget {
  const _AgentChatTab();

  @override
  ConsumerState<_AgentChatTab> createState() => _AgentChatTabState();
}

class _AgentChatTabState extends ConsumerState<_AgentChatTab> {
  final TextEditingController _msgController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  List<Map<String, dynamic>> _messages = [];
  bool _isSending = false;
  bool _loadingHistory = true;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  @override
  void dispose() {
    _msgController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    try {
      final hist = await ref.read(aiRepositoryProvider).getConversationHistory();
      if (mounted) {
        setState(() {
          _messages = hist;
          _loadingHistory = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingHistory = false);
    }
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _msgController.text).trim();
    if (text.isEmpty || _isSending) return;
    if (preset == null) _msgController.clear();

    setState(() {
      _messages.add({'role': 'user', 'content': text});
      _isSending = true;
    });

    try {
      final res = await ref.read(aiRepositoryProvider).sendOrchestratorMessage(text);
      if (mounted) {
        setState(() {
          _messages.add({
            'role': 'assistant',
            'content': res['reply'] ?? '',
            'agentUsed': res['agentUsed'],
            'references': res['references'] ?? [],
          });
          _isSending = false;
        });
        Future.delayed(const Duration(milliseconds: 100), () {
          if (_scrollController.hasClients) {
            _scrollController.animateTo(
              _scrollController.position.maxScrollExtent,
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
            );
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _messages.add({'role': 'assistant', 'content': 'Error: $e', 'agentUsed': 'System'});
          _isSending = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _QuickChip(label: 'Analyze my progress', onTap: () => _send('Analyze my weekly workout progress')),
                const SizedBox(width: 8),
                _QuickChip(label: 'Build chest workout plan', onTap: () => _send('Create a chest workout plan')),
                const SizedBox(width: 8),
                _QuickChip(label: 'Today calories & protein?', onTap: () => _send('How many calories and protein today?')),
                const SizedBox(width: 8),
                _QuickChip(label: 'Fix squat forward lean', onTap: () => _send('How do I fix forward lean in squats?')),
              ],
            ),
          ),
        ),
        Expanded(
          child: _loadingHistory
              ? const Center(child: CircularProgressIndicator(color: AppTheme.neonGreen))
              : _messages.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: NeuContainer(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.hub_outlined, color: AppTheme.neonGreen, size: 42),
                              const SizedBox(height: 12),
                              Text(
                                'LANGGRAPH COORDINATOR READY',
                                style: GoogleFonts.orbitron(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Ask anything about workout plans, progress plateaus, nutrition targets, or exercise science.',
                                style: GoogleFonts.rajdhani(color: AppTheme.textMuted, fontSize: 15),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  : ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.all(16),
                      itemCount: _messages.length,
                      itemBuilder: (context, idx) {
                        final m = _messages[idx];
                        final isUser = m['role'] == 'user';
                        final agent = m['agentUsed']?.toString();
                        final refs = (m['references'] is List) ? (m['references'] as List) : [];
                        return Align(
                          alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: NeuContainer(
                              padding: const EdgeInsets.all(14),
                              borderRadius: 16,
                              isConcave: isUser,
                              accentColor: isUser ? AppTheme.neonGreen.withValues(alpha: 0.5) : null,
                              width: MediaQuery.of(context).size.width * 0.84,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (!isUser && agent != null) ...[
                                    Text(
                                      agent.toUpperCase(),
                                      style: GoogleFonts.orbitron(
                                        color: AppTheme.neonGreen,
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 1.2,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                  ],
                                  Text(
                                    (m['content'] ?? '').toString(),
                                    style: GoogleFonts.rajdhani(
                                      color: Colors.white,
                                      fontSize: 15.5,
                                      height: 1.4,
                                    ),
                                  ),
                                  if (refs.isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    ...refs.take(2).map((r) => Text(
                                          '• ${(r as Map)['title']} (${r['source']})',
                                          style: GoogleFonts.rajdhani(color: AppTheme.neonGreen, fontSize: 12),
                                        )),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
          child: Row(
            children: [
              Expanded(
                child: NeuTextField(
                  controller: _msgController,
                  hint: 'Ask Synapse Agent...',
                  icon: Icons.psychology,
                  onSubmitted: (_) => _send(),
                ),
              ),
              const SizedBox(width: 12),
              NeuIconButton(
                icon: _isSending ? Icons.hourglass_top : Icons.send_rounded,
                onTap: _send,
                size: 50,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _QuickChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _QuickChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: NeuContainer(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        borderRadius: 20,
        depth: 3,
        accentColor: AppTheme.neonGreen,
        child: Text(
          label,
          style: GoogleFonts.rajdhani(color: AppTheme.neonGreen, fontWeight: FontWeight.bold, fontSize: 13),
        ),
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// TAB 2: PHASE 2 WORKOUT PLANNING AGENT + HUMAN-IN-THE-LOOP APPROVAL
// ═════════════════════════════════════════════════════════════════════════════

class _WorkoutPlannerTab extends ConsumerStatefulWidget {
  const _WorkoutPlannerTab();

  @override
  ConsumerState<_WorkoutPlannerTab> createState() => _WorkoutPlannerTabState();
}

class _WorkoutPlannerTabState extends ConsumerState<_WorkoutPlannerTab> {
  bool _isLoading = false;
  bool _isSubmittingDecision = false;
  Map<String, dynamic>? _agentResponse;
  String? _error;
  String? _approvalBanner;
  int _selectedRating = 5;
  final TextEditingController _focusController = TextEditingController(text: 'Full Program');

  @override
  void dispose() {
    _focusController.dispose();
    super.dispose();
  }

  Future<void> _generatePlan() async {
    setState(() {
      _isLoading = true;
      _error = null;
      _approvalBanner = null;
    });
    try {
      final res = await ref.read(aiRepositoryProvider).runWorkoutPlanningAgent(_focusController.text.trim());
      if (mounted) {
        setState(() {
          _agentResponse = res;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _decide(String decision) async {
    final planId = _agentResponse?['planId']?.toString();
    if (planId == null) return;
    setState(() => _isSubmittingDecision = true);
    try {
      await ref.read(aiRepositoryProvider).approveWorkoutPlan(
        planId,
        decision: decision,
        feedbackScore: _selectedRating,
        feedbackNotes: decision == 'APPROVED' ? 'Approved via mobile hub' : 'Rejected draft',
      );
      if (mounted) {
        setState(() {
          _agentResponse!['approvalStatus'] = decision;
          _agentResponse!['requiresApproval'] = false;
          _approvalBanner = decision == 'APPROVED'
              ? 'Plan approved and saved as active program in database!'
              : 'Draft rejected. Adjust your focus or profile and regenerate.';
          _isSubmittingDecision = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isSubmittingDecision = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final plan = _agentResponse?['plan'] as Map<String, dynamic>?;
    final requiresApproval = _agentResponse?['requiresApproval'] == true;
    final validation = plan?['validation'] as Map<String, dynamic>?;
    final days = (plan?['days'] as List?) ?? [];
    final tools = (_agentResponse?['toolCalls'] as List?) ?? [];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          NeuContainer(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'AGENTIC WORKFLOW',
                  style: GoogleFonts.orbitron(color: AppTheme.neonGreen, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.5),
                ),
                const SizedBox(height: 6),
                Text(
                  'Uses your Goal, Equipment & Workout History tools -> Validates Safety -> Awaits Your Approval before saving.',
                  style: GoogleFonts.rajdhani(color: AppTheme.textMuted, fontSize: 15),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          NeuTextField(
            controller: _focusController,
            label: 'TARGET FOCUS / SPLIT',
            hint: 'e.g. Chest, Legs, Upper Push, Full Program',
            icon: Icons.fitness_center,
          ),
          const SizedBox(height: 18),
          NeuButton(
            isAccentFilled: true,
            height: 52,
            onTap: _isLoading ? null : _generatePlan,
            child: _isLoading
                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2.5))
                : Text(
                    'RUN PLANNING AGENT',
                    style: GoogleFonts.orbitron(color: Colors.black, fontWeight: FontWeight.bold, letterSpacing: 1.2),
                  ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 14),
            Text(_error!, style: const TextStyle(color: Colors.redAccent)),
          ],
          if (_approvalBanner != null) ...[
            const SizedBox(height: 16),
            NeuContainer(
              padding: const EdgeInsets.all(14),
              accentColor: AppTheme.neonGreen,
              child: Row(
                children: [
                  const Icon(Icons.verified, color: AppTheme.neonGreen),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(_approvalBanner!, style: GoogleFonts.rajdhani(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
          ],
          if (plan != null) ...[
            const SizedBox(height: 22),
            NeuContainer(
              padding: const EdgeInsets.all(18),
              accentColor: AppTheme.neonGreen,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          (plan['planName'] ?? 'WORKOUT PLAN').toString().toUpperCase(),
                          style: GoogleFonts.orbitron(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: (requiresApproval ? Colors.amber : AppTheme.neonGreen).withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          (_agentResponse?['approvalStatus'] ?? 'DRAFT').toString(),
                          style: GoogleFonts.orbitron(
                            color: requiresApproval ? Colors.amberAccent : AppTheme.neonGreen,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    (plan['rationale'] ?? '').toString(),
                    style: GoogleFonts.rajdhani(color: AppTheme.textMuted, fontSize: 14.5),
                  ),
                  if (validation != null) ...[
                    const SizedBox(height: 12),
                    NeuContainer(
                      isConcave: true,
                      padding: const EdgeInsets.all(12),
                      borderRadius: 12,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _MiniStat('SETS/WK', '${validation['weeklySetCount']}'),
                          _MiniStat('VOLUME', '${validation['estimatedWeeklyVolume']}'),
                          _MiniStat('VALIDATED', validation['isValid'] == true ? 'PASS' : 'CHECK'),
                        ],
                      ),
                    ),
                  ],
                  if (tools.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      'Tools executed: ${tools.join(' -> ')}',
                      style: GoogleFonts.rajdhani(color: AppTheme.neonGreen, fontSize: 12),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            ...days.map((d) {
              final day = d as Map<String, dynamic>;
              final exercises = (day['exercises'] as List?) ?? [];
              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: NeuContainer(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${day['dayLabel']} — ${day['focus']}',
                        style: GoogleFonts.orbitron(color: AppTheme.neonGreen, fontSize: 13, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${day['totalSets']} sets • ~${day['estimatedDurationMinutes']} min • Est. vol ${day['estimatedVolumeScore']}',
                        style: GoogleFonts.rajdhani(color: AppTheme.textMuted, fontSize: 13),
                      ),
                      const SizedBox(height: 10),
                      ...exercises.map((e) {
                        final ex = e as Map<String, dynamic>;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: NeuContainer(
                            isConcave: true,
                            padding: const EdgeInsets.all(12),
                            borderRadius: 12,
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(ex['name'].toString(), style: GoogleFonts.rajdhani(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                                      Text('${ex['primaryMuscle']} • ${ex['equipment']}', style: GoogleFonts.rajdhani(color: AppTheme.textMuted, fontSize: 13)),
                                    ],
                                  ),
                                ),
                                Text(
                                  '${ex['sets']}x${ex['reps']}',
                                  style: GoogleFonts.orbitron(color: AppTheme.neonGreen, fontSize: 13, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              );
            }),
            if (requiresApproval) ...[
              NeuContainer(
                padding: const EdgeInsets.all(16),
                accentColor: Colors.amberAccent,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'HUMAN APPROVAL REQUIRED',
                      style: GoogleFonts.orbitron(color: Colors.amberAccent, fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text('Plan Rating:', style: GoogleFonts.rajdhani(color: Colors.white, fontSize: 14)),
                        const SizedBox(width: 8),
                        ...List.generate(
                          5,
                          (i) => GestureDetector(
                            onTap: () => setState(() => _selectedRating = i + 1),
                            child: Icon(
                              i < _selectedRating ? Icons.star : Icons.star_border,
                              color: AppTheme.neonGreen,
                              size: 22,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: NeuButton(
                            accentColor: Colors.redAccent,
                            onTap: _isSubmittingDecision ? null : () => _decide('REJECTED'),
                            child: Text('REJECT', style: GoogleFonts.orbitron(color: Colors.redAccent, fontSize: 12, fontWeight: FontWeight.bold)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: NeuButton(
                            isAccentFilled: true,
                            onTap: _isSubmittingDecision ? null : () => _decide('APPROVED'),
                            child: Text('APPROVE & SAVE', style: GoogleFonts.orbitron(color: Colors.black, fontSize: 12, fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  const _MiniStat(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: GoogleFonts.orbitron(color: AppTheme.neonGreen, fontSize: 14, fontWeight: FontWeight.bold)),
        Text(label, style: GoogleFonts.rajdhani(color: AppTheme.textMuted, fontSize: 11)),
      ],
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// TAB 3: PHASE 3 PROGRESS ANALYSIS AGENT
// ═════════════════════════════════════════════════════════════════════════════

class _ProgressCoachTab extends ConsumerStatefulWidget {
  const _ProgressCoachTab();

  @override
  ConsumerState<_ProgressCoachTab> createState() => _ProgressCoachTabState();
}

class _ProgressCoachTabState extends ConsumerState<_ProgressCoachTab> {
  bool _loading = true;
  Map<String, dynamic>? _analysis;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref.read(aiRepositoryProvider).getProgressAnalysis(days: 7);
      if (mounted) setState(() { _analysis = res; _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = e.toString(); _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator(color: AppTheme.neonGreen));
    if (_error != null) {
      return Center(
        child: NeuButton(
          onTap: _fetch,
          child: Text('RETRY ANALYSIS', style: GoogleFonts.orbitron(color: AppTheme.neonGreen)),
        ),
      );
    }

    final weekly = (_analysis?['weeklyStats'] as Map<String, dynamic>?) ?? {};
    final comp = (_analysis?['comparison'] as Map<String, dynamic>?) ?? {};
    final cons = (_analysis?['consistency'] as Map<String, dynamic>?) ?? {};
    final recs = (_analysis?['recommendations'] as List?) ?? [];
    final plateau = cons['plateauDetected'] == true;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('REAL-DB PROGRESS AUDIT', style: GoogleFonts.orbitron(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
              NeuIconButton(icon: Icons.refresh, onTap: _fetch, size: 38),
            ],
          ),
          const SizedBox(height: 16),
          NeuContainer(
            padding: const EdgeInsets.all(18),
            accentColor: plateau ? Colors.orangeAccent : AppTheme.neonGreen,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  plateau ? 'PLATEAU DETECTED' : 'COACH SUMMARY',
                  style: GoogleFonts.orbitron(
                    color: plateau ? Colors.orangeAccent : AppTheme.neonGreen,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text((_analysis?['summary'] ?? '').toString(), style: GoogleFonts.rajdhani(color: Colors.white, fontSize: 16, height: 1.45)),
              ],
            ),
          ),
          const SizedBox(height: 18),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 14,
            mainAxisSpacing: 14,
            childAspectRatio: 1.45,
            children: [
              _ProgressCard('COMPLETED', '${weekly['completedWorkouts'] ?? 0}', 'This Week', AppTheme.neonGreen),
              _ProgressCard('CONSISTENCY', '${cons['adherencePct'] ?? 0}%', '28-Day Adherence', Colors.cyanAccent),
              _ProgressCard('WEEK VOLUME', '${weekly['totalVolume'] ?? 0}', '${comp['volumeDeltaPct'] ?? 0}% vs prior', Colors.orangeAccent),
              _ProgressCard('TOTAL SETS', '${weekly['totalSets'] ?? 0}', '${weekly['totalReps'] ?? 0} reps logged', Colors.purpleAccent),
            ],
          ),
          if (recs.isNotEmpty) ...[
            const SizedBox(height: 18),
            NeuContainer(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('ACTIONABLE CUES', style: GoogleFonts.orbitron(color: AppTheme.neonGreen, fontSize: 12, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  ...recs.map((r) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.arrow_right, color: AppTheme.neonGreen, size: 18),
                            const SizedBox(width: 6),
                            Expanded(child: Text(r.toString(), style: GoogleFonts.rajdhani(color: Colors.white, fontSize: 15))),
                          ],
                        ),
                      )),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final Color color;
  const _ProgressCard(this.title, this.value, this.subtitle, this.color);

  @override
  Widget build(BuildContext context) {
    return NeuContainer(
      padding: const EdgeInsets.all(14),
      accentColor: color.withValues(alpha: 0.4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: GoogleFonts.orbitron(color: AppTheme.textMuted, fontSize: 10, fontWeight: FontWeight.bold)),
          Text(value, style: GoogleFonts.rajdhani(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
          Text(subtitle, style: GoogleFonts.rajdhani(color: color, fontSize: 12.5, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// TAB 4: PHASE 6 GROUNDED FITNESS RAG KNOWLEDGE BASE
// ═════════════════════════════════════════════════════════════════════════════

class _FitnessRagTab extends ConsumerStatefulWidget {
  const _FitnessRagTab();

  @override
  ConsumerState<_FitnessRagTab> createState() => _FitnessRagTabState();
}

class _FitnessRagTabState extends ConsumerState<_FitnessRagTab> {
  final TextEditingController _queryController = TextEditingController();
  bool _loading = false;
  Map<String, dynamic>? _ragResult;
  String? _error;

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  Future<void> _search([String? preset]) async {
    final q = (preset ?? _queryController.text).trim();
    if (q.isEmpty) return;
    if (preset != null) _queryController.text = preset;

    setState(() { _loading = true; _error = null; });
    try {
      final res = await ref.read(aiRepositoryProvider).queryFitnessRag(q);
      if (mounted) setState(() { _ragResult = res; _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = e.toString(); _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final refs = (_ragResult?['references'] as List?) ?? [];
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          NeuTextField(
            controller: _queryController,
            label: 'EVIDENCE-GROUNDED RAG SEARCH',
            hint: 'Ask about hypertrophy volume, protein timing, squat mechanics...',
            icon: Icons.menu_book_rounded,
            onSubmitted: (_) => _search(),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _QuickChip(label: 'Weekly hypertrophy sets', onTap: () => _search('How many weekly sets for hypertrophy?')),
                const SizedBox(width: 8),
                _QuickChip(label: 'Daily protein intake', onTap: () => _search('How much daily protein per kg?')),
                const SizedBox(width: 8),
                _QuickChip(label: 'Fix knee valgus', onTap: () => _search('Why does knee valgus happen in squats?')),
              ],
            ),
          ),
          const SizedBox(height: 16),
          NeuButton(
            isAccentFilled: true,
            height: 50,
            onTap: _loading ? null : () => _search(),
            child: _loading
                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2))
                : Text('RETRIEVE & ANSWER', style: GoogleFonts.orbitron(color: Colors.black, fontWeight: FontWeight.bold)),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: Colors.redAccent)),
          ],
          if (_ragResult != null) ...[
            const SizedBox(height: 20),
            NeuContainer(
              padding: const EdgeInsets.all(18),
              accentColor: AppTheme.neonGreen,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('GROUNDED ANSWER', style: GoogleFonts.orbitron(color: AppTheme.neonGreen, fontSize: 12, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  Text((_ragResult!['answer'] ?? '').toString(), style: GoogleFonts.rajdhani(color: Colors.white, fontSize: 16, height: 1.45)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text('CITED REFERENCES (${refs.length})', style: GoogleFonts.orbitron(color: AppTheme.textMuted, fontSize: 11, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            ...refs.map((r) {
              final item = r as Map<String, dynamic>;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: NeuContainer(
                  isConcave: true,
                  padding: const EdgeInsets.all(14),
                  borderRadius: 14,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              (item['title'] ?? '').toString(),
                              style: GoogleFonts.orbitron(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                            ),
                          ),
                          Text(
                            'Score: ${item['score']}',
                            style: GoogleFonts.rajdhani(color: AppTheme.neonGreen, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Source: ${item['source']}',
                        style: GoogleFonts.rajdhani(color: AppTheme.neonGreen, fontSize: 13),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        (item['excerpt'] ?? '').toString(),
                        style: GoogleFonts.rajdhani(color: AppTheme.textMuted, fontSize: 14),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}
