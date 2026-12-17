# The round "done" button of a task in a list: an empty circle, an action still to do, that fills on press and while the
# request is sent (Turbo disables the button), never filled at rest, which would read as "done". menu: the arrow beside
# it, "Fait hier" and "Un autre jour…" (DoneMenuComponent).
class CompleteButtonComponent < ApplicationComponent
  def initialize(url:, label:, params: nil, menu: nil)
    @url = url
    @label = label
    @params = params
    @menu = menu
  end

  def call
    button = render(
      Ui::IconButtonComponent.new(
        icon: :check,
        label: @label,
        variant: :outline,
        href: @url,
        method: :post,
        params: @params
      )
    )
    return button unless @menu

    tag.div(safe_join([ button, render(@menu) ]), class: "flex items-center")
  end
end
