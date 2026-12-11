module Ui
  # The band at the top of a page, in the ink of its section: its title and its actions. It stays in view while the page
  # scrolls. home_url: the wall, on a phone (a computer has the rail); back_url: the page above this one, which then
  # takes its place.
  #
  #   render Ui::BannerComponent.new(title: "Agenda", ink: :blue, home_url: root_path, home_label: "Le mur") do |banner|
  #     banner.with_action { render(Ui::ButtonComponent.new(variant: :on_ink, href: new_task_path)) { "+ Tâche" } }
  #   end
  class BannerComponent < ApplicationComponent
    renders_many :actions

    def initialize(title:, ink:, home_url: nil, home_label: nil, back_url: nil, back_label: nil)
      @title = title
      @ink = Inks.fetch(ink)
      @home_url = home_url
      @home_label = home_label
      @back_url = back_url
      @back_label = back_label
    end

    private

    attr_reader :title, :ink, :home_url, :home_label, :back_url, :back_label

    def squares
      [ "#ffe100", "#ff7cc4", "#35c781", "#ff7cc4", "#ffe100", "#ff7cc4", "#35c781", "#ff7cc4", "#ffe100" ]
    end
  end
end
