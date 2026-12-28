CREATE TRIGGER create_notification_preferences_after_signup
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION vantrelle_catalog.ensure_notification_preferences();

CREATE TRIGGER vantrelle_create_customer_records
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION vantrelle_catalog.handle_new_auth_user();
