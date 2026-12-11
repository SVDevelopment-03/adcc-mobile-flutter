import 'package:adcc/core/constants/api_endpoints.dart';
import 'package:adcc/core/services/api_client.dart';
import 'package:adcc/core/services/api_exception.dart';
import 'package:adcc/core/utils/response_parser.dart';
import 'package:adcc/features/challenges/models/challenge_model.dart';
import 'package:dio/dio.dart';

class ChallengesRepository {
  final ApiClient _apiClient;

  ChallengesRepository({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient.instance;

  Future<List<ChallengeModel>> fetchChallenges(
      {String? status, int page = 1, int limit = 30}) async {
    try {
      final queryParameters = <String, dynamic>{
        'page': page,
        'limit': limit,
      };

      if (status != null && status.isNotEmpty) {
        queryParameters['status'] = status;
      }

      final response = await _apiClient.get<dynamic>(
        ApiEndpoints.challenges,
        queryParameters: queryParameters,
      );

      final list = ResponseParser.extractList(
        response.data,
        const ['challenges', 'items', 'results'],
      );

      return list
          .whereType<Map<String, dynamic>>()
          .map(ChallengeModel.fromJson)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<ChallengeModel?> fetchChallengeById(String id) async {
    try {
      final response =
          await _apiClient.get<dynamic>(ApiEndpoints.challengeById(id));

      final map = ResponseParser.extractMap(
        response.data,
        const ['challenge', 'item', 'data'],
      );

      if (map == null) return null;
      return ChallengeModel.fromJson(map);
    } catch (_) {
      return null;
    }
  }

  Future<List<Map<String, String>>> fetchLeaderboard({int limit = 10}) async {
    try {
      final response = await _apiClient.get<dynamic>(
        ApiEndpoints.challengeLeaderboard,
        queryParameters: {
          'limit': limit,
        },
      );

      final list = ResponseParser.extractList(
        response.data,
        const ['data', 'riders'],
      );

      return list.whereType<Map<String, dynamic>>().map((item) {
        return {
          'name': ResponseParser.asString(item['name'], fallback: 'Rider'),
          'team': ResponseParser.asString(item['team']),
          'time': ResponseParser.asString(item['time'], fallback: '0'),
        };
      }).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<ChallengeJoinResult> joinChallenge(String id) async {
    try {
      final response = await _apiClient.post<dynamic>(
        ApiEndpoints.joinChallenge(id),
      );

      final map = ResponseParser.extractMap(
        response.data,
        const ['challenge', 'item', 'data'],
      );

      return ChallengeJoinResult(success: map != null);
    } catch (error) {
      int? statusCode;
      dynamic data;
      if (error is DioException) {
        statusCode = error.response?.statusCode;
        data = error.response?.data;
      } else if (error is ApiException) {
        statusCode = error.statusCode;
        data = error.data;
      }
      final message = data is Map ? ResponseParser.asString(data['message']) : '';
      return ChallengeJoinResult(
        success: false,
        statusCode: statusCode,
        serverMessage: message.isEmpty ? null : message,
      );
    }
  }

  Future<Map<String, dynamic>?> updateChallengeProgress(String id,
      {required int progress, int? progressPercent}) async {
    try {
      final response = await _apiClient.patch<dynamic>(
        ApiEndpoints.challengeProgress(id),
        data: {
          'progress': progress,
          if (progressPercent != null) 'progressPercent': progressPercent,
        },
      );

      final data = ResponseParser.extractMap(
        response.data,
        const ['data', 'challenge'],
      );

      if (data != null && data.containsKey('challenge')) {
        final challenge = data['challenge'];
        if (challenge is Map<String, dynamic>) return challenge;
      }

      if (data is Map<String, dynamic>) {
        return data;
      }

      return null;
    } catch (_) {
      return null;
    }
  }

  Future<bool> isChallengeJoined(String id) async {
    try {
      final response = await _apiClient.get<dynamic>(
        ApiEndpoints.challengeMemberStatus(id),
      );

      final map = ResponseParser.extractMap(
        response.data,
        const ['data', 'participationDetails'],
      );

      if (map != null) {
        final status = map['status']?.toString();
        return status == 'joined';
      }

      final data = response.data;
      if (data is Map<String, dynamic>) {
        final status = data['data']?['status']?.toString();
        return status == 'joined';
      }

      return false;
    } catch (_) {
      return false;
    }
  }
}

class ChallengeJoinResult {
  final bool success;
  final int? statusCode;
  final String? serverMessage;

  const ChallengeJoinResult({
    required this.success,
    this.statusCode,
    this.serverMessage,
  });

  /// The backend answers 400 when the challenge is closed/ended/not active.
  bool get notOpenForJoining => statusCode == 400;
}
