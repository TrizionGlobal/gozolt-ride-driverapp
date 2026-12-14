import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import '../constants/api_constants.dart';

void _log(String msg) {
  if (kDebugMode) print(msg);
}

final socketServiceProvider = Provider<SocketService>((ref) {
  final service = SocketService();
  ref.onDispose(() => service.dispose());
  return service;
});

class SocketService {
  io.Socket? _socket;
  String? _token;
  String? _currentFoodGroceryOrderId;

  final _onRideRequestController = StreamController<Map<String, dynamic>>.broadcast();
  final _onRideStatusChangedController =
      StreamController<Map<String, dynamic>>.broadcast();
  final _onSurgeUpdateController =
      StreamController<Map<String, dynamic>>.broadcast();
  final _onChatMessageController =
      StreamController<Map<String, dynamic>>.broadcast();
  final _onDestinationChangeController =
      StreamController<Map<String, dynamic>>.broadcast();
  final _onPaymentChangedController = StreamController<Map<String, dynamic>>.broadcast();
  final _onTipAddedController = StreamController<Map<String, dynamic>>.broadcast();

  // Food & Grocery stream controllers
  final _onFoodGroceryRequestController = StreamController<Map<String, dynamic>>.broadcast();
  final _onFoodGroceryRequestCancelledController = StreamController<Map<String, dynamic>>.broadcast();
  final _onFoodGroceryOrderStatusController = StreamController<Map<String, dynamic>>.broadcast();
  final _onFoodGroceryPickupStatusController = StreamController<Map<String, dynamic>>.broadcast();
  final _onFoodGroceryChatController = StreamController<Map<String, dynamic>>.broadcast();
  final _onComplianceEventController = StreamController<Map<String, dynamic>>.broadcast();

  Stream<Map<String, dynamic>> get onRideRequest => _onRideRequestController.stream;
  Stream<Map<String, dynamic>> get onRideStatusChanged =>
      _onRideStatusChangedController.stream;
  Stream<Map<String, dynamic>> get onSurgeUpdate =>
      _onSurgeUpdateController.stream;
  Stream<Map<String, dynamic>> get onChatMessage =>
      _onChatMessageController.stream;
  Stream<Map<String, dynamic>> get onDestinationChange =>
      _onDestinationChangeController.stream;
  Stream<Map<String, dynamic>> get onPaymentChanged =>
      _onPaymentChangedController.stream;
  Stream<Map<String, dynamic>> get onTipAdded => _onTipAddedController.stream;

  // Food & Grocery stream getters
  Stream<Map<String, dynamic>> get onFoodGroceryRequest => _onFoodGroceryRequestController.stream;
  Stream<Map<String, dynamic>> get onFoodGroceryRequestCancelled =>
      _onFoodGroceryRequestCancelledController.stream;
  Stream<Map<String, dynamic>> get onFoodGroceryOrderStatus => _onFoodGroceryOrderStatusController.stream;
  Stream<Map<String, dynamic>> get onFoodGroceryPickupStatus => _onFoodGroceryPickupStatusController.stream;
  Stream<Map<String, dynamic>> get onFoodGroceryChatMessage => _onFoodGroceryChatController.stream;
  Stream<Map<String, dynamic>> get onComplianceEvent => _onComplianceEventController.stream;

  bool _isFoodGroceryOnline = false;
  void setFoodGroceryOnline(bool value) {
    _isFoodGroceryOnline = value;
  }

  bool get isConnected => _socket?.connected ?? false;

