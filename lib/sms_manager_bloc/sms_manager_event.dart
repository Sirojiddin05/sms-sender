part of 'sms_manager_bloc.dart';

@immutable
sealed class SmsManagerEvent {}

class MessagesGetEvent extends SmsManagerEvent {}

class AllMessagesSentEvent extends SmsManagerEvent {}

class SmsStatusChangedEvent extends SmsManagerEvent {
  final SmsStatus status;
  final int index;
  final String? errorMessage;

  SmsStatusChangedEvent({required this.status, required this.index,this.errorMessage});
}


class MessagesStatusesSentEvent extends SmsManagerEvent {}

class BaseUrlChangedEvent extends SmsManagerEvent {
  final String baseUrl;
  BaseUrlChangedEvent({required this.baseUrl});
}

class TokenChangedEvent extends SmsManagerEvent {
  final String token;
  TokenChangedEvent({required this.token});
}

class GettingStoppedEvent extends SmsManagerEvent {}

class GettingStartedEvent extends SmsManagerEvent {}

class HeartbeatTimerInitializedEvent extends SmsManagerEvent{}


