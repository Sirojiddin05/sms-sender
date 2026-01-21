part of 'sms_manager_bloc.dart';

class SmsManagerState extends Equatable {
  final String token;
  final String baseUrl;
  final FormzSubmissionStatus getMessagesStatus;
  final List<SmsEntry> messages;
  final String getMessagesError;
  final FormzSubmissionStatus sendMessagesStatus;
  final FormzSubmissionStatus messagesStatusesSentStatus;
  final String messagesStatusesSentErrorMessage;
  final bool isAutomaticGetAllowed;

  const SmsManagerState({
    this.getMessagesStatus = FormzSubmissionStatus.initial,
    this.messages = const [],
    this.getMessagesError = "",
    this.baseUrl = '',
    this.token = '',
    this.sendMessagesStatus = FormzSubmissionStatus.initial,
    this.messagesStatusesSentStatus = FormzSubmissionStatus.initial,
    this.messagesStatusesSentErrorMessage = "",
    this.isAutomaticGetAllowed = false,
  });

  SmsManagerState copyWith({
    FormzSubmissionStatus? getMessagesStatus,
    List<SmsEntry>? messages,
    String? getMessagesError,
    FormzSubmissionStatus? sendMessagesStatus,
    FormzSubmissionStatus? messagesStatusesSentStatus,
    String? baseUrl,
    String? token,
    String? messagesStatusesSentErrorMessage,
    bool? isAutomaticGetAllowed,
  }) {
    return SmsManagerState(
      getMessagesStatus: getMessagesStatus ?? this.getMessagesStatus,
      messages: messages ?? this.messages,
      getMessagesError: getMessagesError ?? this.getMessagesError,
      sendMessagesStatus: sendMessagesStatus ?? this.sendMessagesStatus,
      baseUrl: baseUrl ?? this.baseUrl,
      token: token ?? this.token,
      messagesStatusesSentStatus: messagesStatusesSentStatus ?? this.messagesStatusesSentStatus,
      messagesStatusesSentErrorMessage: messagesStatusesSentErrorMessage ?? this.messagesStatusesSentErrorMessage,
      isAutomaticGetAllowed: isAutomaticGetAllowed ?? this.isAutomaticGetAllowed,
    );
  }

  @override
  List<Object> get props => [
    token,
    baseUrl,
    getMessagesStatus,
    messages,
    getMessagesError,
    sendMessagesStatus,
    messagesStatusesSentStatus,
    messagesStatusesSentErrorMessage,
    isAutomaticGetAllowed,
  ];
}
