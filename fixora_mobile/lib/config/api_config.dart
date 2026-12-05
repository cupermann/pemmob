class ApiConfig {
  static const baseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://10.0.2.2:8000/api/v1',
  );
  static const googleClientId = String.fromEnvironment('GOOGLE_CLIENT_ID');
  static const contactPhone = String.fromEnvironment('CONTACT_PHONE');
  static const contactEmail = String.fromEnvironment('CONTACT_EMAIL');
}
