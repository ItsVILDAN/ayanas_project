// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'task_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

RemoteTodoResponse _$RemoteTodoResponseFromJson(Map<String, dynamic> json) =>
    RemoteTodoResponse(
      todos: (json['todos'] as List<dynamic>)
          .map((e) => RemoteTodoDto.fromJson(e as Map<String, dynamic>))
          .toList(),
      total: (json['total'] as num).toInt(),
      skip: (json['skip'] as num).toInt(),
      limit: (json['limit'] as num).toInt(),
    );

Map<String, dynamic> _$RemoteTodoResponseToJson(RemoteTodoResponse instance) =>
    <String, dynamic>{
      'todos': instance.todos,
      'total': instance.total,
      'skip': instance.skip,
      'limit': instance.limit,
    };

RemoteTodoDto _$RemoteTodoDtoFromJson(Map<String, dynamic> json) =>
    RemoteTodoDto(
      id: (json['id'] as num).toInt(),
      todo: json['todo'] as String,
      completed: json['completed'] as bool,
      userId: (json['userId'] as num).toInt(),
    );

Map<String, dynamic> _$RemoteTodoDtoToJson(RemoteTodoDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'todo': instance.todo,
      'completed': instance.completed,
      'userId': instance.userId,
    };
