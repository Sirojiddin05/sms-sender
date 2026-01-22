import 'dart:convert';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:formz/formz.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sms_sender/local_storage/storage.dart';
import 'package:sms_sender/local_storage/store_keys.dart';
import 'package:sms_sender/number_widget.dart';
import 'package:sms_sender/sms_default_helper.dart';
import 'package:sms_sender/sms_manager_bloc/sms_manager_bloc.dart';
import 'package:sms_sender/sms_model.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await StorageRepository.getInstance();
  runApp(MaterialApp(title: 'SMS Sender', theme: ThemeData(primarySwatch: Colors.blue), home: const SmsSenderPage()));
}

class SmsSenderPage extends StatefulWidget {
  const SmsSenderPage({super.key});

  @override
  State<SmsSenderPage> createState() => _SmsSenderPageState();
}

class _SmsSenderPageState extends State<SmsSenderPage> {
  late final SmsManagerBloc smsManagerBloc;
  late final TextEditingController baseUrlController;
  late final TextEditingController tokenController;

  @override
  void initState() {
    super.initState();
    smsManagerBloc = SmsManagerBloc()..add(HeartbeatTimerInitializedEvent());
    baseUrlController = TextEditingController(text: StorageRepository.getString(StoreKeys.baseUrl))..addListener(() {
      smsManagerBloc.add(BaseUrlChangedEvent(baseUrl: baseUrlController.text));
    });
    tokenController = TextEditingController(text: StorageRepository.getString(StoreKeys.token))..addListener(() {
      smsManagerBloc.add(TokenChangedEvent(token: tokenController.text));
    });
    smsManagerBloc.add(BaseUrlChangedEvent(baseUrl: baseUrlController.text));
    smsManagerBloc.add(TokenChangedEvent(token: tokenController.text));
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: smsManagerBloc,
      child: Scaffold(
        appBar: AppBar(title: const Text('SMS Sender')),
        body: BlocBuilder<SmsManagerBloc, SmsManagerState>(
          buildWhen: (o, n) {
            final messagesChanged = o.messages != n.messages;
            final statusChanged = o.getMessagesStatus != n.getMessagesStatus;
            return messagesChanged || statusChanged;
          },
          builder: (context, state) {
            final messages = state.messages;
            return Column(
              children: [
                BlocBuilder<SmsManagerBloc, SmsManagerState>(
                  builder: (context, state) {
                    return TextField(
                      controller: baseUrlController,
                      decoration: const InputDecoration(labelText: "Base URL"),
                      readOnly: state.isAutomaticGetAllowed,
                      onChanged: (value) {
                        StorageRepository.putString(StoreKeys.baseUrl, value);
                      },
                    );
                  },
                ),
                const SizedBox(height: 12),
                BlocBuilder<SmsManagerBloc, SmsManagerState>(
                  builder: (context, state) {
                    return TextField(
                      controller: tokenController,
                      decoration: const InputDecoration(labelText: "Bearer Token"),
                      readOnly: state.isAutomaticGetAllowed,
                      onChanged: (value) {
                        StorageRepository.putString(StoreKeys.token, value);
                      },
                    );
                  },
                ),
                const SizedBox(height: 20),
                Expanded(
                  child: ListView.builder(
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final msg = messages[index];
                      return NumberWidget(msg: msg);
                    },
                  ),
                ),
                BlocConsumer<SmsManagerBloc, SmsManagerState>(
                  listenWhen: (o, n) => o.messagesStatusesSentStatus != n.messagesStatusesSentStatus,
                  listener: (ctx, state) {
                    if (state.messagesStatusesSentStatus.isSuccess) {
                      Navigator.of(context).pop();
                    } else if (state.messagesStatusesSentStatus.isFailure) {
                      Navigator.of(context).pop();
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.messagesStatusesSentErrorMessage)));
                    } else if (state.messagesStatusesSentStatus.isInProgress) {
                      showCommonLoaderDialog(context);
                    }
                  },
                  builder: (context, state) {
                    if (state.messages.isEmpty) {
                      if (state.isAutomaticGetAllowed) {
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          spacing: 8,
                          children: [
                            Text("Fetching messages every 3 seconds"),
                            ElevatedButton(
                              onPressed: () async {
                                smsManagerBloc.add(GettingStoppedEvent());
                              },
                              child: const Text("Stop fetching"),
                            ),
                          ],
                        );
                      }
                      return ElevatedButton(
                        onPressed: () async {
                          if (state.getMessagesStatus.isInProgress) {
                            return;
                          }
                          final baseUrl = baseUrlController.text;
                          if (!isValidUrl(baseUrl)) {
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Invalid base url")));
                            return;
                          }
                          if (tokenController.text.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Token is not valid")));
                            return;
                          }
                          smsManagerBloc.add(GettingStartedEvent());
                        },
                        child:
                            state.getMessagesStatus.isInProgress
                                ? Padding(padding: const EdgeInsets.all(16), child: CircularProgressIndicator())
                                : Text("Start getting messages"),
                      );
                    }
                    return SizedBox();
                  },
                ),
                const SizedBox(height: 16),
                SizedBox(height: MediaQuery.of(context).padding.bottom),
              ],
            );
          },
        ),
        // floatingActionButton: FloatingActionButton(
        //   onPressed: () async {
        //     final isDefault = await SmsDefaultHelper.isDefaultSmsApp();
        //     print("isDefault: $isDefault");
        //     if (!isDefault) {
        //       await SmsDefaultHelper.requestDefaultSmsApp();
        //     } else {
        //       ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Already default SMS app")));
        //     }
        //   },
        // ),
      ),
    );
  }
}

showCommonLoaderDialog(BuildContext context) {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) {
      return PopScope(
        canPop: false,
        child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Text("Sending statuses to remote"), CircularProgressIndicator()])),
      );
    },
  );
}

bool isValidUrl(String url) {
  final urlRegex = RegExp(
    r'^(https?:\/\/)' // protocol
    r'(([a-zA-Z0-9-]+\.)+[a-zA-Z]{2,})' // domain
    r'(:\d+)?' // optional port
    r'(\/[^\s]*)?$', // optional path
  );
  return urlRegex.hasMatch(url);
}
