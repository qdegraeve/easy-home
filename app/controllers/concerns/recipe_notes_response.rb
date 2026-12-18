# The Notes tab of the sheet of a recipe (ADR 0031): the notes, the opinions of the household and the "faite le". Every
# gesture in it (a note added, an opinion given, "On l'a faite aujourd'hui") answers by replacing the panel, and the
# "Faite le" line of the sheet's head, in place: the dialog stays open, like the ingredients after an addition. Without
# Turbo Stream, a redirect to the sheet.
module RecipeNotesResponse
  private

  # What recipes/_notes_panel shows, read for the current user.
  def recipe_notes_locals(recipe)
    values = recipe.ratings.pluck(:user_id, :value).to_h
    users = opinion_users(recipe, values.keys)

    {
      recipe:,
      comments: comments_of(recipe),
      users:,
      values:,
      my_value: values[Current.user.id],
      cookings_count: recipe.cookings.count,
      last_cooked_on: recipe.last_cooked_on
    }
  end

  # The members of the household, and the guests who gave their opinion (given the kitchen, even if their period is
  # over): their opinion counts in the average, so it shows.
  def opinion_users(recipe, rating_user_ids)
    members = recipe.household.members.joined
    members.where(role: [ "manager", "member" ]).or(members.where(role: "guest", user_id: rating_user_ids))
      .includes(:user).order(:id).map(&:user)
  end

  def notes_return_path(recipe)
    helpers.safe_return_path(params[:return_to]) || recipe_path(recipe, tab: "notes")
  end

  def answer_in_recipe_sheet(recipe, message: nil, tone: :notice)
    return_to = notes_return_path(recipe)

    respond_to do |format|
      format.turbo_stream do
        render(
          turbo_stream: [
            turbo_stream.replace(
              "recipe-notes",
              partial: "recipes/notes_panel",
              locals: recipe_notes_locals(recipe).merge(return_to:, message:, message_tone: tone)
            ),
            turbo_stream.replace("recipe-cooked-line", partial: "recipes/cooked_line", locals: { recipe: })
          ]
        )
      end
      format.html do
        flash[tone] = message if message
        redirect_to return_to, status: :see_other
      end
    end
  end
end
