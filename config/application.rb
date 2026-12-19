require_relative "boot"

require "rails"
# Pick the frameworks you want:
require "active_model/railtie"
require "active_job/railtie"
require "active_record/railtie"
require "active_storage/engine"
require "action_controller/railtie"
require "action_mailer/railtie"
require "action_mailbox/engine"
require "action_text/engine"
require "action_view/railtie"
require "action_cable/engine"
require "rails/test_unit/railtie"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module Naila
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.1

    # Jobs panel (/admin/jobs): use the app's login, admins only, instead of
    # Mission Control's shared HTTP basic auth password.
    config.mission_control.jobs.base_controller_class = "Admin::MissionControlBaseController"
    config.mission_control.jobs.http_basic_auth_enabled = false

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w[assets tasks])

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # Curitiba/Brasília time — all displayed dates/times reflect São Paulo.
    # Timestamps are still stored in UTC (active_record.default_timezone stays :utc).
    config.time_zone = "America/Sao_Paulo"
    # config.eager_load_paths << Rails.root.join("extras")

    # Default locale — all user-facing text and Rails helpers (time_ago_in_words, etc.) in pt-BR
    config.i18n.default_locale = :"pt-BR"
    config.i18n.available_locales = [:"pt-BR", :en]

    # Don't generate system test files.
    config.generators.system_tests = nil

    # Use structure.sql because schema.rb cannot represent partitioned tables.
    config.active_record.schema_format = :sql
  end
end
