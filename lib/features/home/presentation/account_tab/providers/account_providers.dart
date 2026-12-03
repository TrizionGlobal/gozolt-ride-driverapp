import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../core/network/api_result.dart';
import '../../../../driver/data/models/driver_earnings_balance.dart';
import '../../../../driver/data/models/driver_ratings_response.dart';
import '../../../../driver/data/models/driver_payout_log.dart';
import '../../../../driver/domain/repositories/driver_repository.dart';
import '../../../../driver/presentation/providers/driver_provider.dart';

class DriverWalletNotifier extends AutoDisposeAsyncNotifier<DriverEarningsBalance> {
  @override
  Future<DriverEarningsBalance> build() async {
    final repository = ref.watch(driverRepositoryProvider);
    final result = await repository.getEarningsBalance();
    switch (result) {
      case ApiSuccess(:final data):
        return data;
      case ApiFailure(:final exception):
        throw exception;
    }
  }

  Future<bool> addMoney(double amount, {String? paymentIntentId}) async {
    final repository = ref.read(driverRepositoryProvider);
    final result = await repository.addMoney(amount, paymentIntentId: paymentIntentId);
    switch (result) {
      case ApiSuccess(:final data):
        state = AsyncData(data);
        return true;
      case ApiFailure():
        return false;
    }
  }

  Future<bool> withdraw(double amount) async {
    final repository = ref.read(driverRepositoryProvider);
    final result = await repository.withdraw(amount);
    switch (result) {
      case ApiSuccess(:final data):
        state = AsyncData(data);
        ref.invalidate(driverWithdrawalsProvider);
        return true;
      case ApiFailure():
        return false;
    }
  }

  Future<bool> withdrawTips(double amount) async {
    final repository = ref.read(driverRepositoryProvider);
    final result = await repository.withdrawTips(amount);
    switch (result) {
      case ApiSuccess(:final data):
        state = AsyncData(data);
        ref.invalidate(driverWithdrawalsProvider);
        return true;
      case ApiFailure():
        return false;
    }
  }
}

final driverWithdrawalsProvider = FutureProvider.autoDispose<List<DriverPayoutLog>>((ref) async {
  final repository = ref.watch(driverRepositoryProvider);
  final result = await repository.getWithdrawals();
  switch (result) {
    case ApiSuccess(:final data):
      return data;
    case ApiFailure(:final exception):
      throw exception;
  }
});

final walletBalanceProvider = AsyncNotifierProvider.autoDispose<DriverWalletNotifier, DriverEarningsBalance>(() {
  return DriverWalletNotifier();
});

class DriverRatingsNotifier
    extends StateNotifier<AsyncValue<DriverRatingsResponse>> {
  static const int pageLimit = 30;
  final DriverRepository _repository;

  DriverRatingsNotifier(this._repository) : super(const AsyncValue.loading()) {
    refresh();
  }

  Future<void> refresh() async {
    final result = await _repository.getRatings(page: 1, limit: pageLimit);
    if (!mounted) return;
    switch (result) {
      case ApiSuccess(:final data):
        state = AsyncValue.data(data);
      case ApiFailure(:final exception):
        state = AsyncValue.error(exception, StackTrace.current);
    }
  }

  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (current == null || !current.hasMore || current.isLoadingMore) {
      return;
    }

    state = AsyncValue.data(current.copyWith(isLoadingMore: true));
    final nextPage = current.page + 1;
    final result = await _repository.getRatings(
      page: nextPage,
      limit: pageLimit,
    );
    if (!mounted) return;
    switch (result) {
      case ApiSuccess(:final data):
        state = AsyncValue.data(
          data.copyWith(
            reviews: [...current.reviews, ...data.reviews],
            isLoadingMore: false,
          ),
        );
      case ApiFailure():
        state = AsyncValue.data(current.copyWith(isLoadingMore: false));
    }
  }
}

final driverRatingsProvider = StateNotifierProvider.autoDispose<
    DriverRatingsNotifier, AsyncValue<DriverRatingsResponse>>((ref) {
  final repository = ref.watch(driverRepositoryProvider);
  return DriverRatingsNotifier(repository);
});
