module Ui
  # A button, or a link that looks like one: 48 px high, its text inside.
  #
  #   render(Ui::ButtonComponent.new(href: task_path(task), method: :delete, variant: :danger)) { t(".delete") }
  #
  # variant: :primary, :outline, :danger, or :on_ink (in the colors of the poster or the banner it stands on).
  class ButtonComponent < ApplicationComponent
    BASE = "inline-flex min-h-12 items-center justify-center gap-2 rounded-full px-5 font-extrabold " \
           "transition-transform active:scale-95 active:opacity-80 disabled:opacity-50".freeze
    VARIANTS = {
      primary: "bg-ink text-paper",
      outline: "border-[2.5px] border-current",
      danger: "bg-danger text-white",
      on_ink: "bg-(--ink-text) text-(--ink-background)"
    }.freeze

    def initialize(variant: :primary, block: false, **clickable)
      @variant_class = VARIANTS.fetch(variant)
      @block = block
      @clickable = clickable
    end

    def call
      own = { class: class_names(BASE, @variant_class, "w-full": @block) }
      render(ClickableComponent.new(own:, **@clickable)) { content }
    end
  end
end
