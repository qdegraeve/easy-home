# The test environment is used exclusively to run your application's
# test suite. You never need to work with it otherwise. Remember that
# your test database is "scratch space" for the test suite and is wiped
# and recreated between test runs. Don't rely on the data there!

Rails.application.configure do
  # Settings specified here will take precedence over those in config/application.rb.

  # While tests run files are not watched, reloading is not necessary.
  config.enable_reloading = false

  # Eager loading loads your entire application. When running a single test locally,
  # this is usually not necessary, and can slow down your test suite. However, it's
  # recommended that you enable it in continuous integration systems to ensure eager
  # loading is working properly before deploying your code.
  config.eager_load = ENV["CI"].present?

  # Configure public file server for tests with cache-control for performance.
  config.public_file_server.headers = { "cache-control" => "public, max-age=3600" }

  # Plain error pages for rescuable errors (404, 400…): the full report with source extracts took about 100 ms per
  # response and broke the spec time budget. Other errors are still raised (show_exceptions below).
  config.consider_all_requests_local = false
  config.cache_store = :null_store

  # Render exception templates for rescuable exceptions and raise for other exceptions.
  config.action_dispatch.show_exceptions = :rescuable

  # Disable request forgery protection in test environment.
  config.action_controller.allow_forgery_protection = false

  # Store uploaded files on the local file system in a temporary directory.
  config.active_storage.service = :test

  # Tell Action Mailer not to deliver emails to the real world.
  # The :test delivery method accumulates sent emails in the
  # ActionMailer::Base.deliveries array.
  config.action_mailer.delivery_method = :test

  # Set host to be used by links generated in mailer templates.
  config.action_mailer.default_url_options = { host: "example.com" }
  config.action_mailer.asset_host = "http://example.com"

  # Print deprecation notices to the stderr.
  config.active_support.deprecation = :stderr

  # Raises error for missing translations.
  config.i18n.raise_on_missing_translations = true

  # Annotate rendered view with file names.
  # config.action_view.annotate_rendered_view_with_filenames = true

  # Raise error when a before_action's only/except options reference missing actions.
  config.action_controller.raise_on_missing_callback_actions = true

  # A password easy to type, accepted outside production whatever PasswordPolicy says (ADR 0020).
  config.x.allowed_passwords = [ "passwordpassword" ]

  # Active Record Encryption (the values of the practical information): fixed keys, for the specs only. Development
  # and production read theirs from their credentials (active_record_encryption), never from the repository.
  config.active_record.encryption.primary_key = "test-only-primary-key-not-a-secret"
  config.active_record.encryption.deterministic_key = "test-only-deterministic-key-not-a-secret"
  config.active_record.encryption.key_derivation_salt = "test-only-key-derivation-salt-not-a-secret"

  # Google calls (Autocomplete, Place Details) a household may make per month, then the search is hidden (ADR 0030).
  config.x.places.monthly_suggestions_limit = 5
  config.x.places.monthly_details_limit = 3
end
