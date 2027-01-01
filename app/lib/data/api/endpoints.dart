/// Every path the app is allowed to call, in one list. The PHP router maps
/// these one-to-one, which keeps the contract reviewable in a diff.
abstract final class Endpoints {
  static String login = '/v1/auth/login';
  static String refresh = '/v1/auth/refresh';
  static String logout = '/v1/auth/logout';
  static String me = '/v1/auth/me';

  static String snapshot = '/v1/crm/snapshot';
  static String contacts = '/v1/crm/contacts';
  static String deals = '/v1/crm/deals';
  static String tasks = '/v1/crm/tasks';
  static String activities = '/v1/crm/activities';
  static String users = '/v1/crm/users';
  static String notifications = '/v1/crm/notifications';
  static String tasksCreate = '/v1/crm/tasks';

  static String deal(String dealId) => '/v1/crm/deals/$dealId';
  static String contact(String contactId) => '/v1/crm/contacts/$contactId';
  static String dealStage(String dealId) => '/v1/crm/deals/$dealId/stage';
  static String taskDone(String taskId) => '/v1/crm/tasks/$taskId';
  static String contactNotes(String contactId) => '/v1/crm/contacts/$contactId/notes';
  static String contactTimeline(String contactId) => '/v1/crm/contacts/$contactId/timeline';
  static String user(String id) => '/v1/crm/users/$id';
  static String notification(String id) => '/v1/crm/notifications/$id';
}
