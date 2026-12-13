import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import 'task_dto.dart';

part 'task_api.g.dart';

/// Typed endpoint definitions for the DummyJSON sample API (read-only use).
@RestApi(baseUrl: 'https://dummyjson.com')
abstract class TaskApi {
  factory TaskApi(Dio dio, {String? baseUrl}) = _TaskApi;

  @GET('/todos')
  Future<RemoteTodoResponse> getTodos(@Query('limit') int limit);
}
