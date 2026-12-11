# The sheets (a plant, an equipment, a task): their head, in the banner of the page, and their parts.
module SheetsHelper
  # The inks of the tabs of a sheet, in order.
  PART_INKS = [ :yellow, :pink, :sky, :lilac ].freeze

  # The head of a sheet, with the slots of Ui::SheetHeadComponent; back: [ "← Plantes", plants_path ].
  def sheet_head(title, back:, **options, &block)
    # In the Android app, its own bar leads back for now.
    back_label, back_url = back unless hotwire_native_app?
    content_for(:banner) do
      render(Ui::SheetHeadComponent.new(title: page_title(title), back_label:, back_url:, **options), &block)
    end
  end

  # Edit and delete, the same on every sheet; nil without the right to.
  def sheet_edit_action(url, label: t("shared.sheet.edit"))
    render(Ui::IconButtonComponent.new(icon: :pencil, label:, variant: :floating, href: url))
  end

  # "Back" never shows the deleted record again.
  def sheet_destroy_action(url, label:, confirm:, params: {})
    data = { turbo_action: "replace", **confirm_data(confirm, button: label, danger: true) }
    render(
      Ui::IconButtonComponent.new(
        icon: :trash_2, label:, variant: :floating, href: url, method: :delete, params:, form: { data: }
      )
    )
  end
end
