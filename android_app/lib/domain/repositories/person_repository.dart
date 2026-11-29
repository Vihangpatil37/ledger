import '../models/person_model.dart';

abstract class PersonRepository {
  Future<PersonModel?> getPersonById(String id);
  Future<PersonModel?> getPersonByPhone(String phone);
  Future<List<PersonModel>> getAllActivePeople();
  Future<List<PersonModel>> getAllDeletedPeople();
  Future<void> insertPerson(PersonModel person);
  Future<void> updatePerson(PersonModel person);
  Future<void> deletePersonPermanently(String id);
}
