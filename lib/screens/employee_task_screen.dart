import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/assigned_stage.dart';
import '../services/api_service.dart';
import 'login_screen.dart';

class EmployeeTaskScreen extends StatefulWidget {
  const EmployeeTaskScreen({super.key});

  @override
  State<EmployeeTaskScreen> createState() => _EmployeeTaskScreenState();
}

class _EmployeeTaskScreenState extends State<EmployeeTaskScreen> {
  final ApiService _apiService = ApiService();
  String? _token;
  String? _username;

  List<AssignedStage> _stages = [];
  bool _isLoading = true;
  bool _isRefreshing = false;

  @override
  void initState() {
    super.initState();
    _loadSessionAndFetchStages();
  }

  Future<void> _loadSessionAndFetchStages() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _token = prefs.getString('token');
      _username = prefs.getString('username') ?? 'User';
    });

    if (_token != null) {
      _fetchStages();
    } else {
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const LoginScreen()),
        );
      }
    }
  }

  Future<void> _fetchStages({bool silent = false}) async {
    if (_token == null) return;

    if (!silent) {
      setState(() {
        _isLoading = true;
      });
    }

    try {
      final stages = await _apiService.fetchAssignedStages(_token!);

      // Sort: incomplete first, completed at last
      stages.sort((a, b) {
        final statusA = a.stageStatus.toLowerCase();
        final statusB = b.stageStatus.toLowerCase();
        final isDoneA =
            statusA == 'completed' || statusA == 'complete' || statusA == 'done';
        final isDoneB =
            statusB == 'completed' || statusB == 'complete' || statusB == 'done';

        if (isDoneA && !isDoneB) return 1;
        if (!isDoneA && isDoneB) return -1;
        return 0;
      });

      setState(() {
        _stages = stages;
        _isLoading = false;
        _isRefreshing = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _isRefreshing = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}')),
        );
      }
    }
  }

  Future<void> _handleLogout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const LoginScreen()),
      );
    }
  }

  void _showUpdateDialog(AssignedStage stage) {
    String notes = "";
    bool isSubmitting = false;
    final bool isStart = ["pending", "scheduled"].contains(stage.stageStatus.toLowerCase());

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Row(
              children: [
                Icon(
                  isStart ? LucideIcons.clock : LucideIcons.checkCircle,
                  color: isStart ? Colors.blue : Colors.green,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isStart
                        ? 'Start Stage: ${stage.stageName}'
                        : 'Complete Stage: ${stage.stageName}',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isStart
                      ? 'Are you ready to start working on this stage?'
                      : 'Confirm that you have finished the work for this stage.',
                  style: const TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Batch: ${stage.productionCode}',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      Text('Product: ${stage.productName}'),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text('Notes (Optional)',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                TextField(
                  onChanged: (value) => notes = value,
                  decoration: InputDecoration(
                    hintText: 'e.g., Finished all units on time',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: isSubmitting ? null : () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: isSubmitting
                    ? null
                    : () async {
                        if (_token == null) return;
                        setDialogState(() => isSubmitting = true);
                        try {
                          await _apiService.updateStageProgress(
                            batchStageId: stage.batchStageId,
                            status: isStart ? 'in-progress' : 'complete',
                            notes: notes,
                            token: _token!,
                          );
                          if (mounted) {
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                  content: Text(isStart
                                      ? 'Task started!'
                                      : 'Task marked as completed!')),
                            );
                            _fetchStages(silent: true);
                          }
                        } catch (e) {
                          setDialogState(() => isSubmitting = false);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Error: ${e.toString()}')),
                            );
                          }
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1A1A1A),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
                child: Text(isSubmitting
                    ? 'Updating...'
                    : (isStart ? 'Start Working' : 'Mark as Complete')),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'My Tasks',
              style:
                  GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 24),
            ),
            Text(
              'Welcome back, ${_username ?? "User"}',
              style: const TextStyle(fontSize: 14, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () {
              setState(() => _isRefreshing = true);
              _fetchStages();
            },
            icon: Icon(
              LucideIcons.refreshCcw,
              size: 20,
              color: _isRefreshing ? Colors.blue : Colors.black,
            ),
          ),
          IconButton(
            onPressed: _handleLogout,
            icon: const Icon(LucideIcons.logOut,
                size: 20, color: Colors.redAccent),
          ),
          const SizedBox(width: 8),
        ],
        centerTitle: false,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _stages.isEmpty
              ? _buildEmptyState()
              : RefreshIndicator(
                  onRefresh: () => _fetchStages(silent: true),
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _stages.length,
                    itemBuilder: (context, index) {
                      return _buildTaskCard(_stages[index]);
                    },
                  ),
                ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.grey[200],
              shape: BoxShape.circle,
            ),
            child: const Icon(LucideIcons.clock, size: 40, color: Colors.grey),
          ),
          const SizedBox(height: 16),
          const Text('No tasks assigned',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const Text('You don\'t have any production stages assigned yet.',
              style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildTaskCard(AssignedStage stage) {
    final String s = stage.stageStatus.toLowerCase();
    final bool isCompleted = s == 'complete' || s == 'completed' || s == 'done';
    final bool isPending = s == 'pending' || s == 'scheduled';

    return Card(
      margin: const EdgeInsets.only(bottom: 20),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 4,
      shadowColor: Colors.black12,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: const Border(
              left: BorderSide(color: Color(0xFF1E3A8A), width: 4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.grey[100]?.withOpacity(0.5),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: Colors.blueAccent.withAlpha(50)),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      stage.productionCode,
                      style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E3A8A),
                          letterSpacing: 0.5),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(LucideIcons.building2, size: 12, color: Colors.grey),
                  const SizedBox(width: 4),
                  Text('FLOOR ${stage.floor}',
                      style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey,
                          letterSpacing: 1.0)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    stage.productName,
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        height: 1.2,
                        color: Color(0xFF1F2937)),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE0E7FF).withOpacity(0.3),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFC7D2FE)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: const BoxDecoration(
                                  color: Colors.white, shape: BoxShape.circle),
                              child: _getStatusIcon(stage.stageStatus),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('CURRENT STAGE',
                                    style: TextStyle(
                                        fontSize: 9,
                                        letterSpacing: 1.0,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF4F46E5))),
                                Text(stage.stageName.toUpperCase(),
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 16,
                                        color: Color(0xFF4338CA))),
                              ],
                            ),
                          ],
                        ),
                        _getStatusBadge(stage.stageStatus),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _buildInfoItem(
                            'DUE DATE',
                            _formatDate(stage.expectedCompletionDate),
                            LucideIcons.calendar),
                      ),
                      Expanded(
                        child: _buildInfoItem(
                            'QUANTITY',
                            '${double.tryParse(stage.plannedQty)?.round() ?? stage.plannedQty} UNITS',
                            LucideIcons.package),
                      ),
                    ],
                  ),
                  if (stage.billOfMaterials.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Row(
                      children: const [
                        Icon(LucideIcons.alertTriangle,
                            size: 14, color: Colors.orange),
                        SizedBox(width: 4),
                        Text('REQUIRED COMPONENTS',
                            style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey,
                                letterSpacing: 1.0)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      constraints: const BoxConstraints(maxHeight: 200),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.grey[200]!),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: SingleChildScrollView(
                          child: Table(
                            columnWidths: const {
                              0: FlexColumnWidth(2),
                              1: FlexColumnWidth(1),
                            },
                            children: [
                              TableRow(
                                decoration:
                                    BoxDecoration(color: Colors.grey[50]),
                                children: const [
                                  Padding(
                                    padding: EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 8),
                                    child: Text('MATERIAL',
                                        style: TextStyle(
                                            fontSize: 9,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.grey)),
                                  ),
                                  Padding(
                                    padding: EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 8),
                                    child: Text('REQUIRED',
                                        textAlign: TextAlign.right,
                                        style: TextStyle(
                                            fontSize: 9,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.grey)),
                                  ),
                                ],
                              ),
                              ...stage.billOfMaterials.map((item) {
                                return TableRow(
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 10),
                                      child: Text(item.materialName,
                                          style: const TextStyle(
                                              fontSize: 11,
                                              color: Color(0xFF374151),
                                              fontWeight: FontWeight.w500)),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 10),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: Colors.grey[100],
                                          borderRadius:
                                              BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                            '${double.tryParse(item.totalRequired)?.toStringAsFixed(2)} ${item.unit}',
                                            textAlign: TextAlign.right,
                                            style: const TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                                color: Color(0xFF1F2937))),
                                      ),
                                    ),
                                  ],
                                );
                              }).toList(),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed:
                          isCompleted ? null : () => _showUpdateDialog(stage),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isCompleted
                            ? const Color(0xFFF0FDF4)
                            : const Color(0xFF111827),
                        foregroundColor: isCompleted
                            ? const Color(0xFF166534)
                            : Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: isCompleted
                              ? const BorderSide(color: Color(0xFFDCFCE7))
                              : BorderSide.none,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (isCompleted)
                            const Icon(LucideIcons.checkCircle, size: 20),
                          if (isCompleted) const SizedBox(width: 10),
                          Text(
                            isCompleted
                                ? 'DONE'
                                : (isPending ? 'START WORKING' : 'MARK AS COMPLETE'),
                            style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.0,
                                fontSize: 13),
                          ),
                          if (!isCompleted) const SizedBox(width: 8),
                          if (!isCompleted)
                            const Icon(LucideIcons.chevronRight, size: 18),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoItem(String label, String value, IconData icon) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 12, color: Colors.grey),
            const SizedBox(width: 4),
            Text(label,
                style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey,
                    letterSpacing: 0.5)),
          ],
        ),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.only(left: 16),
          child: Text(value,
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1F2937))),
        ),
      ],
    );
  }

  Widget _getStatusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
      case 'complete':
      case 'done':
        return const Icon(LucideIcons.checkCircle, size: 18, color: Color(0xFF16A34A));
      case 'in_progress':
      case 'in-progress':
      case 'active':
        return const Icon(LucideIcons.factory, size: 18, color: Color(0xFF2563EB));
      case 'on_hold':
      case 'hold':
        return const Icon(LucideIcons.alertTriangle, size: 18, color: Color(0xFFD97706));
      default:
        return const Icon(LucideIcons.clock, size: 18, color: Color(0xFF9CA3AF));
    }
  }

  Widget _getStatusBadge(String status) {
    Color bgColor;
    Color textColor;
    String label;

    switch (status.toLowerCase()) {
      case 'completed':
      case 'complete':
      case 'done':
        bgColor = const Color(0xFFDCFCE7);
        textColor = const Color(0xFF166534);
        label = 'DONE';
        break;
      case 'in_progress':
      case 'in-progress':
      case 'active':
        bgColor = const Color(0xFFDBEAFE);
        textColor = const Color(0xFF1E40AF);
        label = 'ACTIVE';
        break;
      case 'on_hold':
      case 'hold':
        bgColor = const Color(0xFFFEE2E2);
        textColor = const Color(0xFFB91C1C);
        label = 'HOLD';
        break;
      default:
        bgColor = const Color(0xFFF3F4F6);
        textColor = const Color(0xFF4B5563);
        label = 'PENDING';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
            color: textColor,
            fontSize: 10,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.5),
      ),
    );
  }

  String _formatDate(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      return DateFormat('dd MMM yyyy').format(date);
    } catch (e) {
      return dateStr;
    }
  }
}
