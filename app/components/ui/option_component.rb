module Ui
  # An option of a form said in full, a title and what it means: the block is its radio or its checkbox.
  #
  #   render(Ui::OptionComponent.new(title: "Membre", help: "Fait tout.")) { form.radio_button(:role, "member") }
  #
  # help_id: the id of the help, when the input names it in aria-describedby.
  class OptionComponent < ApplicationComponent
    def initialize(title:, help: nil, help_id: nil)
      @title = title
      @help = help
      @help_id = help_id
    end

    def call
      tag.label(class: "flex min-h-11 cursor-pointer items-start gap-3 py-2 [&>input]:size-6 [&>input]:shrink-0") do
        safe_join([ content, tag.span(safe_join([ title, help ].compact), class: "min-w-0") ])
      end
    end

    private

    def title
      tag.span(@title, class: "block font-extrabold")
    end

    def help
      tag.span(@help, id: @help_id, class: "block text-[15px] text-muted") if @help
    end
  end
end
