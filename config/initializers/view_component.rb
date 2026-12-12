Rails.application.config.view_component.previews.paths = [ Rails.root.join("spec/components/previews").to_s ]

# The gallery of the components, in development and test only (/rails/view_components).
Rails.application.config.view_component.previews.default_layout = "component_preview"
