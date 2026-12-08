import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/constants/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/custom_app_bar.dart';
import '../../domain/models/file_converter_models.dart';
import '../../domain/services/conversion_history_service.dart';
import '../../domain/services/file_converter_orchestrator.dart';
import '../../domain/services/file_detector_service.dart';

import '../widgets/conversion_error_card.dart';
import '../widgets/conversion_history_section.dart';
import '../widgets/conversion_progress_card.dart';
import '../widgets/conversion_success_card.dart';
import '../widgets/converter_options_card.dart';
import '../widgets/debug_state_selector.dart';
import '../widgets/empty_converter_state.dart';
import '../widgets/picked_file_header_card.dart';
import '../widgets/survey_preview_card.dart';
import '../widgets/target_format_grid.dart';

class FileConverterPage extends StatefulWidget {
  const FileConverterPage({super.key});

  @override
  State<FileConverterPage> createState() => _FileConverterPageState();
}

class _FileConverterPageState extends State<FileConverterPage> {
  DetectedFileInfo? _selectedFileInfo;
  ConverterOptionsConfig _options = const ConverterOptionsConfig();
  ConversionProgress _progress = const ConversionProgress();
  List<ConversionHistoryItem> _history = [];
  bool _showHistoryView = false;

  // Debug-only state control
  DebugConverterState? _debugStateOverride;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final items = await ConversionHistoryService.getHistory();
    if (mounted) {
      setState(() {
        _history = items;
      });
    }
  }

  Future<void> _pickFile() async {
    try {
      final FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.any,
      );

      if (result != null && result.files.single.path != null) {
        final File file = File(result.files.single.path!);
        final DetectedFileInfo detected =
            await FileDetectorService.detectFile(file);

        setState(() {
          _selectedFileInfo = detected;
          _progress = const ConversionProgress();
          _showHistoryView = false;
          _debugStateOverride = null;
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطأ في تحديد الملف: $e')),
      );
    }
  }

  Future<void> _executeConversion(FileFormat target) async {
    if (_selectedFileInfo == null) return;

    setState(() {
      _showHistoryView = false;
      _debugStateOverride = null;
      _progress = ConversionProgress(
        status: ConversionStatus.reading,
        readProgress: 0.1,
        currentStep: 'بدء تحويل الملف...',
        targetFormat: target,
      );
    });

    try {
      final ConversionProgress resultProgress =
          await FileConverterOrchestrator.convertFileInIsolate(
        fileInfo: _selectedFileInfo!,
        targetFormat: target,
        options: _options,
        onProgress: (p) {
          if (mounted) {
            setState(() {
              _progress = p;
            });
          }
        },
      );

      if (mounted) {
        setState(() {
          _progress = resultProgress;
        });
      }

      if (resultProgress.status == ConversionStatus.completed &&
          resultProgress.resultPath != null) {
        final historyItem = ConversionHistoryItem(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          sourceFileName: _selectedFileInfo!.name,
          sourceFormat: _selectedFileInfo!.detectedFormat,
          targetFormat: target,
          fileSize: resultProgress.resultSize ?? _selectedFileInfo!.size,
          timestamp: DateTime.now(),
          resultPath: resultProgress.resultPath!,
        );
        await ConversionHistoryService.addHistoryItem(historyItem);
        await _loadHistory();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _progress = ConversionProgress(
            status: ConversionStatus.error,
            errorMessage: 'حدث خطأ غير متوقع أثناء التحويل: $e',
          );
        });
      }
    }
  }

  void _cancelConversion() {
    setState(() {
      _progress = const ConversionProgress();
    });
  }

  void _resetToEmpty() {
    setState(() {
      _selectedFileInfo = null;
      _progress = const ConversionProgress();
      _showHistoryView = false;
      _debugStateOverride = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: CustomAppBar(
        title: l10n.fileConverterTitle,
        subtitle: l10n.fileConverterSubtitle,
        showBackButton: true,
        actions: [
          IconButton(
            icon: Icon(
              _showHistoryView
                  ? Icons.transform_rounded
                  : Icons.history_rounded,
              color: AppColors.goldAccent,
            ),
            tooltip: l10n.recentConversions,
            onPressed: () {
              setState(() {
                _showHistoryView = !_showHistoryView;
              });
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Debug State Selector ( visible only in debug mode )
          if (kDebugMode)
            DebugStateSelector(
              currentState: _getEffectiveDebugState(),
              onStateSelected: (st) {
                setState(() {
                  _debugStateOverride = st;
                  if (st == DebugConverterState.history) {
                    _showHistoryView = true;
                  } else if (st == DebugConverterState.empty) {
                    _selectedFileInfo = null;
                    _progress = const ConversionProgress();
                    _showHistoryView = false;
                  }
                });
              },
            ),

          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              child: _buildBodyForCurrentState(context),
            ),
          ),
        ],
      ),
    );
  }

  DebugConverterState _getEffectiveDebugState() {
    if (_debugStateOverride != null) return _debugStateOverride!;
    if (_showHistoryView) return DebugConverterState.history;
    if (_progress.status == ConversionStatus.error) {
      return DebugConverterState.error;
    }
    if (_progress.status == ConversionStatus.completed) {
      return DebugConverterState.success;
    }
    if (_progress.status != ConversionStatus.idle) {
      return DebugConverterState.converting;
    }
    if (_selectedFileInfo != null) return DebugConverterState.picked;
    return DebugConverterState.empty;
  }

  Widget _buildBodyForCurrentState(BuildContext context) {
    if (_showHistoryView) {
      return ConversionHistorySection(
        key: const ValueKey('history_state'),
        history: _history,
        onHistoryChanged: _loadHistory,
      );
    }

    if (_progress.status == ConversionStatus.error) {
      return ConversionErrorCard(
        key: const ValueKey('error_state'),
        errorMessage: _progress.errorMessage,
        onTryAgain: () {
          setState(() {
            _progress = const ConversionProgress();
          });
        },
      );
    }

    if (_progress.status == ConversionStatus.completed) {
      return ConversionSuccessCard(
        key: const ValueKey('success_state'),
        progress: _progress,
        onConvertAnotherFormat: () {
          setState(() {
            _progress = const ConversionProgress();
          });
        },
        onConvertAnotherFile: _resetToEmpty,
      );
    }

    if (_progress.status != ConversionStatus.idle) {
      return ConversionProgressCard(
        key: const ValueKey('converting_state'),
        progress: _progress,
        sourceFileName: _selectedFileInfo?.name ?? 'ملف مساحي',
        onCancel: _cancelConversion,
      );
    }

    if (_selectedFileInfo != null) {
      return ListView(
        key: const ValueKey('picked_state'),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        children: [
          PickedFileHeaderCard(
            fileInfo: _selectedFileInfo!,
            onChangeFile: _pickFile,
          ),
          const SizedBox(height: 12),
          SurveyPreviewCard(
            fileInfo: _selectedFileInfo!,
          ),
          const SizedBox(height: 12),
          ConverterOptionsCard(
            options: _options,
            onOptionsChanged: (newOpts) {
              setState(() {
                _options = newOpts;
              });
            },
          ),
          const SizedBox(height: 12),
          TargetFormatGrid(
            sourceFormat: _selectedFileInfo!.detectedFormat,
            onSelectTarget: _executeConversion,
          ),
          const SizedBox(height: 24),
        ],
      );
    }

    return EmptyConverterState(
      key: const ValueKey('empty_state'),
      onPickFile: _pickFile,
      history: _history,
      onSelectHistoryItem: (item) {
        // Option to view history item
      },
    );
  }
}
