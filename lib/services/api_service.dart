import 'package:dio/dio.dart';
import '../models/assigned_stage.dart';
import '../constants.dart';

class ApiService {
  final Dio _dio = Dio();

  Future<List<AssignedStage>> fetchAssignedStages(String token) async {
    try {
      final response = await _dio.get('$baseUrl/employees/assigned-stages/$token');
      if (response.data['errFlag'] == 0) {
        print("response.data______________________________________________________: ${response.data}");
        final List<dynamic> stagesJson = response.data['stages'];
        return stagesJson.map((json) => AssignedStage.fromJson(json)).toList();
      } else {
        print("response.data______________________________________________________: ${response.data}");
        throw Exception(response.data['message'] ?? 'Failed to fetch tasks.');
      }
    } catch (e) {
      print("response.data______________________________________________________: ${e}");
      rethrow;
    }
  }

  Future<void> updateStageProgress({
    required int batchStageId,
    required String status,
    required String notes,
    required String token,
  }) async {
    try {
      final formData = FormData.fromMap({
        'batchStageId': batchStageId,
        'status': status,
        'notes': notes,
        'token': token,
      });

      final response = await _dio.post(
        '$baseUrl/production-batches/update-stage-progress',
        data: formData,
      );

      if (response.data['errFlag'] != 0) {
        throw Exception(response.data['message'] ?? 'Failed to update task.');
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<Map<String, dynamic>> validateUser(String phone, String password) async {
    try {
      final formData = FormData.fromMap({
        'phone': phone,
        'password': password,
      });

      final response = await _dio.post(
        '$baseUrl/employees/validate-user',
        data: formData,
      );

      if (response.data['errFlag'] == 0) {
        print("response.data______________________________________________________: ${response.data}");
        return response.data;
      } else {
        print("response.data______________________________________________________: ${response.data}");
        throw Exception(response.data['message'] ?? 'Login failed.');
      }
    } catch (e) {
      print("response.data______________________________________________________: ${e}");
      rethrow;
    }
  }
}
