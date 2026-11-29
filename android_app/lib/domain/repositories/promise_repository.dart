import '../models/promise_model.dart';

abstract class PromiseRepository {
  Future<PromiseModel?> getPromiseById(String id);
  Future<List<PromiseModel>> getPromisesForPerson(String personId);
  Future<List<PromiseModel>> getPendingPromisesForPerson(String personId);
  Future<List<PromiseModel>> getAllPromises();
  Future<void> insertPromise(PromiseModel promise);
  Future<void> insertPromises(List<PromiseModel> promises);
  Future<void> updatePromise(PromiseModel promise);
  Future<void> deletePromisesPermanentlyForPerson(String personId);
}
