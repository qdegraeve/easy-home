# The name of the active household with a chevron, above the title of a section: a button that opens "Changer de foyer"
# in the dialog over the page (ADR 0033). return_to: the page it was asked from, where the switch comes back to.
class HouseholdLineComponent < ApplicationComponent
  CLASSES = "inline-flex min-h-6 max-w-full items-center gap-0.5 text-sm font-extrabold tracking-[.06em] uppercase " \
            "underline decoration-2 underline-offset-3 md:text-[15px]".freeze

  def initialize(name:, return_to:)
    @name = name
    @return_to = return_to
  end

  def call
    helpers.button_to(
      helpers.households_switcher_path,
      method: :get,
      params: { return_to: @return_to },
      class: CLASSES,
      form: { class: "contents", data: helpers.modal_link_data },
      aria: { haspopup: "dialog", label: I18n.t("households.line.label", name: @name) }
    ) do
      safe_join([ tag.span(@name, class: "truncate"), render(IconComponent.new(:chevron_down, size: 16)) ])
    end
  end
end
