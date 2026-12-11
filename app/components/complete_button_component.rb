# The round "done" button of a task in a list: an empty circle, an action still to do, that fills on press and while the
# request is sent (Turbo disables the button), never filled at rest, which would read as "done".
class CompleteButtonComponent < ApplicationComponent
  def initialize(url:, label:, params: nil)
    @url = url
    @label = label
    @params = params
  end

  def call
    render(
      Ui::IconButtonComponent.new(
        icon: :check,
        label: @label,
        variant: :outline,
        href: @url,
        method: :post,
        params: @params
      )
    )
  end
end
