import 'dart:async';
import 'dart:developer';

import 'package:bloc/bloc.dart';
import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/services.dart';
import 'package:formz/formz.dart';
import 'package:meta/meta.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sms_sender/main.dart';
import 'package:sms_sender/sms_model.dart';

part 'sms_manager_event.dart';

part 'sms_manager_state.dart';

class SmsManagerBloc extends Bloc<SmsManagerEvent, SmsManagerState> {
  static const platform = MethodChannel('com.example.sms/sender');
  final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 33),
        receiveTimeout: const Duration(seconds: 33),
        sendTimeout: const Duration(seconds: 33),
        validateStatus: (s) => s != null && s >= 200 && s < 300,
      ),
    )
    ..interceptors.add(
      LogInterceptor(
        responseBody: true,
        requestHeader: true,
        error: true,
        request: true,
        responseHeader: true,
        logPrint: (v) => log(v.toString()),
        requestBody: true,
      ),
    );

  SmsManagerBloc() : super(SmsManagerState()) {
    on<MessagesGetEvent>(_messagesGet);
    on<AllMessagesSentEvent>(_allMessagesSent);
    on<SmsStatusChangedEvent>(_smsStatusChanged);
    on<MessagesStatusesSentEvent>(_messagesStatusesSent);
    on<TokenChangedEvent>(_tokenChanged);
    on<BaseUrlChangedEvent>(_baseUrlChanged);
    on<GettingStoppedEvent>(_messagesGettingStopped);
    on<GettingStartedEvent>(_messagesGettingStarted);
    on<HeartbeatTimerInitializedEvent>(_heartbeatTimerInitialized);
  }

  bool _isGetting = false;
  bool _isHeartbeating = false;

  void _heartbeatTimerInitialized(HeartbeatTimerInitializedEvent event, Emitter<SmsManagerState> emit) async {
    if (_isHeartbeating) return;
    _isHeartbeating = true;
    if (state.baseUrl.isEmpty || state.token.isEmpty || !isValidUrl(state.baseUrl)) {
      _isHeartbeating = false;
      await Future.delayed(const Duration(seconds: 3));
      add(HeartbeatTimerInitializedEvent());
      return;
    }
    try {
      final response = await dio.patchUri(
        Uri.parse("${state.baseUrl}/api/v1/messages/heartbeat/1/"),
        options: Options(headers: {'Authorization': 'Token ${state.token}', 'Accept': 'application/json'}),
      );
      await Future.delayed(const Duration(seconds: 3));
      add(HeartbeatTimerInitializedEvent());
    } catch (e) {
      await Future.delayed(const Duration(seconds: 3));
      add(HeartbeatTimerInitializedEvent());
    } finally {
      _isHeartbeating = false;
    }
  }

  void _messagesGet(MessagesGetEvent event, Emitter<SmsManagerState> emit) async {
    if (_isGetting) return;
    if (!state.isAutomaticGetAllowed) return;
    _isGetting = true;
    emit(state.copyWith(getMessagesStatus: FormzSubmissionStatus.inProgress));
    try {
      final response = await dio.postUri(
        Uri.parse("${state.baseUrl}/api/v1/messages/new-messages/"),
        options: Options(headers: {'Authorization': 'Token ${state.token}', 'Accept': 'application/json'}),
      );
      final code = response.statusCode ?? 0;
      if (code >= 200 && code < 300) {
        final List<dynamic> jsonList = response.data;
        final messages = jsonList.map((e) => SmsEntry.fromJson(e as Map<String, dynamic>)).toList();
        emit(state.copyWith(messages: messages, getMessagesStatus: FormzSubmissionStatus.success));
        if (messages.isEmpty) {
          if (!state.isAutomaticGetAllowed) return;
          await Future.delayed(const Duration(seconds: 3));
          add(MessagesGetEvent());
        } else {
          if (!await Permission.sms.request().isGranted) {
            return;
          }
          add(AllMessagesSentEvent());
        }
      } else {
        emit(state.copyWith(getMessagesStatus: FormzSubmissionStatus.failure, getMessagesError: '${response.statusCode} ${response.data}'));
        if (!state.isAutomaticGetAllowed) return;
        await Future.delayed(const Duration(seconds: 3));
        add(MessagesGetEvent());
      }
    } catch (e) {
      emit(state.copyWith(getMessagesStatus: FormzSubmissionStatus.failure, getMessagesError: e.toString()));
      if (!state.isAutomaticGetAllowed) return;
      await Future.delayed(const Duration(seconds: 3));
      add(MessagesGetEvent());
    } finally {
      _isGetting = false;
    }
  }

  void _allMessagesSent(AllMessagesSentEvent event, Emitter<SmsManagerState> emit) async {
    emit(state.copyWith(sendMessagesStatus: FormzSubmissionStatus.inProgress));
    for (int i = 0; i < state.messages.length; i++) {
      add(SmsStatusChangedEvent(status: SmsStatus.sending, index: i));
      final message = state.messages[i];
      try {
        final result = await platform.invokeMethod('sendSms', {'phone': message.contact, 'message': message.text});
        add(SmsStatusChangedEvent(status: SmsStatus.success, index: i));
      } on PlatformException catch (e) {
        add(SmsStatusChangedEvent(status: SmsStatus.failed, index: i, errorMessage: e.message ?? "Unknown error"));
      }
    }
    add(MessagesStatusesSentEvent());
    emit(state.copyWith(sendMessagesStatus: FormzSubmissionStatus.success));
  }

  void _smsStatusChanged(SmsStatusChangedEvent event, Emitter<SmsManagerState> emit) {
    final messages = state.messages.toList();
    messages[event.index] = messages[event.index].copyWith(status: event.status);
    emit(state.copyWith(messages: [...messages]));
  }

  void _messagesStatusesSent(MessagesStatusesSentEvent event, Emitter<SmsManagerState> emit) async {
    emit(state.copyWith(messagesStatusesSentStatus: FormzSubmissionStatus.inProgress));

    try {
      final messages = List.generate(state.messages.length, (index) {
        final message = state.messages[index];
        return {'id': message.id, 'status': message.status.name};
      });

      final response = await dio.putUri(
        Uri.parse("${state.baseUrl}/api/v1/messages/update-status/"),
        options: Options(headers: {'Authorization': 'Token ${state.token}', 'Accept': 'application/json'}),
        data: messages,
      );
      final code = response.statusCode ?? 0;
      if (code >= 200 && code < 300) {
        emit(state.copyWith(messages: [], messagesStatusesSentStatus: FormzSubmissionStatus.success));
        if (!state.isAutomaticGetAllowed) return;
        add(GettingStartedEvent());
      } else {
        emit(state.copyWith(messagesStatusesSentStatus: FormzSubmissionStatus.failure, getMessagesError: '${response.statusCode} ${response.data}'));
      }
    } catch (e) {
      emit(state.copyWith(messagesStatusesSentStatus: FormzSubmissionStatus.failure, getMessagesError: e.toString()));
    }
  }

  void _tokenChanged(TokenChangedEvent event, Emitter<SmsManagerState> emit) {
    emit(state.copyWith(token: event.token));
  }

  void _baseUrlChanged(BaseUrlChangedEvent event, Emitter<SmsManagerState> emit) {
    emit(state.copyWith(baseUrl: event.baseUrl));
  }

  void _messagesGettingStopped(GettingStoppedEvent event, Emitter<SmsManagerState> emit) {
    emit(state.copyWith(isAutomaticGetAllowed: false));
    print("_messagesGettingStopped: ${state.isAutomaticGetAllowed}");
  }

  void _messagesGettingStarted(GettingStartedEvent event, Emitter<SmsManagerState> emit) {
    emit(state.copyWith(isAutomaticGetAllowed: true));
    add(MessagesGetEvent());
  }
}