  void connect(String token) {
    _token = token;
    _disconnect();

    final baseUrl = ApiConstants.baseUrl.replaceAll('/v1', '');
    final url = '$baseUrl/drivers';
    _log('[DriverSocket] Attempting connection to: $url');

    _socket = io.io(
      '$baseUrl/drivers',
      io.OptionBuilder()
          .setTransports(['websocket'])
          .setAuth({'token': token})
          .enableAutoConnect()
          .enableReconnection()
          .setReconnectionDelay(2000)
          .setReconnectionDelayMax(10000)
          .setReconnectionAttempts(999999)
          .build(),
    );

    _socket!.onConnect((_) {
      _log('[DriverSocket] CONNECTED to /drivers namespace');
      if (_currentFoodGroceryOrderId != null) {
        _socket!.emit(
          'food_grocery:join',
          {'orderId': _currentFoodGroceryOrderId},
        );
      }
    });

    _socket!.onConnectError((error) {
      _log('[DriverSocket] CONNECTION ERROR: $error');
    });

    _socket!.onError((error) {
      _log('[DriverSocket] ERROR: $error');
    });

    _socket!.on('connected', (data) {
      _log('[DriverSocket] Server confirmed connection: $data');
    });

    _socket!.on('error', (data) {
      _log('[DriverSocket] Server error: $data');
    });

    _socket!.on('ride:request:new', (data) {
      _log('[DriverSocket] New ride request received');
      if (data is Map<String, dynamic>) {
        _onRideRequestController.add(data);
      } else if (data is Map) {
        _onRideRequestController.add(Map<String, dynamic>.from(data));
      }
    });

    _socket!.on('ride:accepted', (data) {
      _log('[DriverSocket] Ride accepted confirmed');
      if (data is Map<String, dynamic>) {
        _onRideStatusChangedController.add({...data, 'status': 'ACCEPTED'});
      }
    });

    _socket!.on('ride:status:changed', (data) {
      _log('[DriverSocket] Ride status changed');
      if (data is Map<String, dynamic>) {
        _onRideStatusChangedController.add(data);
      }
    });

    _socket!.on('surge:update', (data) {
      _log('[DriverSocket] Surge update');
      if (data is Map<String, dynamic>) {
        _onSurgeUpdateController.add(data);
      }
    });

    _socket!.on('chat:message', (data) {
      _log('[DriverSocket] Chat message received');
      if (data is Map<String, dynamic>) {
        _onChatMessageController.add(data);
      } else if (data is Map) {
        _onChatMessageController.add(Map<String, dynamic>.from(data));
      }
    });

    _socket!.on('ride:destination_change_request', (data) {
      _log('[DriverSocket] Destination change request');
      if (data is Map<String, dynamic>) {
        _onDestinationChangeController.add(data);
      } else if (data is Map) {
        _onDestinationChangeController.add(Map<String, dynamic>.from(data));
      }
    });

    _socket!.on('ride:payment:changed', (data) {
      _log('[DriverSocket] Payment changed');
      if (data is Map<String, dynamic>) {
        _onPaymentChangedController.add(data);
      } else if (data is Map) {
        _onPaymentChangedController.add(Map<String, dynamic>.from(data));
      }
    });

    _socket!.on('ride:tip_added', (data) {
      _log('[DriverSocket] Tip added');
      if (data is Map<String, dynamic>) {
        _onTipAddedController.add(data);
      } else if (data is Map) {
        _onTipAddedController.add(Map<String, dynamic>.from(data));
      }
    });

    // ── Food & Grocery Socket Listeners ──────────────────────────
    _socket!.on('food_grocery:request:new', (data) {
      _log('[DriverSocket] Food/Grocery delivery offer received');
      if (data is Map<String, dynamic>) {
        _onFoodGroceryRequestController.add(data);
      } else if (data is Map) {
        _onFoodGroceryRequestController.add(Map<String, dynamic>.from(data));
      }
    });

    _socket!.on('food_grocery:request:cancelled', (data) {
      _log('[DriverSocket] Food/Grocery delivery cancelled: $data');
      if (data is Map<String, dynamic>) {
        _onFoodGroceryRequestCancelledController.add(data);
      } else if (data is Map) {
        _onFoodGroceryRequestCancelledController.add(Map<String, dynamic>.from(data));
      }
    });

    _socket!.on('food_grocery:order:status', (data) {
      _log('[DriverSocket] Food/Grocery order status changed: $data');
      if (data is Map<String, dynamic>) {
        _onFoodGroceryOrderStatusController.add(data);
      } else if (data is Map) {
        _onFoodGroceryOrderStatusController.add(Map<String, dynamic>.from(data));
      }
    });

    _socket!.on('food_grocery:pickup_status:changed', (data) {
      _log('[DriverSocket] Food/Grocery pickup status changed: $data');
      if (data is Map<String, dynamic>) {
        _onFoodGroceryPickupStatusController.add(data);
      } else if (data is Map) {
        _onFoodGroceryPickupStatusController.add(Map<String, dynamic>.from(data));
      }
    });

    _socket!.on('food_grocery:chat:message', (data) {
      _log('[DriverSocket] Food/Grocery chat message received: $data');
      if (data is Map<String, dynamic>) {
        _onFoodGroceryChatController.add(data);
      } else if (data is Map) {
        _onFoodGroceryChatController.add(Map<String, dynamic>.from(data));
      }
    });

    _socket!.on('driver:compliance:warning', (data) {
      _log('[DriverSocket] Compliance warning received');
      final map = data is Map<String, dynamic>
          ? Map<String, dynamic>.from(data)
          : data is Map
              ? Map<String, dynamic>.from(data)
              : <String, dynamic>{};
      map['event'] = 'driver:compliance:warning';
      _onComplianceEventController.add(map);
    });

    _socket!.on('driver:compliance:offline', (data) {
      _log('[DriverSocket] Compliance forced offline received');
      final map = data is Map<String, dynamic>
          ? Map<String, dynamic>.from(data)
          : data is Map
              ? Map<String, dynamic>.from(data)
              : <String, dynamic>{};
      map['event'] = 'driver:compliance:offline';
      _onComplianceEventController.add(map);
    });

    _socket!.on('driver:compliance:pending_offline', (data) {
      _log('[DriverSocket] Compliance pending offline received');
      final map = data is Map<String, dynamic>
          ? Map<String, dynamic>.from(data)
          : data is Map
              ? Map<String, dynamic>.from(data)
              : <String, dynamic>{};
      map['event'] = 'driver:compliance:pending_offline';
      _onComplianceEventController.add(map);
    });

    _socket!.on('driver:compliance:updated', (data) {
      _log('[DriverSocket] Compliance updated received');
      final map = data is Map<String, dynamic>
          ? Map<String, dynamic>.from(data)
          : data is Map
              ? Map<String, dynamic>.from(data)
              : <String, dynamic>{};
      map['event'] = 'driver:compliance:updated';
      _onComplianceEventController.add(map);
    });

    _socket!.onDisconnect((reason) {
      _log('[DriverSocket] Disconnected: $reason');
    });

    _socket!.onReconnect((_) {
      _log('[DriverSocket] Reconnected to /drivers namespace');
      if (_currentFoodGroceryOrderId != null) {
        _socket!.emit(
          'food_grocery:join',
          {'orderId': _currentFoodGroceryOrderId},
        );
      }
    });

    _socket!.onReconnectAttempt((_) {
      _log('[DriverSocket] Attempting to reconnect...');
    });

    _socket!.connect();
  }

