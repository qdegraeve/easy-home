require "rails_helper"

RSpec.describe Ui::ButtonComponent, type: :component do
  it "is a plain button, which never submits a form by accident" do
    render_inline(described_class.new) { "Ajouter" }

    expect(page).to have_css("button[type=button]", text: "Ajouter")
  end

  it "submits the form it stands in, when asked to" do
    render_inline(described_class.new(type: "submit")) { "Enregistrer" }

    expect(page).to have_css("button[type=submit]", text: "Enregistrer")
  end

  it "is a link with an address, and a form with an address and a method" do
    render_inline(described_class.new(href: "/tasks")) { "Voir" }
    expect(page).to have_link("Voir", href: "/tasks")

    render_inline(described_class.new(href: "/tasks/1", method: :delete, variant: :danger)) { "Supprimer" }
    expect(page).to have_css("form[action='/tasks/1'] button.bg-danger", text: "Supprimer")
    expect(page).to have_css("input[name=_method][value=delete]", visible: :all)
  end

  it "keeps its look, when the page adds attributes" do
    render_inline(described_class.new(class: "col-span-2", aria: { controls: "menu" })) { "Menu" }

    expect(page).to have_css("button.min-h-12.col-span-2[aria-controls=menu]:not([name])")
  end

  it "refuses to be a disabled link, which could still be followed" do
    expect { render_inline(described_class.new(href: "/tasks", disabled: true)) }.to raise_error(ArgumentError)
  end

  it "refuses a variant it does not know" do
    expect { described_class.new(variant: :fancy) }.to raise_error(KeyError)
  end
end
