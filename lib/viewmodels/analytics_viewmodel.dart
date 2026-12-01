import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../models/analytics_model.dart';
import '../services/api_service.dart';

class AnalyticsViewModel extends ChangeNotifier {
  final ApiService _apiService;

  SlaAnalyticsResponseModel? _analytics;
  SlaSummaryModel? _lightweightSummary;
  SlaSummaryModel? _sevenDaySlaSummary;
  bool _isLoadingSevenDaySummary = false;
  String _selectedPeriod = '24h';
  String _selectedSeverity = 'ALL';
  bool _isLoading = false;
  bool _isFetching = false;
  String? _errorMessage;

  CancelToken? _cancelToken;

  AnalyticsViewModel(this._apiService);

  SlaAnalyticsResponseModel? get analytics => _analytics;
  SlaSummaryModel? get summary => _analytics?.summary ?? _lightweightSummary;
  SlaSummaryModel? get sevenDaySlaSummary =>
      _sevenDaySlaSummary ??
      (_analytics?.summary.period == '7d' ? _analytics?.summary : null);
  bool get isLoadingSevenDaySummary => _isLoadingSevenDaySummary;
  String get selectedPeriod => _selectedPeriod;
  String get selectedSeverity => _selectedSeverity;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> fetchAnalytics({
    String? period,
    String? severity,
    bool showLoading = true,
  }) async {
    final filterChanged =
        (period != null && period != _selectedPeriod) ||
        (severity != null && severity != _selectedSeverity);

    if (period != null) _selectedPeriod = period;
    if (severity != null) _selectedSeverity = severity;

    if (!showLoading && !filterChanged && _isFetching) return;

    if (showLoading || filterChanged) {
      _cancelToken?.cancel('Filter analytics berubah');
    }

    if (showLoading || filterChanged) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    _isFetching = true;
    final token = CancelToken();
    _cancelToken = token;

    try {
      _analytics = await _apiService.getAnalytics(
        period: _selectedPeriod,
        severity: _selectedSeverity,
        cancelToken: token,
      );
      _lightweightSummary = _analytics?.summary;
      if (_selectedPeriod == '7d' && _selectedSeverity == 'ALL') {
        _sevenDaySlaSummary = _analytics?.summary;
      }
      _errorMessage = null;
    } on ApiException catch (e) {
      if (e.isCancelled) return;
      if (showLoading || filterChanged || _analytics == null) {
        _errorMessage = e.toString();
      }
    } catch (e) {
      if (showLoading || filterChanged || _analytics == null) {
        _errorMessage = e.toString();
      }
    } finally {
      _isFetching = false;
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchSevenDaySlaSummary({bool showLoading = false}) async {
    if (_isLoadingSevenDaySummary) return;
    _isLoadingSevenDaySummary = true;
    try {
      _sevenDaySlaSummary = await _apiService.getSlaMtbfSummary(
        period: '7d',
        severity: 'ALL',
      );
      notifyListeners();
    } catch (_) {
      try {
        final res = await _apiService.getAnalytics(
          period: '7d',
          severity: 'ALL',
        );
        _sevenDaySlaSummary = res.summary;
        notifyListeners();
      } catch (_) {
      }
    } finally {
      _isLoadingSevenDaySummary = false;
    }
  }

  Future<void> fetchLightweightSummary({
    String period = '24h',
    String severity = 'ALL',
    int? targetId,
    String? targetType,
  }) async {
    try {
      _lightweightSummary = await _apiService.getSlaMtbfSummary(
        period: period,
        severity: severity,
        targetId: targetId,
        targetType: targetType,
      );
      notifyListeners();
    } catch (_) {
    }
  }

  @override
  void dispose() {
    _cancelToken?.cancel('ViewModel disposed');
    super.dispose();
  }
}