  void _disconnect() {
    _socket?.dispose();
    _socket = null;
  }

  void disconnect() {
    _log('[DriverSocket] Manually disconnecting');
    _disconnect();
  }

  void reconnect() {
    if (_token != null) {
      _log('[DriverSocket] Reconnecting with saved token');
      connect(_token!);
    }
  }

  void emitLocationUpdate(double lat, double lng, double heading, double speed) {
    _socket?.emit('driver:location:update', {
      'lat': lat,
      'lng': lng,
      'heading': heading,
      'speed': speed,
    });
    if (_isFoodGroceryOnline) {
      _socket?.emit('food_grocery:location', {
        'lat': lat,
        'lng': lng,
        'heading': heading,
        'speed': speed,
      });
    }
  }

  void joinFoodGroceryOrder(String orderId) {
    _currentFoodGroceryOrderId = orderId;
    _socket?.emit('food_grocery:join', {'orderId': orderId});
  }

  void leaveFoodGroceryOrder(String orderId) {
    if (_currentFoodGroceryOrderId == orderId) {
      _currentFoodGroceryOrderId = null;
    }
    _socket?.emit('food_grocery:leave', {'orderId': orderId});
  }

  void sendFoodGroceryChatMessage(String orderId, String message) {
    _socket?.emit('food_grocery:chat:message', {
      'orderId': orderId,
      'message': message,
    });
  }

  void joinRide(String rideId) {
    _socket?.emit('ride:join', {'rideId': rideId});
  }

  void leaveRide(String rideId) {
    _socket?.emit('ride:leave', {'rideId': rideId});
  }

  void sendChatMessage(String rideId, String message) {
    _socket?.emit('chat:send', {
      'rideId': rideId,
      'message': message,
    });
  }

  void respondToDestinationChange(String rideId, String changeRequestId, bool accepted) {
    _socket?.emit('ride:destination_change_response', {
      'rideId': rideId,
      'changeRequestId': changeRequestId,
      'accepted': accepted,
    });
  }

  void dispose() {
    _socket?.disconnect();
    _socket?.dispose();
    _onRideRequestController.close();
    _onRideStatusChangedController.close();
    _onSurgeUpdateController.close();
    _onChatMessageController.close();
    _onDestinationChangeController.close();
    _onPaymentChangedController.close();
    _onTipAddedController.close();
    _onFoodGroceryRequestController.close();
    _onFoodGroceryRequestCancelledController.close();
    _onFoodGroceryOrderStatusController.close();
    _onFoodGroceryPickupStatusController.close();
    _onFoodGroceryChatController.close();
    _onComplianceEventController.close();
  }
}
