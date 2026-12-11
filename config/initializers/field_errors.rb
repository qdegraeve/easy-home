# A field refused is marked as such (aria-invalid: its red outline is in application.tailwind.css), without the <div> of
# Rails around it, which would break the layout of the forms. The messages are at the top (shared/errors).
Rails.application.config.action_view.field_error_proc = lambda do |html_tag, _instance|
  html_tag.sub(/\A<(input|select|textarea)(?![^>]*type="hidden")/, '<\1 aria-invalid="true"').html_safe
end
