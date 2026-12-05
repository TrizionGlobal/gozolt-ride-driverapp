import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/socket_service.dart';
import '../../data/datasources/food_grocery_remote_datasource.dart';
import '../../domain/models/delivery_chat_message.dart';

class DeliveryChatState {
  const DeliveryChatState({
    this.messages = const <DeliveryChatMessage>[],
    this.isSending = false,
    this.errorMessage,
    this.unreadCount = 0,
  });

  final List<DeliveryChatMessage> messages;
  final bool isSending;
  final String? errorMessage;
  final int unreadCount;

  DeliveryChatState copyWith({
    List<DeliveryChatMessage>? messages,
    bool? isSending,
    String? errorMessage,
    bool clearError = false,
    int? unreadCount,
  }) {
    return DeliveryChatState(
      messages: messages ?? this.messages,
      isSending: isSending ?? this.isSending,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      unreadCount: unreadCount ?? this.unreadCount,
    );
  }
}

class DeliveryChatNotifier extends StateNotifier<DeliveryChatState> {
  final Ref _ref;
  StreamSubscription? _socketSub;
  Timer? _pollTimer;
  bool _isChatOpen = false;
  final Set<String> _seenCustomerMessageKeys = <String>{};

  DeliveryChatNotifier(
    this.deliveryId,
    this._ref,
  ) : super(
          const DeliveryChatState(),
        ) {
    final socketService = _ref.read(socketServiceProvider);
    socketService.joinFoodGroceryOrder(deliveryId);
    _socketSub = socketService.onFoodGroceryChatMessage.listen((data) {
      final msgOrderId = data['orderId']?.toString();
      if (msgOrderId != null && msgOrderId != deliveryId) {
        return;
      }
      final senderRole = data['senderRole']?.toString().toUpperCase();
      if (senderRole == 'DRIVER') {
        return;
      }
      final msgText =
          data['message']?.toString() ?? data['text']?.toString() ?? '';
      if (msgText.trim().isNotEmpty) {
        addIncomingMessage(
          DeliveryChatMessage(
            id: data['id']?.toString() ??
                'msg-${DateTime.now().millisecondsSinceEpoch}',
            deliveryId: deliveryId,
            message: msgText.trim(),
            sentByPartner: false,
            sentAt: DateTime.tryParse(data['createdAt']?.toString() ?? '') ??
                DateTime.now(),
          ),
        );
      }
    });
    loadHistory();
    _pollTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (mounted) {
        loadHistory();
      }
    });
  }

  Future<void> loadHistory() async {
    try {
      final ds = _ref.read(foodGroceryDriverDatasourceProvider);
      final rawList = await ds.getChatMessages(deliveryId);
      if (!mounted) return;
      final loaded = <DeliveryChatMessage>[];
      for (final raw in rawList) {
        final text =
            raw['message']?.toString() ?? raw['text']?.toString() ?? '';
        if (text.trim().isEmpty) continue;
        final senderRole = raw['senderRole']?.toString().toUpperCase();
        loaded.add(
          DeliveryChatMessage(
            id: raw['id']?.toString() ??
                'hist-${loaded.length}-${DateTime.now().millisecondsSinceEpoch}',
            deliveryId: deliveryId,
            message: text.trim(),
            sentByPartner: senderRole == 'DRIVER',
            sentAt: DateTime.tryParse(raw['createdAt']?.toString() ?? '') ??
                DateTime.now(),
          ),
        );
      }
      if (loaded.isEmpty) return;
      int newCustomerMessages = 0;
      for (final msg in loaded) {
        if (!msg.sentByPartner) {
          final key = '${msg.id}|${msg.message}';
          if (_seenCustomerMessageKeys.add(key) && !_isChatOpen) {
            newCustomerMessages++;
          }
        }
      }
      final existingIds = loaded.map((m) => m.id).toSet();
      final extras = state.messages
          .where((m) =>
              !existingIds.contains(m.id) &&
              !loaded.any((l) =>
                  l.sentByPartner == m.sentByPartner &&
                  l.message == m.message))
          .toList();
      state = state.copyWith(
        messages: List<DeliveryChatMessage>.unmodifiable([...loaded, ...extras]),
        unreadCount: _isChatOpen
            ? 0
            : state.unreadCount + newCustomerMessages,
        clearError: true,
      );
    } catch (_) {}
  }

  final String deliveryId;

  Future<bool> sendMessage(String value) async {
    final message = value.trim();

    if (message.isEmpty || state.isSending) {
      return false;
    }

    state = state.copyWith(
      isSending: true,
      clearError: true,
    );

    String savedId = 'local-${DateTime.now().microsecondsSinceEpoch}';
    final socketService = _ref.read(socketServiceProvider);
    if (socketService.isConnected) {
      socketService.sendFoodGroceryChatMessage(deliveryId, message);
    } else {
      try {
        final res = await _ref
            .read(foodGroceryDriverDatasourceProvider)
            .sendChatMessage(deliveryId, message);
        if (res['id'] != null) {
          savedId = res['id'].toString();
        }
      } catch (_) {}
    }

    final localMessage = DeliveryChatMessage(
      id: savedId,
      deliveryId: deliveryId,
      message: message,
      sentByPartner: true,
      sentAt: DateTime.now(),
    );

    state = state.copyWith(
      messages: List<DeliveryChatMessage>.unmodifiable(
        <DeliveryChatMessage>[
          ...state.messages,
          localMessage,
        ],
      ),
      isSending: false,
      clearError: true,
    );

    return true;
  }

  void addIncomingMessage(
    DeliveryChatMessage message,
  ) {
    if (message.deliveryId != deliveryId) {
      return;
    }

    final duplicate = message.id.isNotEmpty &&
        state.messages.any(
          (existingMessage) => existingMessage.id == message.id,
        );

    if (duplicate) {
      return;
    }

    var nextUnread = state.unreadCount;
    if (!message.sentByPartner) {
      final key = '${message.id}|${message.message}';
      if (_seenCustomerMessageKeys.add(key) && !_isChatOpen) {
        nextUnread++;
      }
    }

    state = state.copyWith(
      messages: List<DeliveryChatMessage>.unmodifiable(
        <DeliveryChatMessage>[
          ...state.messages,
          message,
        ],
      ),
      unreadCount: _isChatOpen ? 0 : nextUnread,
      clearError: true,
    );
  }

  void markChatOpened() {
    _isChatOpen = true;
    for (final msg in state.messages) {
      if (!msg.sentByPartner) {
        _seenCustomerMessageKeys.add('${msg.id}|${msg.message}');
      }
    }
    if (state.unreadCount != 0) {
      state = state.copyWith(unreadCount: 0);
    }
  }

  void markChatClosed() {
    _isChatOpen = false;
  }

  void setError(String message) {
    state = state.copyWith(
      isSending: false,
      errorMessage: message,
    );
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _socketSub?.cancel();
    super.dispose();
  }

  void clearMessages() {
    state = const DeliveryChatState();
  }
}

final deliveryChatProvider = StateNotifierProvider.autoDispose
    .family<DeliveryChatNotifier, DeliveryChatState, String>(
  (ref, deliveryId) {
    return DeliveryChatNotifier(
      deliveryId,
      ref,
    );
  },
);
