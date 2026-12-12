require "rails_helper"

RSpec.describe Ui::IconButtonComponent, type: :component do
  it "shows an icon alone, but always has a name" do
    render_inline(described_class.new(icon: :pencil, label: "Modifier", href: "/plants/1/edit"))

    link = page.find("a[href='/plants/1/edit'][aria-label=Modifier][title=Modifier]")
    expect(link.text).to be_blank
    expect(link).to have_css("svg[data-icon=pencil][aria-hidden=true]", visible: :all)
  end

  it "refuses to be nameless" do
    expect { described_class.new(icon: :pencil, label: "") }.to raise_error(ArgumentError, /needs a label/)
  end

  it "keeps its name and its size when the page adds attributes" do
    render_inline(described_class.new(icon: :pencil, label: "Modifier", class: "ml-1", aria: { expanded: false }))

    expect(page).to have_css("button.size-12.ml-1[aria-label=Modifier][aria-expanded=false]")
  end

  it "fills the icon of what is selected" do
    render_inline(described_class.new(icon: :star, label: "Couverture", selected: true))

    expect(page).to have_css("svg.fill-current", visible: :all)
  end

  it "passes on the confirmation of a deletion" do
    render_inline(
      described_class.new(
        icon: :trash_2,
        label: "Supprimer",
        href: "/plants/1",
        method: :delete,
        form: { data: { turbo_confirm: "Vraiment ?" } }
      )
    )

    expect(page).to have_css("form[data-turbo-confirm='Vraiment ?'] button[aria-label=Supprimer]")
  end
end
