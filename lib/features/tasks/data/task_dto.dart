import 'package:json_annotation/json_annotation.dart';

part 'task_dto.g.dart';

/// Mirrors `GET https://dummyjson.com/todos` JSON.
@JsonSerializable()
class RemoteTodoResponse {
  const RemoteTodoResponse({
    required this.todos,
    required this.total,
    required this.skip,
    required this.limit,
  });

  factory RemoteTodoResponse.fromJson(Map<String, dynamic> json) =>
      _$RemoteTodoResponseFromJson(json);

  final List<RemoteTodoDto> todos;
  final int total;
  final int skip;
  final int limit;

  Map<String, dynamic> toJson() => _$RemoteTodoResponseToJson(this);
}

@JsonSerializable()
class RemoteTodoDto {
  const RemoteTodoDto({
    required this.id,
    required this.todo,
    required this.completed,
    required this.userId,
  });

  factory RemoteTodoDto.fromJson(Map<String, dynamic> json) =>
      _$RemoteTodoDtoFromJson(json);

  final int id;
  final String todo;
  final bool completed;
  final int userId;

  Map<String, dynamic> toJson() => _$RemoteTodoDtoToJson(this);
}
