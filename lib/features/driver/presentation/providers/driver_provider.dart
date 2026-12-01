import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_result.dart';
import '../../../../core/providers/dio_provider.dart';
import '../../../../core/providers/storage_provider.dart';
import '../../data/datasources/driver_remote_datasource.dart';
import '../../data/models/driver_profile.dart';
import '../../data/repositories/driver_repository_impl.dart';
import '../../domain/repositories/driver_repository.dart';
import '../../../partner_services/presentation/providers/partner_service_provider.dart';
import 'driver_status_provider.dart';

final driverRepositoryProvider = Provider<DriverRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return DriverRepositoryImpl(
    remoteDataSource: DriverRemoteDataSource(dio),
  );
});

final driverProfileProvider =
    StateNotifierProvider<DriverProfileNotifier, AsyncValue<DriverProfile>>((ref) {
  final repository = ref.watch(driverRepositoryProvider);
  return DriverProfileNotifier(repository, ref);
});

class DriverProfileNotifier extends StateNotifier<AsyncValue<DriverProfile>> {
  final DriverRepository _repository;
  final Ref _ref;

  DriverProfileNotifier(this._repository, this._ref)
      : super(const AsyncValue.loading());

  Future<void> fetchProfile() async {
    state = const AsyncValue.loading();
    await _loadAndSyncProfile(showError: true);
  }

  Future<void> silentRefreshProfile() async {
    await _loadAndSyncProfile(showError: false);
  }

  Future<void> _loadAndSyncProfile({required bool showError}) async {
    final result = await _repository.getProfile();
    switch (result) {
      case ApiSuccess(:final data):
        state = AsyncValue.data(data);
        final rawServices = data.approvedServices.isNotEmpty
            ? data.approvedServices
            : data.selectedServices;
        _ref.read(partnerServiceProvider.notifier).setFromApiStrings(rawServices);
        final token = await _ref.read(secureStorageProvider).getAccessToken();
        _ref.read(driverStatusProvider.notifier).syncOnlineFromServer(
              isOnline: data.isOnline,
              token: token,
            );
      case ApiFailure(:final exception):
        if (showError) {
          state = AsyncValue.error(exception.message, StackTrace.current);
        }
    }
  }

  Future<String?> updateProfile({
    String? firstName,
    String? lastName,
    String? email,
    String? phone,
    String? payoutBankName,
    String? payoutAccountNumber,
    String? payoutAccountHolder,
    String? payoutSwiftCode,
  }) async {
    final result = await _repository.updateProfile(
      firstName: firstName,
      lastName: lastName,
      email: email,
      phone: phone,
      payoutBankName: payoutBankName,
      payoutAccountNumber: payoutAccountNumber,
      payoutAccountHolder: payoutAccountHolder,
      payoutSwiftCode: payoutSwiftCode,
    );
    switch (result) {
      case ApiSuccess(:final data):
        state = AsyncValue.data(data);
        return null;
      case ApiFailure(:final exception):
        return exception.message;
    }
  }

  Future<bool> uploadAvatar(String filePath) async {
    final result = await _repository.uploadAvatar(filePath);
    switch (result) {
      case ApiSuccess():
        await fetchProfile();
        return true;
      case ApiFailure():
        return false;
    }
  }

  Future<bool> deleteAvatar() async {
    final result = await _repository.deleteAvatar();
    switch (result) {
      case ApiSuccess():
        await fetchProfile();
        return true;
      case ApiFailure():
        return false;
    }
  }

  void clearProfile() {
    state = const AsyncValue.loading();
  }
}
