# The admin panel on a phone (ADR 0025): app/assets/stylesheets/admin/narrow.css, after Administrate's own styles.
Rails.application.config.to_prepare do
  Administrate::Engine.add_stylesheet("admin/narrow") unless Administrate::Engine.stylesheets.include?("admin/narrow")
end
