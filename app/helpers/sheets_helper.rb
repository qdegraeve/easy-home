# The sheets (a plant, an equipment, a task): their head, in the banner of the page, and their parts.
module SheetsHelper
  # The ink of a part of a sheet (a tab and the blocks it opens): that of the sheet, lighter from one tab to the next.
  def sheet_part(ink, tabs, tab)
    { ink:, shade: tabs.index(tab) }
  end

  # The head of a sheet, with the slots of Ui::SheetHeadComponent; back: [ "← Plantes", plants_path ].
  def sheet_head(title, back:, **options, &block)
    back_label, back_url = back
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
